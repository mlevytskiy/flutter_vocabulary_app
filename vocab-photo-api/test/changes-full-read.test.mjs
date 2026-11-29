import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { test } from "node:test";
import { baseUrl, d1, pagePost, publish, sql, uploadSource } from "./helpers.mjs";

// clone-shared-collection T03: `GET /s/{id}/changes` without `since` is the full read of the page
// (ADR-0003; contracts/openapi.yaml readPageChanges, FullPage) -- what the app reads to make a
// clone and after a republish (AC-09, AC-12, AC-13, AC-17). With `since` it stays the delta.

async function feed(id, query = "") {
  const res = await fetch(`${baseUrl}/s/${id}/changes${query}`);
  const text = await res.text();
  return { status: res.status, bytes: Buffer.byteLength(text), body: JSON.parse(text) };
}

const origin = { film: "Test Film", season: 1, episode: 2, time: "00:12:34" };

test("a full read returns the whole live page in page order with the new fields", async () => {
  const [a, b, c, d] = [randomUUID(), randomUUID(), randomUUID(), randomUUID()];
  const [photo, pending, set, dialogueId] = [randomUUID(), randomUUID(), randomUUID(), randomUUID()];
  const session = await publish({
    title: "Speaking club 12",
    description: "Phrasal verbs from the film night",
    tags: { origin: ["film"], topic: ["phrasal verbs"] },
    detail: "both",
    sources: [
      { id: photo, order: 0 },
      { id: pending, order: 1 },
      { id: set, order: 2, kind: "set", name: "Job interview", url: "https://quizlet.com/123/job-interview/" },
    ],
    entries: [
      {
        rowId: a,
        word: "get over",
        translation: "подолати",
        definition: "to recover",
        sourceId: photo,
        context: "It took her a year to get over it.",
        contextForm: "get over",
        contextTranslation: "Їй знадобився рік, щоб це подолати.",
        origin,
      },
      { rowId: b, word: "rope", translation: "мотузка" },
      { rowId: c, word: "pear", translation: "груша" },
      { rowId: d, word: "plum", translation: "слива" },
    ],
    dialogues: [{ id: dialogueId, lines: ["A: Grab the rope!"], entries: [1] }],
  });
  const { id } = session;
  assert.equal((await uploadSource(id, photo, Buffer.from("photo bytes"), "image/jpeg")).status, 200);
  // A partner empties a word (the page still shows that row) and deletes another (the page drops it).
  assert.equal((await pagePost(`/s/${id}/cells`, { rowId: c, field: "word", value: "", baseRev: 0 })).status, 200);
  assert.equal(
    (await pagePost(`/s/${id}/rows/delete`, { rowId: d, revs: { word: 0, translation: 0, definition: 0 } })).status,
    200
  );

  const full = await feed(id);
  assert.equal(full.status, 200);
  const { rev } = d1(`SELECT rev FROM sessions WHERE id = ${sql(id)}`)[0];
  assert.deepEqual(full.body, {
    full: true,
    rev,
    title: "Speaking club 12",
    description: "Phrasal verbs from the film night",
    tags: { origin: ["film"], topic: ["phrasal verbs"] },
    detail: "both",
    rows: [
      {
        rowId: a,
        position: 0,
        sourceId: photo,
        word: "get over",
        translation: "подолати",
        definition: "to recover",
        context: "It took her a year to get over it.",
        contextForm: "get over",
        contextTranslation: "Їй знадобився рік, щоб це подолати.",
        origin,
      },
      {
        rowId: b,
        position: 1,
        sourceId: null,
        word: "rope",
        translation: "мотузка",
        definition: "",
        context: null,
        contextForm: null,
        contextTranslation: null,
        origin: null,
      },
      {
        rowId: c,
        position: 2,
        sourceId: null,
        word: "",
        translation: "груша",
        definition: "",
        context: null,
        contextForm: null,
        contextTranslation: null,
        origin: null,
      },
    ],
    sources: [
      { id: photo, ord: 0, kind: "photo", arrived: true, mediaType: "image/jpeg" },
      { id: pending, ord: 1, kind: "photo", arrived: false },
      { id: set, ord: 2, kind: "set", arrived: true, name: "Job interview", url: "https://quizlet.com/123/job-interview/" },
    ],
    dialogues: [
      {
        id: dialogueId,
        position: 0,
        lines: ["A: Grab the rope!"],
        picture: null,
        words: [{ rowId: b, word: "rope", translation: "мотузка", definition: "", places: [[[12, 16]]] }],
      },
    ],
  });
});

test("a page published without a title, description or tags reads them as null", async () => {
  const { id } = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  const { body } = await feed(id);
  assert.equal(body.full, true);
  assert.equal(body.title, null);
  assert.equal(body.description, null);
  assert.equal(body.tags, null);
  assert.equal(body.detail, "translation");
  assert.deepEqual(body.sources, []);
  assert.deepEqual(body.dialogues, []);
  assert.equal(body.rows.length, 1);
});

test("an expired or unknown page answers 404 gone; a bad since keeps its 400", async () => {
  const unknown = await feed(randomUUID());
  assert.equal(unknown.status, 404);
  assert.equal(unknown.body.code, "gone");

  const expired = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  d1(`UPDATE sessions SET expires_at = '2000-01-01T00:00:00.000Z' WHERE id = ${sql(expired.id)}`);
  const gone = await feed(expired.id);
  assert.equal(gone.status, 404);
  assert.equal(gone.body.code, "gone");

  const { id } = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  for (const since of ["", "-1", "1.5", "abc"]) {
    const bad = await feed(id, `?since=${since}`);
    assert.equal(bad.status, 400, `since=${since}`);
    assert.equal(bad.body.code, "bad_request");
  }
});

test("the no-change delta answer is unchanged and at most 2 KB (QG-2)", async () => {
  const { id } = await publish({
    title: "Speaking club 12",
    description: "d".repeat(500),
    entries: Array.from({ length: 50 }, (_, i) => ({ word: `word ${i}`, translation: "t", context: "c".repeat(500) })),
  });
  const { rev } = (await feed(id)).body;
  const delta = await feed(id, `?since=${rev}`);
  assert.equal(delta.status, 200);
  assert.deepEqual(delta.body, { rev, cells: [], rows: [], deleted: [], sources: [] });
  assert.ok(delta.bytes <= 2048, `${delta.bytes} bytes`);
});
