/**
 * The PDF reply check (words-from-pdf ADR-0005, sad §8). Never trust the model for the
 * invariants: the reply is parsed strictly as the word array (or exactly `{"no_english": true}`);
 * every highlight must come back translated, and is returned first in the order sent; the AI's
 * words are kept only when they are on the chosen pages, translated, new and not in the
 * collection, up to the maximum minus the counted highlights. Complete or an error, never partial.
 */

import { wordKey, type PdfWordsRequest } from "./prompt.ts";

/** One word of the checked list (contracts/openapi.yaml `PdfWord`). */
export interface PdfWord {
  word: string;
  translation: string;
  definition: string;
  context: string;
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

/** True when `form` is in `text` as whole words, case-insensitive, any run of spaces matching any other. */
function containsForm(text: string, form: string): boolean {
  const parts = form.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return false;
  const pattern = `(?<![\\p{L}\\p{N}])${parts.map(escape).join("\\s+")}(?![\\p{L}\\p{N}])`;
  return new RegExp(pattern, "iu").test(text);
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

const tokens = (s: string) => s.toLowerCase().match(/[\p{L}\p{N}]+(?:['’-][\p{L}\p{N}]+)*/gu) ?? [];

/** The fallback: each word of `word` matches the text word at the same place once an ending is stripped on either side. */
function containsByEnding(textStems: Set<string>[], word: string): boolean {
  const wanted = tokens(word).map(stems);
  if (wanted.length === 0) return false;
  const meets = (a: Set<string>, b: Set<string>) => [...a].some((s) => b.has(s));
  for (let start = 0; start + wanted.length <= textStems.length; start++) {
    if (wanted.every((w, i) => meets(w, textStems[start + i]))) return true;
  }
  return false;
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
    if (!entry || entry.translation.trim() === "") return NOT_PICKED;
    taken.add(key);
    const inCollection = collection.has(key);
    if (!inCollection) counted++;
    words.push({
      word: highlight.text,
      translation: entry.translation.trim(),
      definition: entry.definition.trim(),
      context: highlight.sentence.trim() !== "" ? highlight.sentence : entry.context.trim(),
      highlight: true,
      inCollection,
    });
  }

  // The AI's words: on the chosen pages (the text only, never the sentences), new, translated (AC-14, AC-26).
  const room = request.maximum - counted;
  let textStems: Set<string>[] | null = null;
  let added = 0;
  for (const entry of entries) {
    if (added >= room) break;
    const key = wordKey(entry.word);
    if (taken.has(key) || collection.has(key) || entry.translation.trim() === "") continue;
    const found =
      (entry.seen.trim() !== "" && containsForm(request.text, entry.seen)) ||
      containsByEnding((textStems ??= tokens(request.text).map(stems)), entry.word);
    if (!found) continue;
    taken.add(key);
    added++;
    words.push({
      word: entry.word.trim(),
      translation: entry.translation.trim(),
      definition: entry.definition.trim(),
      context: entry.context.trim(),
      highlight: false,
      inCollection: false,
    });
  }
  return { ok: true, words };
}
