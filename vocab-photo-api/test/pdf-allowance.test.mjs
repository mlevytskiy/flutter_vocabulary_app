// words-from-pdf T7: the PDF import allowance (ADR-0006, data-model.md). The take is
// tested directly against the real schema in node:sqlite; the route's refusals and the
// daily clean-up through the running Worker.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { sqliteD1 } from "./sqlite-d1.mjs";
import { appHeaders, baseUrl, d1, get, sql } from "./helpers.mjs";
import { PDF_WINDOW_LIMIT, PDF_DAY_LIMIT, takePdfImport } from "../src/pdf/allowance.ts";
import { hashAddress } from "../src/subtitles/allowance.ts";

const at = new Date("2026-09-30T14:17:42.123Z");
const stubUrl = process.env.VOCAB_API_AI_STUB_URL;
const aiCalls = async () => (await (await fetch(`${stubUrl}__calls`)).json()).count;
const body = JSON.stringify({ text: "The harbour was quiet.", highlights: [], rules: "Pick words.", level: "b1", maximum: 5, collectionWords: [] });
const pick = (ip) =>
  fetch(`${baseUrl}/pdf/words`, { method: "POST", headers: appHeaders({ "content-type": "application/json", "cf-connecting-ip": ip }), body })
    .then(async (res) => ({ status: res.status, body: await res.json() }));

async function awayFromWindowEdge() {
  const left = 10 * 60 * 1000 - (Date.now() % (10 * 60 * 1000));
  if (left < 10_000) await new Promise((ok) => setTimeout(ok, left + 1000));
}

beforeEach(() => d1("DELETE FROM all_pdf_imports"));

test("the limits are the spec's: 10 per 10-minute window, 20 per UTC day", () => {
  assert.equal(PDF_WINDOW_LIMIT, 10);
  assert.equal(PDF_DAY_LIMIT, 20);
});

test("ten takes in a window, the eleventh refused; the address stored only as its SHA-256", async () => {
  const env = { DB: sqliteD1() };
  for (let i = 0; i < 10; i++) assert.deepEqual(await takePdfImport(env, "203.0.113.1", at), { outcome: "taken" });
  assert.deepEqual(await takePdfImport(env, "203.0.113.1", at), { outcome: "refused", reason: "window" });
  const windows = env.DB.raw.prepare("SELECT ip_hash, used FROM pdf_imports").all();
  assert.deepEqual(windows.map((w) => ({ ...w })), [{ ip_hash: await hashAddress("203.0.113.1"), used: 10 }]);
  assert.equal(env.DB.raw.prepare("SELECT used FROM all_pdf_imports").get().used, 10);
  assert.equal(env.DB.raw.prepare("SELECT count(*) AS n FROM subtitle_imports").get().n, 0);
  assert.equal(env.DB.raw.prepare("SELECT count(*) AS n FROM all_subtitle_imports").get().n, 0);
});

test("the twenty-first take of a UTC day is refused from any address; a new day starts again", async () => {
  const env = { DB: sqliteD1() };
  for (let i = 0; i < 20; i++) assert.equal((await takePdfImport(env, `203.0.113.${i % 3}`, at)).outcome, "taken");
  assert.deepEqual(await takePdfImport(env, "203.0.113.200", at), { outcome: "refused", reason: "day" });
  assert.deepEqual(await takePdfImport(env, "203.0.113.200", new Date("2026-10-01T00:00:01Z")), { outcome: "taken" });
});

test("429 too_many_imports for the 11th import in 10 min from one address, before the model; subtitle counters untouched", async () => {
  await awayFromWindowEdge();
  d1("DELETE FROM all_subtitle_imports");
  const subtitleWindows = d1("SELECT count(*) AS n FROM subtitle_imports")[0].n;
  for (let i = 0; i < 10; i++) assert.equal((await pick("198.18.0.71")).status, 200, `import ${i + 1}`);
  const before = await aiCalls();
  const refused = await pick("198.18.0.71");
  assert.equal(refused.status, 429);
  assert.equal(refused.body.code, "too_many_imports");
  assert.equal(typeof refused.body.error, "string");
  assert.equal(await aiCalls(), before);
  // Another address still gets one.
  assert.equal((await pick("198.18.0.72")).status, 200);
  assert.equal(d1("SELECT count(*) AS n FROM all_subtitle_imports")[0].n, 0);
  assert.equal(d1("SELECT count(*) AS n FROM subtitle_imports")[0].n, subtitleWindows);
});

test("429 too_many_imports for the 21st import of a UTC day, before the model", async () => {
  const day = new Date().toISOString().slice(0, 10);
  d1(`INSERT INTO all_pdf_imports (utc_day, used) VALUES (${sql(day)}, 20)`);
  const before = await aiCalls();
  const refused = await pick("198.18.0.73");
  assert.equal(refused.status, 429);
  assert.equal(refused.body.code, "too_many_imports");
  assert.equal(await aiCalls(), before);
});

test("the daily clean-up deletes every finished PDF window and keeps the current one and the day totals", async () => {
  const past = "0000000000000000000000000000000000000000000000000000000000000003";
  const current = "0000000000000000000000000000000000000000000000000000000000000004";
  d1(`INSERT OR REPLACE INTO pdf_imports (ip_hash, window_start, used) VALUES
        (${sql(past)}, '2000-01-01T00:00:00.000Z', 3),
        (${sql(current)}, '9999-12-31T23:50:00.000Z', 1)`);
  d1(`INSERT OR REPLACE INTO all_pdf_imports (utc_day, used) VALUES ('2000-01-01', 3)`);

  const run = await get(`/__scheduled?cron=${encodeURIComponent("0 3 * * *")}`);
  assert.equal(run.status, 200);

  const left = d1(`SELECT ip_hash FROM pdf_imports WHERE ip_hash IN (${sql(past)}, ${sql(current)})`);
  assert.deepEqual(left.map((r) => r.ip_hash), [current]);
  assert.equal(d1(`SELECT used FROM all_pdf_imports WHERE utc_day = '2000-01-01'`)[0].used, 3);
});
