/**
 * The PDF reply check (words-from-pdf ADR-0005, sad §8). Never trust the model for the
 * invariants: the reply is parsed strictly as the word array (or exactly `{"no_english": true}`);
 * every highlight must come back translated, and is returned first in the order sent; the AI's
 * words are kept only when they are on the chosen pages and tied to the form `seen` there,
 * bounded, translated, new and not in the collection, up to the maximum minus the counted
 * highlights; their context is the Worker's sentence from the text (review-2). Complete or an
 * error, never partial.
 */

import { wordKey, type PdfWordsRequest } from "./prompt.ts";

/** One word of the checked list (contracts/openapi.yaml `PdfWord`). */
export interface PdfWord {
  word: string;
  translation: string;
  definition: string;
  context: string;
  /** The word as `context` writes it, when known (gap-read word forms, owner 2026-11-28). */
  form?: string;
  highlight: boolean;
  /** True only for a highlight already in the collection (AC-21): not counted, not added. */
  inCollection: boolean;
}

export type PdfCheck = { ok: true; words: PdfWord[] } | { ok: false; error: "words_not_picked" | "no_english_text" };

const NOT_PICKED = { ok: false, error: "words_not_picked" } as const;

/** One entry as the model returns it. */
interface ReplyWord {
  word: string;
  seen: string;
  translation: string;
  definition: string;
  context: string;
}

const optionalString = (value: unknown) => value === undefined || value === null || typeof value === "string";

function readEntry(value: unknown): ReplyWord | null {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return null;
  const r = value as Record<string, unknown>;
  if (typeof r.word !== "string" || r.word.trim() === "") return null;
  if (typeof r.translation !== "string") return null;
  if (!optionalString(r.seen) || !optionalString(r.definition) || !optionalString(r.context)) return null;
  if (r.highlight !== undefined && typeof r.highlight !== "boolean") return null;
  const str = (v: unknown) => (typeof v === "string" ? v : "");
  return { word: r.word, seen: str(r.seen), translation: r.translation, definition: str(r.definition), context: str(r.context) };
}

/** The reply as JSON: the bare text, or one ```json fence holding all of it. */
function parse(raw: string): unknown {
  const trimmed = raw.trim();
  const fenced = trimmed.match(/^```(?:json)?\s*([\s\S]*?)\s*```$/i);
  try {
    return JSON.parse(fenced ? fenced[1] : trimmed);
  } catch {
    return undefined;
  }
}

const escape = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

/** Typographic apostrophes (’ ‘ ʼ) read as the plain one, so "That's" and "That’s" are one word (owner, 2026-11-21). */
const APOSTROPHES = /[’‘ʼ]/g;
const plainApostrophes = (s: string) => s.replace(APOSTROPHES, "'");

/** Where `form` stands in `text` as whole words, case-insensitive, any run of spaces matching any other; null when it is not there. */
function findForm(text: string, form: string): { start: number; end: number } | null {
  const parts = form.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return null;
  const part = (p: string) => escape(plainApostrophes(p)).replace(/'/g, "['’‘ʼ]");
  const pattern = `(?<![\\p{L}\\p{N}])${parts.map(part).join("\\s+")}(?![\\p{L}\\p{N}])`;
  const match = new RegExp(pattern, "iu").exec(text);
  return match ? { start: match.index, end: match.index + match[0].length } : null;
}

const ENDINGS = ["ing", "es", "ed", "s", "d"];
/** A token and each form of it with one of the endings -s/-es/-ed/-ing/-d stripped (at least 3 letters left). */
function stems(token: string): Set<string> {
  const out = new Set([token]);
  for (const ending of ENDINGS) {
    if (token.endsWith(ending) && token.length - ending.length >= 3) out.add(token.slice(0, -ending.length));
  }
  return out;
}

