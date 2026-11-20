// words-from-pdf review-8: the body is refused as too large from its content-length before it is
// read, and a body without one is read only up to 400 000 bytes.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readBodyWithin } from "../src/pdf/body.ts";

const LIMIT = 400_000;

function streamOf(chunks, pulled) {
  let i = 0;
  return new ReadableStream({
    pull(controller) {
      pulled.count++;
      if (i < chunks.length) controller.enqueue(chunks[i++]);
      else controller.close();
    },
  }, { highWaterMark: 0 }); // pulled only when read
}

test("a content-length over 400 000 is too large and the body is never read", async () => {
  const pulled = { count: 0 };
  const result = await readBodyWithin(
    { headers: new Headers({ "content-length": "400001" }), body: streamOf([new Uint8Array(10)], pulled) },
    LIMIT
  );
  assert.equal(result, null);
  assert.equal(pulled.count, 0);
});

test("without a content-length, reading stops past 400 000 bytes", async () => {
  const pulled = { count: 0 };
  const chunks = Array.from({ length: 100 }, () => new Uint8Array(100_000).fill(32));
  const result = await readBodyWithin({ headers: new Headers(), body: streamOf(chunks, pulled) }, LIMIT);
  assert.equal(result, null);
  assert.ok(pulled.count <= 6, `pulled ${pulled.count} chunks`);
});

test("a body within the limit is read whole as UTF-8 text", async () => {
  const pulled = { count: 0 };
  const bytes = new TextEncoder().encode('{"text":"é"}');
  const result = await readBodyWithin(
    { headers: new Headers({ "content-length": String(bytes.length) }), body: streamOf([bytes.slice(0, 10), bytes.slice(10)], pulled) },
    LIMIT
  );
  assert.equal(result, '{"text":"é"}');
  assert.equal(await readBodyWithin({ headers: new Headers(), body: null }, LIMIT), "");
});
