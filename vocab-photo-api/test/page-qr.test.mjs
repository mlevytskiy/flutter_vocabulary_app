import assert from "node:assert/strict";
import { test } from "node:test";
import { qrMatrix, qrSvg } from "../src/session/qr.ts";
import { d1, get, publish, sql } from "./helpers.mjs";

// clone-shared-collection AC-01, AC-02, AC-03 (ADR-0006): every shared page carries one QR code
// with its own link, drawn on the server as inline SVG -- small in the header corner (wide
// screen), behind a QR button in the actions row (phone width), and large in a <dialog>. An old
// page, stored before the page-details columns existed, gets the same code without a republish.

const LINK = "https://vocab-photo-api.example.workers.dev/s/3f2a9c1e-7b4d-4e8a-9c2f-1a2b3c4d5e6f";

// The reference: LINK at error correction M, drawn by an independent encoder (python-qrcode 7,
// byte mode, no quiet zone) -- version 5, 37x37, mask 2.
const REFERENCE = [
  "1111111001001100110101111100101111111",
  "1000001001011010010011100001001000001",
  "1011101010110011000101111001101011101",
  "1011101011110110010000101111001011101",
  "1011101010010111000111110000101011101",
  "1000001010000110000010001011001000001",
  "1111111010101010101010101010101111111",
  "0000000011110000001111010001000000000",
  "1011111001000011110000111101101111100",
  "1010110001111101001110010100000101010",
  "0111101010110011111011000111011100111",
  "0110100110101011001101001010000011001",
  "1001101111111011010010111111111111111",
  "0111010101000110101111011110100100010",
  "0011011001101101000000100011101111011",
  "0001010011010101101111001011110110010",
  "1000001001110111011110010100001110110",
  "0010010110000011110101011010110000110",
  "0000101010011100011001000011110100111",
  "1110100101010000100101100000110001001",
  "1011101101000000010000111111011010100",
  "1000010001111000101100010000000001000",
  "0100111000111111000011101011001111001",
  "1011100010101110100011101000011110000",
  "0110011111101010010000001111111010111",
  "1100110101101011001110111100000101000",
  "1010011001110111000001100111101010111",
  "1011100001001100100101101011110000000",
  "1000001110010101010000100100111111101",
  "0000000010111110000111110001100011010",
  "1111111001001001100001000010101010111",
  "1000001011101000000011101010100011011",
  "1011101010110101011110101101111110111",
  "1011101010100000100101010110011010011",
  "1011101010110111011011001011000001111",
  "1000001000010110101001001011111011001",
  "1111111010101111110000111111011010111",
];

test("the encoder draws a fixed link exactly as the reference matrix", () => {
  assert.deepEqual(qrMatrix(LINK), REFERENCE);
});

test("the SVG draws the matrix: one dark square per dark module, inside a four-module quiet zone", () => {
  const svg = qrSvg(LINK, "QR code of this page");
  assert.match(svg, /^<svg class="qr-code" [^>]*viewBox="0 0 45 45"/);
  const squares = [...svg.matchAll(/M(\d+) (\d+)h1v1h-1z/g)].map((m) => `${m[1]},${m[2]}`);
  const dark = REFERENCE.flatMap((row, y) => [...row].flatMap((c, x) => (c === "1" ? [`${x + 4},${y + 4}`] : [])));
  assert.deepEqual(squares.sort(), dark.sort());
});

async function page(id) {
  const res = await get(`/s/${id}`);
  assert.equal(res.status, 200);
  return res.text();
}

test("an old page (no page details stored) shows the header code, the actions-row QR button and the large view", async () => {
  const published = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  // As a page published before migration 0013: every new column NULL.
  d1(`UPDATE sessions SET description = NULL, tags_json = NULL WHERE id = ${sql(published.id)};
      UPDATE rows SET context = NULL, context_form = NULL, context_translation = NULL, origin_json = NULL WHERE session_id = ${sql(published.id)}`);
  const html = await page(published.id);
  const svg = qrSvg(published.url, "QR code of this page");

  const header = html.match(/<header class="title[^"]*">(.*?)<\/header>/s)?.[1] ?? "";
  assert.ok(header.includes(`<button type="button" class="qr-corner" aria-label="Show the QR code large">${svg}</button>`), header);

  const actions = html.match(/<p class="actions">(.*?)<\/p>/s)?.[1] ?? "";
  assert.match(actions, /<a class="btn" href="[^"]+\/words\.txt" download>Download for AnkiDroid<\/a><a class="btn learn"[^>]*>Learn<\/a><button type="button" class="btn qr-button" aria-label="Show the QR code">QR<\/button>/);

  const dialog = html.match(/<dialog class="qr-dialog"[^>]*>(.*?)<\/dialog>/s)?.[1] ?? "";
  assert.ok(dialog.includes(`<div class="dialog-bar"><button type="button" data-qr="close" aria-label="Close the QR code">×</button></div>`), dialog);
  assert.ok(dialog.includes(svg), "the large view is the same code");
  assert.match(dialog, /<p class="qr-hint">Scan with the phone camera<\/p>/);
});

test("the code holds the page's own /s/<id> link", async () => {
  const published = await publish({ entries: [{ word: "pear", translation: "груша" }], title: "Fruit" });
  assert.match(published.url, new RegExp(`/s/${published.id}$`));
  const html = await page(published.id);
  const codes = [...html.matchAll(/<svg class="qr-code".*?<\/svg>/gs)].map((m) => m[0]);
  assert.equal(codes.length, 2, "the header corner and the large view");
  for (const code of codes) assert.equal(code, qrSvg(published.url, "QR code of this page"));
  assert.notEqual(codes[0], qrSvg(published.url.replace(published.id, "someone-else"), "QR code of this page"));
});
