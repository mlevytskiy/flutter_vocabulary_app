import type { Env } from "../env";
import { jsonResponse } from "../http";
import { logEvent } from "../log";
import type { RouteContext, RouteDefinition } from "../routing";
import { takePdfImport } from "./allowance";
import { readBodyWithin } from "./body";
import { checkPdfReply } from "./check";
import { buildPdfPrompt, pdfMaxTokens, validatePdfRequest, type PdfWordsRequest } from "./prompt";

// POST /pdf/words (words-from-pdf, docs/features/words-from-pdf/contracts/openapi.yaml). The app
// sends the cleaned text of the chosen pages, the highlights, the Rules, the level, the maximum
// and the collection's words; the Worker checks the size and the bounds, takes one import from
// the allowance (ADR-0006), asks the photo import's model once and checks the reply (ADR-0005):
// the checked list or an error, never a partial list. Secret-gated and rate-limited by the
// `fetch` handler like every non-public route (AC-15). Logs carry counts only, never the text or
// the Rules (sad §8 Privacy).

const DEFAULT_API_URL = "https://api.anthropic.com/";
/** The photo import's model (`/analyze`), as the owner decided for PDF imports. */
const PDF_MODEL = "claude-sonnet-5";
/** The Worker answers by 110 s (the app gives up at 120 s), so the model call is aborted at 105 s. */
const AI_TIMEOUT_MS = 105_000;
/** The whole body: 150 000 characters of text plus highlights, Rules, collection words and JSON. */
const MAX_BODY_BYTES = 400_000;

type ErrorCode =
  | "bad_request"
  | "too_large"
  | "no_english_text"
  | "too_many_imports"
  | "reply_too_long"
  | "ai_timeout"
  | "words_not_picked";

/** The model's reply was cut off at max_tokens (the cause is known, so the app can say so). */
class ReplyTooLongError extends Error {
  override name = "ReplyTooLongError";
}

const fail = (status: number, code: ErrorCode, error: string) => jsonResponse({ error, code }, status);

interface MessagesResponse {
  stop_reason?: string;
  content?: Array<{ type: string; text?: string }>;
  usage?: { input_tokens?: number; output_tokens?: number; cache_read_input_tokens?: number; cache_creation_input_tokens?: number };
}

interface ModelReply {
  text: string;
  aiMs: number;
  inputTokens: number;
  outputTokens: number;
}

async function callModel(env: Env, req: PdfWordsRequest): Promise<ModelReply> {
  const { system, user } = buildPdfPrompt(req);
  const timeoutMs = Number(env.PDF_AI_TIMEOUT_MS) || AI_TIMEOUT_MS;
  const startedAt = Date.now();
  const response = await fetch(new URL("v1/messages", env.ANTHROPIC_API_URL || DEFAULT_API_URL), {
    method: "POST",
    headers: {
      "x-api-key": env.ANTHROPIC_API_KEY,
      "anthropic-version": "2023-06-01",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      model: PDF_MODEL,
      // About 90 tokens a word plus room for the array (ADR-0005).
      max_tokens: pdfMaxTokens(req),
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

async function handlePdfWords({ request, env }: RouteContext): Promise<Response> {
  // The declared length first, then the stream, never read past the limit.
  const text = await readBodyWithin(request, MAX_BODY_BYTES);
  if (text === null) {
    return fail(413, "too_large", "The PDF text is too large");
  }
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return fail(400, "bad_request", "Body must be JSON");
  }
  const validation = validatePdfRequest(body);
  if (!validation.ok) return fail(400, "bad_request", validation.error);
  const req = validation.request;

  const address = request.headers.get("cf-connecting-ip") ?? "unknown";
  const take = await takePdfImport(env, address);
  if (take.outcome === "refused") {
    logEvent("pdf import refused", { reason: take.reason });
    return fail(429, "too_many_imports", "Too many PDF imports. Wait a few minutes and try again.");
  }

  const counts = { textChars: req.text.length, highlights: req.highlights.length, maximum: req.maximum };
  let reply: ModelReply;
  try {
    reply = await callModel(env, req);
  } catch (err) {
    // The reason only -- never the text or the Rules.
    logEvent("pdf import failed", { model: PDF_MODEL, ...counts, reason: err instanceof Error ? err.name + ": " + err.message.slice(0, 200) : "unknown" });
    if (err instanceof ReplyTooLongError) return fail(502, "reply_too_long", "The AI's answer did not fit, choose fewer pages or a lower maximum");
    // AbortSignal.timeout rejects with a TimeoutError DOMException.
    if (err instanceof Error && (err.name === "TimeoutError" || err.name === "AbortError")) {
      return fail(504, "ai_timeout", "The AI took too long, choose fewer pages or a lower maximum");
    }
    return fail(502, "words_not_picked", "The words could not be picked, please try again");
  }

  const { aiMs, inputTokens, outputTokens } = reply;
  const checked = checkPdfReply(reply.text, req);
  const usage = { model: PDF_MODEL, ...counts, aiMs, inputTokens, outputTokens };
  if (!checked.ok) {
    logEvent("pdf import", { ...usage, outcome: checked.error });
    return checked.error === "no_english_text"
      ? fail(422, "no_english_text", "No English text found on these pages")
      : fail(502, "words_not_picked", "The words could not be picked, please try again");
  }
  logEvent("pdf import", { ...usage, outcome: "words", words: checked.words.length });
  return jsonResponse({ words: checked.words, model: PDF_MODEL, aiMs, inputTokens, outputTokens });
}

export const pdfRoutes: RouteDefinition[] = [{ method: "POST", pattern: /^\/pdf\/words$/, public: false, handler: handlePdfWords }];
