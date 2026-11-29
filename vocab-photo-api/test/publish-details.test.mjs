import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { test } from "node:test";
import { appHeaders, baseUrl, d1, publish, publishRaw, sql } from "./helpers.mjs";

// clone-shared-collection T02: a publish keeps the phone's row ids (ADR-0002, AC-13) and stores
// the description, tags, sentences and film origins (AC-25; contracts/openapi.yaml createSession,
// appendDialogues). A row value over its limit is dropped to NULL; a description or tags that
// break their rule refuse the publish, as `title` does.

const rowsOf = (id) =>
  d1(
    `SELECT id, word, context, context_form, context_translation, origin_json
     FROM rows WHERE session_id = ${sql(id)} ORDER BY position`
  );
const sessionOf = (id) =>
  d1(`SELECT rev, replaced_rev, description, tags_json FROM sessions WHERE id = ${sql(id)}`)[0];

const origin = { film: "Test Film", season: 1, episode: 2, time: "00:12:34" };

function append(session, body) {
  return fetch(`${baseUrl}/sessions/${session.id}/dialogues`, {
    method: "POST",
    headers: appHeaders({ "content-type": "application/json", "x-edit-token": session.editToken }),
    body: JSON.stringify(body),
  });
}

test("a publish keeps valid row ids; a missing, malformed or repeated one gets a random id", async () => {
  const [a, b] = [randomUUID(), randomUUID()];
  const { id } = await publish({
    entries: [
      { rowId: a, word: "apple", translation: "яблуко" },
      { word: "pear", translation: "груша" },
      { rowId: "not valid!", word: "plum", translation: "слива" },
      { rowId: a, word: "cherry", translation: "вишня" },
      { rowId: b, word: "fig", translation: "інжир" },
    ],
  });
  const ids = rowsOf(id).map((row) => row.id);
  assert.equal(ids[0], a);
  assert.equal(ids[4], b);
  for (const position of [1, 2, 3]) {
    assert.match(ids[position], /^[0-9a-f-]{36}$/, `row ${position}`);
    assert.ok(![a, b, "not valid!"].includes(ids[position]), `row ${position}`);
  }
  assert.equal(new Set(ids).size, 5);
});

test("a republish keeps the phone's row ids and raises replaced_rev; an append keeps its row ids", async () => {
  const [a, b, c] = [randomUUID(), randomUUID(), randomUUID()];
  const first = await publish({ entries: [{ rowId: a, word: "apple", translation: "яблуко" }] });
  const again = await publish({
    publishedId: first.id,
    editToken: first.editToken,
    entries: [
      { rowId: a, word: "apple", translation: "яблучко" },
      { rowId: b, word: "pear", translation: "груша" },
    ],
  });
  assert.equal(again.id, first.id);
  assert.deepEqual(rowsOf(first.id).map((row) => row.id), [a, b]);
  const after = sessionOf(first.id);
  assert.ok(after.replaced_rev > 0);
  assert.equal(after.replaced_rev, after.rev);

  const appended = await append(first, {
    importId: randomUUID(),
    // `a` is already a row of this page: it gets a random id instead of colliding.
    entries: [
      { rowId: c, word: "come up", translation: "виникнути", origin },
      { rowId: a, word: "get over", translation: "подолати" },
    ],
    dialogues: [],
  });
  assert.equal(appended.status, 200);
  const rows = rowsOf(first.id);
  assert.deepEqual(rows.slice(0, 3).map((row) => row.id), [a, b, c]);
  assert.equal(JSON.parse(rows[2].origin_json).film, "Test Film");
  assert.equal(rows.length, 4);
  assert.ok(![a, b, c].includes(rows[3].id));
});

