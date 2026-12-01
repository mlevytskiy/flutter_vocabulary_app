// POST /words/context (Words: autofill context with AI, owner 2026-12-01): one new English sentence
// for a row's context. It reuses the learn data "sentence" prompt and its check, and takes one unit of
// the learn data allowance, but is never cached: every press asks the AI again, and the sentence the
// row has now ("avoid") is sent so the new one differs from it. App-only, behind the secret.
//
// Imports carry the `.ts` extension so the Node tests can load this module directly.

import { jsonResponse } from "../http.ts";
import { logEvent } from "../log.ts";
import type { RouteContext, RouteDefinition } from "../routing";
import { GROUPING_MODEL } from "../story/models.ts";
import { writeText } from "../story/providers/text.ts";
import { takeLearnData } from "./allowance.ts";
import { checkValue, MAX_CONTEXT_LENGTH, parseDataReply } from "./data.ts";
import { dataPrompt } from "./prompts.ts";

const MAX_WORD_LENGTH = 100;
const MAX_TRANSLATION_LENGTH = 200;
const TIMEOUT_MS = 25_000;

export interface WordContextRequest {
  word: string;
  translation: string;
  avoid?: string;
}

/** `{word, translation?, avoid?}`, or the reason it is not one. */
export function parseWordContextRequest(body: unknown): WordContextRequest | { error: string } {
  if (typeof body !== "object" || body === null || Array.isArray(body)) return { error: "Body must be a JSON object" };
  const { word, translation = "", avoid } = body as Record<string, unknown>;
  if (typeof word !== "string" || word.trim() === "" || word.length > MAX_WORD_LENGTH) {
    return { error: `word must be 1-${MAX_WORD_LENGTH} characters` };
  }
  if (typeof translation !== "string" || translation.length > MAX_TRANSLATION_LENGTH) {
    return { error: `translation may hold at most ${MAX_TRANSLATION_LENGTH} characters` };
  }
  if (avoid !== undefined && (typeof avoid !== "string" || avoid.length > MAX_CONTEXT_LENGTH)) {
    return { error: `avoid may hold at most ${MAX_CONTEXT_LENGTH} characters` };
  }
  const trimmed = typeof avoid === "string" ? avoid.trim() : "";
  return { word: word.trim(), translation, ...(trimmed ? { avoid: trimmed } : {}) };
}

async function handleWordContext({ request, env }: RouteContext): Promise<Response> {
  const started = Date.now();
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "Body must be JSON", code: "bad_request" }, 400);
  }
  const parsed = parseWordContextRequest(body);
  if ("error" in parsed) return jsonResponse({ error: parsed.error, code: "bad_request" }, 400);
  const log = (outcome: string) => logEvent("word context", { outcome, ms: Date.now() - started });

  if (!(await takeLearnData(env))) {
    log("day_limit");
    return jsonResponse({ error: "Today's AI limit is reached", code: "day_limit" }, 429);
  }
  const w = { rowId: "w", word: parsed.word, translation: parsed.translation };
  const prompt = dataPrompt("sentence", [w]);
  const system = parsed.avoid
    ? `${prompt.system}\nThe learner already has this sentence for the word; write a clearly different one: ${JSON.stringify(parsed.avoid)}`
    : prompt.system;
  const result = await writeText(env, {
    model: GROUPING_MODEL,
    system,
    user: prompt.user,
    maxOutputTokens: 400,
    timeoutMs: Number(env.LEARN_AI_TIMEOUT_MS) || TIMEOUT_MS,
  });
  const items = result.failed === undefined ? parseDataReply(result.text) : undefined;
  const value = items?.[0] === undefined ? undefined : checkValue("sentence", items[0], w);
  const sentence = typeof value?.sentence === "string" ? value.sentence : undefined;
  if (!sentence) {
    log(result.failed ?? "unreadable");
    return jsonResponse({ error: "Could not write a sentence", code: "context_failed" }, 502);
  }
  log("ok");
  return jsonResponse({ sentence });
}

export const wordContextRoute: RouteDefinition = { method: "POST", pattern: /^\/words\/context$/, public: false, handler: handleWordContext };
