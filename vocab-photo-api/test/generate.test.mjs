// words-from-ai: POST /words/generate. The AI is the local stub (test/anthropic-stub.mjs, its
// "vocabulary on a topic" branch); the allowance is the real D1 tables.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { appHeaders, baseUrl, d1 } from "./helpers.mjs";

const stubUrl = process.env.VOCAB_API_AI_STUB_URL;
const stub = async () => (await fetch(`${stubUrl}__calls`)).json();

const request = (overrides = {}) => ({ topic: "At the sea", count: 10, level: "b1", collectionWords: ["FOG"], ...overrides });

// Own addresses (198.18.2.x), apart from every other file's.
let client = 0;
const headers = () => appHeaders({ "content-type": "application/json", "cf-connecting-ip": `198.18.2.${++client}` });

async function generate(body, requestHeaders = headers()) {
  const res = await fetch(`${baseUrl}/words/generate`, {
    method: "POST",
    headers: requestHeaders,
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
  return { status: res.status, body: await res.json() };
}

const used = () => d1("SELECT coalesce(sum(used), 0) AS n FROM all_ai_word_imports")[0].n;

beforeEach(() => d1("DELETE FROM all_ai_word_imports"));

test("401: no app secret, nothing generated and the allowance untouched", async () => {
  const before = (await stub()).count;
  const { status } = await generate(request(), { "content-type": "application/json", "cf-connecting-ip": "198.18.2.250" });
  assert.equal(status, 401);
  assert.equal((await stub()).count, before);
  assert.equal(used(), 0);
});

test("400 bad_request for a broken body or a bound, before the allowance or the AI", async () => {
  const before = (await stub()).count;
  const cases = ["not json", [], { ...request(), extra: 1 }, { ...request(), topic: " " }, { ...request(), topic: "x".repeat(201) },
    { ...request(), count: 0 }, { ...request(), count: 51 }, { ...request(), count: 2.5 }, { ...request(), level: "d1" },
    (({ collectionWords, ...rest }) => rest)(request())];
  for (const body of cases) {
    const res = await generate(body);
    assert.equal(res.status, 400, JSON.stringify(body).slice(0, 80));
    assert.equal(res.body.code, "bad_request");
  }
  assert.equal((await stub()).count, before);
  assert.equal(used(), 0);
});

test("200: the checked words with example contexts, no repeats, no collection words, no untranslated", async () => {
  const { status, body } = await generate(request());
  assert.equal(status, 200);
  assert.deepEqual(body.words.map((w) => w.word), ["harbour", "tide"]);
  assert.deepEqual(body.words[0], {
    word: "harbour", translation: "переклад harbour", definition: "The meaning of harbour.", context: "A line with harbour.",
    highlight: false, inCollection: false,
  });
  assert.equal(body.model, "claude-sonnet-5");
  assert.equal(typeof body.aiMs, "number");
  assert.equal(body.inputTokens, 1200);
  assert.equal(body.outputTokens, 340);
  assert.equal(used(), 1);
  const sent = (await stub()).last;
  assert.equal(sent.max_tokens, 10 * 250 + 1000);
  assert.match(sent.system, /exactly 10 different English words/);
  assert.match(sent.system, /level B1/);
  assert.match(sent.messages[0].content, /<topic>\nAt the sea\n<\/topic>/);
});

test("200: never more than the count", async () => {
  const { status, body } = await generate(request({ count: 1, collectionWords: [] }));
  assert.equal(status, 200);
  assert.deepEqual(body.words.map((w) => w.word), ["harbour"]);
});

test("502 words_not_generated for prose, an AI error, or nothing left", async () => {
  for (const topic of ["STUB:gen-essay", "STUB:gen-error"]) {
    const { status, body } = await generate(request({ topic }));
    assert.equal(status, 502, topic);
    assert.equal(body.code, "words_not_generated");
  }
  const none = await generate(request({ collectionWords: ["harbour", "tide", "fog"] }));
  assert.equal(none.status, 502);
  assert.equal(none.body.code, "words_not_generated");
  assert.equal(used(), 3, "every Generate that reached the AI counts");
});

test("502 reply_too_long when the answer is cut off", async () => {
  const { status, body } = await generate(request({ topic: "STUB:gen-cutoff" }));
  assert.equal(status, 502);
  assert.equal(body.code, "reply_too_long");
});

test("429 too_many_imports past 10 a window for one address, apart from PDF imports", async () => {
  const address = headers();
  for (let i = 0; i < 10; i++) assert.equal((await generate(request(), address)).status, 200, `call ${i + 1}`);
  const before = (await stub()).count;
  const { status, body } = await generate(request(), address);
  assert.equal(status, 429);
  assert.equal(body.code, "too_many_imports");
  assert.equal((await stub()).count, before);
  assert.equal(d1("SELECT count(*) AS n FROM all_pdf_imports WHERE used > 0")[0].n, 0, "PDF imports untouched");
});

test("gap-read word forms: an entry's form is kept only as a piece of its example", async () => {
  const { checkGenerateReply } = await import("../src/generate/prompt.ts");
  const raw = JSON.stringify([
    { word: "drive", translation: "їхати", definition: "d", example: "She drove home.", form: "drove" },
    { word: "come up", translation: "з'являтися", definition: "d", example: "It came up.", form: "come up" },
    { word: "wary", translation: "обережний", definition: "d", example: "Be wary." },
  ]);
  const out = checkGenerateReply(raw, { topic: "t", count: 5, level: "b1", collectionWords: [] });
  assert.equal(out[0].form, "drove");
  assert.equal("form" in out[1], false);
  assert.equal("form" in out[2], false);
});
