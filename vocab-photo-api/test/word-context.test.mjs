// POST /words/context (Words: autofill context with AI, owner 2026-12-01). Runs against the local
// Worker, whose AI is test/anthropic-stub.mjs (the learn data "sentence" answer).
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { test } from "node:test";
import { appHeaders, baseUrl } from "./helpers.mjs";
import { parseWordContextRequest } from "../src/learn/word-context.ts";

const stubUrl = process.env.VOCAB_API_AI_STUB_URL;
const stubCalls = async () => (await fetch(new URL("__calls", stubUrl))).json();
const post = (body) =>
  fetch(`${baseUrl}/words/context`, {
    method: "POST",
    headers: appHeaders({ "content-type": "application/json" }),
    body: typeof body === "string" ? body : JSON.stringify(body),
  });

test("a request is a word, an optional translation and an optional sentence to avoid", () => {
  assert.deepEqual(parseWordContextRequest({ word: " bank " }), { word: "bank", translation: "" });
  assert.deepEqual(parseWordContextRequest({ word: "bank", translation: "берег", avoid: "  " }), { word: "bank", translation: "берег" });
  assert.deepEqual(parseWordContextRequest({ word: "bank", avoid: " Old one. " }), { word: "bank", translation: "", avoid: "Old one." });
  for (const bad of [null, [], {}, { word: " " }, { word: "x".repeat(101) }, { word: "a", translation: 1 }, { word: "a", avoid: 5 }]) {
    assert.ok("error" in parseWordContextRequest(bad), JSON.stringify(bad));
  }
});

test("answers one sentence with the word, asking the AI every time (no cache)", async () => {
  const word = `word${randomUUID().slice(0, 8)}`;
  const before = (await stubCalls()).count;
  const first = await post({ word, translation: "переклад" });
  assert.equal(first.status, 200);
  const { sentence } = await first.json();
  assert.ok(sentence.includes(word), sentence);
  const again = await post({ word, translation: "переклад", avoid: sentence });
  assert.equal(again.status, 200);
  const calls = await stubCalls();
  assert.equal(calls.count, before + 2, "not cached");
  assert.ok(JSON.stringify(calls.last).includes("clearly different"), "the old sentence is sent to avoid");
});

test("a bad body is 400 and asks nothing; a failing AI is 502 context_failed", async () => {
  const before = (await stubCalls()).count;
  assert.equal((await post("nope")).status, 400);
  assert.equal((await post({ word: "" })).status, 400);
  assert.equal((await stubCalls()).count, before);
  const res = await post({ word: "STUB:malformed" });
  assert.equal(res.status, 502);
  assert.equal((await res.json()).code, "context_failed");
});
