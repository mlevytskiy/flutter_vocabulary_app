import assert from "node:assert/strict";
import { test } from "node:test";
import { d1, get, publish, sql } from "./helpers.mjs";

// clone-shared-collection AC-25 (SCR-01 "with new fields" / "old page"): the shared page shows the
// description under the title, the tags, and under each word its example sentence and, for a film
// word, its origin -- read-only, escaped like every other text. A page without them shows none.

async function page(id) {
  const res = await get(`/s/${id}`);
  assert.equal(res.status, 200);
  return res.text();
}

test("a page with the new fields shows description, tags, sentence and film origin in place", async () => {
  const published = await publish({
    title: "Film night",
    description: "Words from the film night",
    tags: { origin: ["film"], topic: ["B2"] },
    entries: [
      {
        word: "give up",
        translation: "здатися",
        context: "Never give up on it.",
        origin: { film: "Friends", season: 2, episode: 5, time: "00:12:40" },
      },
      { word: "look up", translation: "шукати" },
    ],
  });
  const html = await page(published.id);
  const h1 = html.indexOf("</h1>");
  const description = html.indexOf(`<p class="description">Words from the film night</p>`);
  const tags = html.indexOf(`<ul class="tags">`);
  const table = html.indexOf("<table>");
  assert.ok(h1 > 0 && description > h1 && tags > description && table > tags, "title, description, tags, table in order");
  assert.match(html, /<ul class="tags"><li>film<\/li><li>B2<\/li><\/ul>/);
  const rows = html.match(/<tr data-row="[^"]+"[^>]*>.*?<\/tr>/gs) ?? [];
  assert.equal(rows.length, 2);
  assert.match(rows[0], /<div class="sentence">Never give up on it\.<\/div>/);
  assert.match(rows[0], /<div class="origin">Friends · S2 E5 · 00:12:40<\/div>/);
  assert.doesNotMatch(rows[1], /class="sentence"|class="origin"/);
});

test("HTML in the description, tags, sentence and origin is escaped", async () => {
  const published = await publish({
    description: "<script>alert(1)</script>",
    tags: { origin: [], topic: ["<b>x</b>"] },
    entries: [
      { word: "a", translation: "b", context: "<img src=x onerror=1>", origin: { film: "<i>F</i>", season: null, episode: null, time: "" } },
    ],
  });
  const html = await page(published.id);
  assert.doesNotMatch(html, /<script>alert\(1\)|<b>x<\/b>|<img src=x|<i>F<\/i>/);
  assert.match(html, /&lt;script&gt;alert\(1\)&lt;\/script&gt;/);
  assert.match(html, /<li>&lt;b&gt;x&lt;\/b&gt;<\/li>/);
  assert.match(html, /<div class="sentence">&lt;img src=x onerror=1&gt;<\/div>/);
  assert.match(html, /<div class="origin">&lt;i&gt;F&lt;\/i&gt;<\/div>/, "film only, no empty season, episode or time");
});

test("a page without the new fields shows none of them and no empty blocks", async () => {
  const published = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  d1(`UPDATE sessions SET description = NULL, tags_json = NULL WHERE id = ${sql(published.id)};
      UPDATE rows SET context = NULL, context_form = NULL, context_translation = NULL, origin_json = NULL WHERE session_id = ${sql(published.id)}`);
  const html = await page(published.id);
  assert.doesNotMatch(html, /class="description"|class="tags"|class="sentence"|class="origin"/);

  const empty = await publish({
    description: "",
    tags: { origin: [], topic: [] },
    entries: [{ word: "pear", translation: "груша", context: "" }],
  });
  assert.doesNotMatch(await page(empty.id), /class="description"|class="tags"|class="sentence"|class="origin"/);
});
