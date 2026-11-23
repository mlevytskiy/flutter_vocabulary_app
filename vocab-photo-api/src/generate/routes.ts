import type { Env } from "../env";
import { jsonResponse } from "../http";
import { logEvent } from "../log";
import { readBodyWithin } from "../pdf/body";
import type { RouteContext, RouteDefinition } from "../routing";
import { takeGenerateImport } from "./allowance";
import { buildGeneratePrompt, checkGenerateReply, generateMaxTokens, validateGenerateRequest, type GenerateRequest } from "./prompt";

// POST /words/generate (words-from-ai, docs/features/words-from-ai/spec.md). The app sends a
// topic, how many words, the level and the collection's words; the Worker checks the bounds,
// takes one unit from its own allowance, asks the PDF import's model once and checks the reply:
// the checked list or an error, never a retry. Secret-gated and rate-limited by the `fetch`
// handler like every non-public route. Logs carry counts only, never the topic.

const DEFAULT_API_URL = "https://api.anthropic.com/";
/** The PDF import's model (src/pdf/routes.ts). */
const GENERATE_MODEL = "claude-sonnet-5";
/** The Worker answers by 110 s (the app gives up at 120 s), so the model call is aborted at 105 s. */
const AI_TIMEOUT_MS = 105_000;
const MAX_BODY_BYTES = 64_000;

type ErrorCode = "bad_request" | "too_large" | "too_many_imports" | "reply_too_long" | "ai_timeout" | "words_not_generated";

class ReplyTooLongError extends Error {
  override name = "ReplyTooLongError";
}

const fail = (status: number, code: ErrorCode, error: string) => jsonResponse({ error, code }, status);

interface MessagesResponse {
  stop_reason?: string;
  content?: Array<{ type: string; text?: string }>;
  usage?: { input_tokens?: number; output_tokens?: number; cache_read_input_tokens?: number; cache_creation_input_tokens?: number };
}

async function callModel(env: Env, req: GenerateRequest) {
  const { system, user } = buildGeneratePrompt(req);
  const timeoutMs = Number(env.GENERATE_AI_TIMEOUT_MS) || AI_TIMEOUT_MS;
  const startedAt = Date.now();
  const response = await fetch(new URL("v1/messages", env.ANTHROPIC_API_URL || DEFAULT_API_URL), {
    method: "POST",
    headers: {
      "x-api-key": env.ANTHROPIC_API_KEY,
      "anthropic-version": "2023-06-01",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      model: GENERATE_MODEL,
      max_tokens: generateMaxTokens(req),
      system,
      messages: [{ role: "user", content: user }],
    }),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!response.ok) {
    const detail = await response.text().catch(() => "");
    throw new Error(`Anthropic API error (${response.status}): ${detail.slice(0, 300)}`);
  }
  const data = (await response.json()) as MessagesResponse;
  if (data.stop_reason === "max_tokens") throw new ReplyTooLongError("reply cut off at max_tokens");
  if (data.stop_reason !== "end_turn") throw new Error(`reply did not finish (stop_reason ${data.stop_reason})`);
  const text = data.content?.find((block) => block.type === "text" && typeof block.text === "string")?.text;
  if (!text) throw new Error("reply has no text");
  const u = data.usage ?? {};
  return {
    text,
    aiMs: Date.now() - startedAt,
    inputTokens: (u.input_tokens ?? 0) + (u.cache_read_input_tokens ?? 0) + (u.cache_creation_input_tokens ?? 0),
    outputTokens: u.output_tokens ?? 0,
  };
}

async function handleGenerate({ request, env }: RouteContext): Promise<Response> {
  const text = await readBodyWithin(request, MAX_BODY_BYTES);
  if (text === null) return fail(413, "too_large", "The request is too large");
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return fail(400, "bad_request", "Body must be JSON");
  }
  const validation = validateGenerateRequest(body);
  if (!validation.ok) return fail(400, "bad_request", validation.error);
  const req = validation.request;

  const address = request.headers.get("cf-connecting-ip") ?? "unknown";
  const take = await takeGenerateImport(env, address);
  if (take.outcome === "refused") {
    logEvent("ai words refused", { reason: take.reason });
    return fail(429, "too_many_imports", "Too many AI word lists. Wait a few minutes and try again.");
  }

  const counts = { count: req.count, level: req.level, collectionWords: req.collectionWords.length };
  let reply: Awaited<ReturnType<typeof callModel>>;
  try {
    reply = await callModel(env, req);
  } catch (err) {
    logEvent("ai words failed", { model: GENERATE_MODEL, ...counts, reason: err instanceof Error ? err.name + ": " + err.message.slice(0, 200) : "unknown" });
    if (err instanceof ReplyTooLongError) return fail(502, "reply_too_long", "The AI's answer did not fit, ask for fewer words");
    if (err instanceof Error && (err.name === "TimeoutError" || err.name === "AbortError")) {
      return fail(504, "ai_timeout", "The AI took too long, ask for fewer words");
    }
    return fail(502, "words_not_generated", "The words could not be generated, please try again");
  }

  const { aiMs, inputTokens, outputTokens } = reply;
  const words = checkGenerateReply(reply.text, req);
  const usage = { model: GENERATE_MODEL, ...counts, aiMs, inputTokens, outputTokens };
  if (words === null) {
    logEvent("ai words", { ...usage, outcome: "words_not_generated" });
    return fail(502, "words_not_generated", "The words could not be generated, please try again");
  }
  logEvent("ai words", { ...usage, outcome: "words", words: words.length });
  return jsonResponse({ words, model: GENERATE_MODEL, aiMs, inputTokens, outputTokens });
}

export const generateRoutes: RouteDefinition[] = [{ method: "POST", pattern: /^\/words\/generate$/, public: false, handler: handleGenerate }];
