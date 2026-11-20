// words-from-pdf T7: POST /pdf/words, one test per response in
// docs/features/words-from-pdf/contracts/openapi.yaml. The AI is the local stub
// (test/anthropic-stub.mjs, its PDF branch); the allowance is the real D1 tables.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { appHeaders, baseUrl, d1 } from "./helpers.mjs";

const stubUrl = process.env.VOCAB_API_AI_STUB_URL;
const stub = async () => (await fetch(`${stubUrl}__calls`)).json();

const TEXT = "The harbour was quiet. The tide came in slowly through the fog, and the ships were reluctant to leave.";
const request = (overrides = {}) => ({
  text: TEXT,
  highlights: [
    { text: "reluctant", sentence: "The ships were reluctant to leave." },
    { text: "came in", sentence: "The tide came in slowly through the fog." },
  ],
  rules: "Pick useful words.",
  level: "b1",
  maximum: 10,
  collectionWords: ["Came In"],
  ...overrides,
});

// Own addresses (198.18.1.x), so these requests never count against the 10.x addresses
// `appHeaders` gives every other file under the shared per-IP limit of 20 a minute.
let client = 0;
const headers = () => appHeaders({ "content-type": "application/json", "cf-connecting-ip": `198.18.1.${++client}` });

async function pick(body, requestHeaders = headers()) {
  const res = await fetch(`${baseUrl}/pdf/words`, {
    method: "POST",
    headers: requestHeaders,
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
  return { status: res.status, body: await res.json() };
}

// The day total is shared by every address, so each test starts from an empty day.
beforeEach(() => d1("DELETE FROM all_pdf_imports"));

test("401: no app secret, nothing picked and the allowance untouched", async () => {
  const before = (await stub()).count;
  const { status, body } = await pick(request(), { "content-type": "application/json", "cf-connecting-ip": "198.18.0.60" });
  assert.equal(status, 401);
  assert.deepEqual(body, { error: "Unauthorized" });
  assert.equal((await stub()).count, before);
  assert.equal(d1("SELECT count(*) AS n FROM all_pdf_imports")[0].n, 0);
});

test("413 too_large past 400 000 bytes, before the bounds, the allowance or the AI", async () => {
  const before = (await stub()).count;
  const { status, body } = await pick(request({ text: "é".repeat(200_001) })); // 400 002 bytes of text alone
  assert.equal(status, 413);
  assert.equal(body.code, "too_large");
  assert.equal(typeof body.error, "string");
  assert.equal((await stub()).count, before);
  assert.equal(d1("SELECT count(*) AS n FROM all_pdf_imports")[0].n, 0);
});

test("400 bad_request for a broken body or a bound, before the allowance or the AI", async () => {
  const before = (await stub()).count;
  const cases = ["not json", [], { ...request(), extra: 1 }, { ...request(), text: "" }, { ...request(), maximum: 0 },
    { ...request(), level: "d1" }, { ...request(), rules: " " }, { ...request(), rules: "x".repeat(801) },
    (({ collectionWords, ...rest }) => rest)(request())];
  for (const body of cases) {
    const res = await pick(body);
    assert.equal(res.status, 400, JSON.stringify(body).slice(0, 80));
    assert.equal(res.body.code, "bad_request");
    assert.equal(typeof res.body.error, "string");
  }
  assert.equal((await stub()).count, before);
  assert.equal(d1("SELECT count(*) AS n FROM all_pdf_imports")[0].n, 0);
});

test("200: highlights first in the order sent, the in-collection one marked, then AI words in the text", async () => {
  const { status, body } = await pick(request());
  assert.equal(status, 200);
  assert.deepEqual(body.words.map((w) => [w.word, w.highlight, w.inCollection]), [
    ["reluctant", true, false],
    ["came in", true, true],
    ["harbour", false, false],
    ["tide", false, false],
    ["fog", false, false],
  ]);
  assert.equal(body.words[0].translation, "переклад reluctant");
  assert.equal(body.words[0].context, "The ships were reluctant to leave.");
  // The same model as the photo import, its time and its tokens.
  assert.equal(body.model, "claude-sonnet-5");
  assert.equal(Number.isInteger(body.aiMs), true);
  assert.equal(body.inputTokens, 1200);
  assert.equal(body.outputTokens, 340);
  const { last } = await stub();
  assert.equal(last.model, "claude-sonnet-5");
  // review-6: (2 highlights + room 9) x 90 + 400; review-2: an AI word's context is the text's sentence.
  assert.equal(last.max_tokens, (2 + 9) * 250 + 1000);
  assert.equal(body.words[2].context, "The harbour was quiet.");
  assert.equal(d1("SELECT used FROM all_pdf_imports")[0].used, 1);
});

test("200: the maximum cuts the AI words, never a highlight", async () => {
  const { status, body } = await pick(request({ maximum: 2 }));
  assert.equal(status, 200);
  assert.deepEqual(body.words.map((w) => w.word), ["reluctant", "came in", "harbour"]);
});

test("422 no_english_text when the model finds no English running text", async () => {
  const { status, body } = await pick(request({ text: "STUB:pdf-no-english Текст українською." }));
  assert.equal(status, 422);
  assert.equal(body.code, "no_english_text");
  assert.equal(body.words, undefined);
});

test("502 words_not_picked for an essay or a failed reply; never a partial list", async () => {
  for (const marker of ["STUB:pdf-essay", "STUB:pdf-error"]) {
    const { status, body } = await pick(request({ text: `${TEXT} ${marker}` }));
    assert.equal(status, 502, marker);
    assert.equal(body.code, "words_not_picked", marker);
    assert.equal(body.words, undefined, marker);
  }
});

test("502 reply_too_long when the reply is cut off at max_tokens; never a partial list", async () => {
  const { status, body } = await pick(request({ text: `${TEXT} STUB:pdf-cutoff` }));
  assert.equal(status, 502);
  assert.equal(body.code, "reply_too_long");
  assert.equal(typeof body.error, "string");
  assert.equal(body.words, undefined);
});

test("504 ai_timeout when the model is too slow, within the time limit", async () => {
  const startedAt = Date.now();
  const { status, body } = await pick(request({ text: `${TEXT} STUB:pdf-slow` }));
  assert.equal(status, 504);
  assert.equal(body.code, "ai_timeout");
  assert.equal(body.words, undefined);
  // The tests shorten the 105 s abort to 1 s; the stub answers after 2 s.
  assert.ok(Date.now() - startedAt < 1900, `answered after ${Date.now() - startedAt} ms`);
});