test("description, tags, sentence, form, sentence translation and origin are stored", async () => {
  const tags = { origin: ["film"], topic: ["phrasal verbs"] };
  const { id } = await publish({
    title: "Speaking club 12",
    description: "Phrasal verbs from the film night",
    tags,
    entries: [
      {
        word: "get over",
        translation: "подолати",
        context: "It took her a year to get over it.",
        contextForm: "get over",
        contextTranslation: "Їй знадобився рік, щоб це подолати.",
        origin,
      },
      { word: "apple", translation: "яблуко" },
    ],
  });
  const session = sessionOf(id);
  assert.equal(session.description, "Phrasal verbs from the film night");
  assert.deepEqual(JSON.parse(session.tags_json), tags);
  const [film, plain] = rowsOf(id);
  assert.equal(film.context, "It took her a year to get over it.");
  assert.equal(film.context_form, "get over");
  assert.equal(film.context_translation, "Їй знадобився рік, щоб це подолати.");
  assert.deepEqual(JSON.parse(film.origin_json), origin);
  assert.deepEqual(
    [plain.context, plain.context_form, plain.context_translation, plain.origin_json],
    [null, null, null, null]
  );
});

test("a publish without the new fields stores NULL everywhere (an older app)", async () => {
  const { id } = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  const session = sessionOf(id);
  assert.deepEqual([session.description, session.tags_json], [null, null]);
  const [row] = rowsOf(id);
  assert.deepEqual([row.context, row.context_form, row.context_translation, row.origin_json], [null, null, null, null]);
});

test("a row value over its limit or malformed is stored as NULL, and the publish succeeds", async () => {
  const long = "x".repeat(501);
  const { id } = await publish({
    entries: [
      { word: "a", translation: "a", context: long, contextForm: long, contextTranslation: long, origin: { film: long } },
      { word: "b", translation: "b", context: "x".repeat(500), origin: { film: "F", season: 1000 } },
      { word: "c", translation: "c", origin: { film: "F", time: "12 minutes" } },
      { word: "d", translation: "d", origin: { film: "F", extra: 1 } },
      { word: "e", translation: "e", context: 42, origin: "Test Film" },
    ],
  });
  const rows = rowsOf(id);
  assert.deepEqual([rows[0].context, rows[0].context_form, rows[0].context_translation, rows[0].origin_json], [null, null, null, null]);
  assert.equal(rows[1].context.length, 500);
  for (const row of rows.slice(1)) assert.equal(row.origin_json, null, row.word);
  assert.equal(rows[4].context, null);
});

test("a description over 500 characters or broken tags refuse the publish", async () => {
  const entries = [{ word: "apple", translation: "яблуко" }];
  const fits = await publish({ description: "d".repeat(500), entries });
  assert.equal(sessionOf(fits.id).description.length, 500);

  const description = await publishRaw({ description: "d".repeat(501), entries });
  assert.equal(description.status, 400);
  assert.equal((await description.json()).code, "description_invalid");

  for (const tags of [
    { origin: Array.from({ length: 11 }, (_, i) => `t${i}`), topic: [] },
    { origin: ["x".repeat(31)], topic: [] },
    { origin: [""], topic: [] },
    { origin: ["film"] },
    "film",
  ]) {
    const res = await publishRaw({ tags, entries });
    assert.equal(res.status, 400, JSON.stringify(tags));
    assert.equal((await res.json()).code, "tags_invalid");
  }
});

test("a republish replaces the description and tags with what it sends", async () => {
  const entries = [{ word: "apple", translation: "яблуко" }];
  const first = await publish({ description: "Old", tags: { origin: ["film"], topic: [] }, entries });
  await publish({ publishedId: first.id, editToken: first.editToken, entries });
  assert.deepEqual([sessionOf(first.id).description, sessionOf(first.id).tags_json], [null, null]);
});

test("a 900 KB publish body is accepted", async () => {
  const body = {
    entries: [{ word: "apple", translation: "яблуко" }],
    // Unknown properties are ignored; this one only makes the body big.
    padding: "p".repeat(900 * 1024),
  };
  assert.ok(JSON.stringify(body).length > 900 * 1024);
  const res = await publishRaw(body);
  assert.equal(res.status, 200);
});