const TOKEN = /[\p{L}\p{N}]+(?:['’‘ʼ-][\p{L}\p{N}]+)*/gu;
const tokens = (s: string) => plainApostrophes(s).toLowerCase().match(TOKEN) ?? [];
const meets = (a: Set<string>, b: Set<string>) => [...a].some((s) => b.has(s));

interface TextToken {
  stems: Set<string>;
  start: number;
  end: number;
}

/** The fallback: the place where each word of `word` matches the text word at the same place once an ending is stripped on either side. */
function findByEnding(textTokens: TextToken[], word: string): { start: number; end: number } | null {
  const wanted = tokens(word).map(stems);
  if (wanted.length === 0) return null;
  for (let start = 0; start + wanted.length <= textTokens.length; start++) {
    if (wanted.every((w, i) => meets(w, textTokens[start + i].stems))) {
      return { start: textTokens[start].start, end: textTokens[start + wanted.length - 1].end };
    }
  }
  return null;
}

/** Review-2 bounds on what the model writes. */
const MAX_WORD_WORDS = 6;
const MAX_WORD_CHARS = 100;
const MAX_TRANSLATION_CHARS = 150;
const MAX_DEFINITION_CHARS = 300;
const MAX_CONTEXT_CHARS = 300;

/** What the token "be" may stand for in `seen` (owner, 2026-11-21: "be in favour of" for "I am in favour of"). */
const BE_FORMS = new Set(["be", "am", "is", "are", "was", "were", "been", "being"]);
const isBeForm = (token: string) => BE_FORMS.has(token) || /\p{L}['’](?:m|re|s)$/u.test(token);

/** A token with British and American spellings made the same: -our/-or, -ise/-ize, -yse/-yze. */
const spellingKey = (token: string) =>
  token
    .replace(/(?<=\p{L}{2})our(s|ed|ing|ite|ites|able|ful|less)?$/u, "or$1")
    .replace(/(?<=\p{L}{2})i[sz](e|es|ed|ing|ation|ations)$/u, "iz$1")
    .replace(/(?<=\p{L}{2})y[sz](e|es|ed|ing)$/u, "yz$1");

/** How a word token stands for a seen token: the same, another spelling of it, the base "be", or not at all. */
function tokenMatch(token: string, seen: string): "same" | "spelling" | "be" | null {
  if (token !== seen && plainApostrophes(token) === plainApostrophes(seen)) return "spelling";
  if (token === seen || meets(stems(token), stems(seen))) return "same";
  if (token === "be" && isBeForm(seen)) return "be";
  const key = (set: Set<string>) => new Set([...set].map(spellingKey));
  return meets(key(stems(token)), key(stems(seen))) ? "spelling" : null;
}

/**
 * The AI's `word` as it is kept when it is tied to the form `seen` it reports, or null when it
 * is not. One word for one seen word: any one-word base form ("took" for "take"). A phrase: its
 * words a run inside seen's, each the same (case-insensitive, or once an ending is stripped on
 * either side), "be" for am/is/are/… (the model's base form is kept), or another spelling of it
 * (owner, 2026-11-21). A word written in another spelling is kept as spelled in seen, so in the text.
 */
function wordTiedToSeen(word: string, seen: string): string | null {
  const w = tokens(word);
  const sMatches = [...seen.matchAll(TOKEN)];
  const s = sMatches.map((m) => m[0].toLowerCase());
  if (w.length === 0 || s.length === 0) return null;
  if (w.length === 1 && s.length === 1) return respell(word, [tokenMatch(w[0], s[0]) === "spelling" ? sMatches[0][0] : null]);
  if (w.length === 1) return null;
  for (let at = 0; at + w.length <= s.length; at++) {
    const how = w.map((token, i) => tokenMatch(token, s[at + i]));
    if (how.every((h) => h !== null)) return respell(word, how.map((h, i) => (h === "spelling" ? sMatches[at + i][0] : null)));
  }
  return null;
}

/** `word` with each token that has a replacement (in order) written as that replacement. */
function respell(word: string, replacements: (string | null)[]): string {
  let i = 0;
  return word.trim().replace(TOKEN, (token) => replacements[i++] ?? token);
}

/** The sentence of `text` around [start, end): from the last . ! ? or blank line before it to the next one, at most 300 characters. */
function sentenceAround(text: string, start: number, end: number): string {
  const before = text.slice(0, start);
  const stops = [...before.matchAll(/[.!?](?=\s)|\n\s*\n/g)];
  const from = stops.length ? stops[stops.length - 1].index! + stops[stops.length - 1][0].length : 0;
  const after = /[.!?](?=\s|$)|\n\s*\n/.exec(text.slice(end));
  const to = after ? end + after.index + (after[0].startsWith("\n") ? 0 : 1) : text.length;
  const sentence = text.slice(from, to).replace(/\s+/g, " ").trim();
  if (sentence.length <= MAX_CONTEXT_CHARS) return sentence;
  // Too long: a window of 300 characters around the word.
  const flat = text.slice(from, to).replace(/\s+/g, " ");
  const lead = text.slice(from, start).replace(/\s+/g, " ").length;
  const span = Math.min(text.slice(start, end).replace(/\s+/g, " ").length, MAX_CONTEXT_CHARS);
  const windowStart = Math.max(0, Math.min(lead - Math.floor((MAX_CONTEXT_CHARS - span) / 2), flat.length - MAX_CONTEXT_CHARS));
  return flat.slice(windowStart, windowStart + MAX_CONTEXT_CHARS).trim();
}

export function checkPdfReply(raw: string, request: PdfWordsRequest): PdfCheck {
  const parsed = parse(raw);
  if (
    typeof parsed === "object" &&
    parsed !== null &&
    !Array.isArray(parsed) &&
    Object.keys(parsed).length === 1 &&
    (parsed as Record<string, unknown>).no_english === true
  ) {
    return { ok: false, error: "no_english_text" };
  }
  if (!Array.isArray(parsed)) return NOT_PICKED;
  const entries: ReplyWord[] = [];
  for (const value of parsed) {
    const entry = readEntry(value);
    if (!entry) return NOT_PICKED;
    entries.push(entry);
  }

  const collection = new Set(request.collectionWords.map(wordKey));
  const byKey = new Map<string, ReplyWord>();
  for (const entry of entries) if (!byKey.has(wordKey(entry.word))) byKey.set(wordKey(entry.word), entry);

  // Every highlight, translated, first and in the order sent (AC-08, AC-12b, AC-21).
  const words: PdfWord[] = [];
  const taken = new Set<string>();
  let counted = 0;
  for (const highlight of request.highlights) {
    const key = wordKey(highlight.text);
    if (taken.has(key)) continue;
    const entry = byKey.get(key);
    if (!entry || entry.translation.trim() === "" || entry.translation.trim().length > MAX_TRANSLATION_CHARS) return NOT_PICKED;
    taken.add(key);
    const inCollection = collection.has(key);
    if (!inCollection) counted++;
    // The app's sentence; the model's only when the app had none.
    const context = highlight.sentence.trim() !== "" ? highlight.sentence : entry.context.trim().slice(0, MAX_CONTEXT_CHARS);
    words.push({
      word: highlight.text,
      translation: entry.translation.trim(),
      definition: entry.definition.trim().slice(0, MAX_DEFINITION_CHARS).trim(),
      context,
      // The highlight is the word as the sentence writes it.
      ...(context.includes(highlight.text) ? { form: highlight.text } : {}),
      highlight: true,
      inCollection,
    });
  }

  // The AI's words: on the chosen pages (the text only, never the sentences), tied to the form
  // seen there, bounded, new and translated (AC-14, AC-26). The context is the Worker's own.
  const room = request.maximum - counted;
  let textTokens: TextToken[] | null = null;
  let added = 0;
  for (const entry of entries) {
    if (added >= room) break;
    const key = wordKey(entry.word);
    const word = entry.word.trim();
    const translation = entry.translation.trim();
    const definition = entry.definition.trim();
    if (taken.has(key) || collection.has(key) || translation === "") continue;
    if (word.length > MAX_WORD_CHARS || tokens(word).length > MAX_WORD_WORDS) continue;
    if (translation.length > MAX_TRANSLATION_CHARS || definition.length > MAX_DEFINITION_CHARS) continue;
    let place = entry.seen.trim() !== "" ? findForm(request.text, entry.seen) : null;
    const tied = place ? wordTiedToSeen(word, entry.seen) : null;
    if (!tied) place = null;
    place ??= findByEnding(
      (textTokens ??= [...request.text.matchAll(TOKEN)].map((m) => ({
        stems: stems(plainApostrophes(m[0]).toLowerCase()),
        start: m.index!,
        end: m.index! + m[0].length,
      }))),
      word
    );
    if (!place) continue;
    const kept = tied ?? word;
    if (taken.has(wordKey(kept)) || collection.has(wordKey(kept))) continue;
    taken.add(key);
    taken.add(wordKey(kept));
    added++;
    const context = sentenceAround(request.text, place.start, place.end);
    // The span the word stands at in the text is its form there.
    const form = request.text.slice(place.start, place.end);
    words.push({
      word: kept,
      translation,
      definition,
      context,
      ...(form.trim() !== "" && context.includes(form) ? { form } : {}),
      highlight: false,
      inCollection: false,
    });
  }
  return { ok: true, words };
}
