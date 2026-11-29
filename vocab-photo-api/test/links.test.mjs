import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { get, publish } from "./helpers.mjs";

// clone-shared-collection AC-04, AC-05, AC-28 (ADR-0005): the Worker serves the two app-link files
// the phone checks before it opens /s/* links in the app, built from the vars in wrangler.jsonc, and
// the phone-width actions row of a page carries "Open in the mobile app" with the page's own id.

/** The `vars` block of wrangler.jsonc (comment lines dropped). */
function configuredVars() {
  const text = readFileSync(new URL("../wrangler.jsonc", import.meta.url), "utf8");
  const json = text.split("\n").filter((line) => !/^\s*\/\//.test(line)).join("\n").replace(/,(\s*[}\]])/g, "$1");
  return JSON.parse(json).vars;
}

const vars = configuredVars();

test("assetlinks.json names the app's package and every signing fingerprint", async () => {
  const res = await get("/.well-known/assetlinks.json");
  assert.equal(res.status, 200);
  assert.match(res.headers.get("content-type") ?? "", /^application\/json/);
  const fingerprints = vars.ANDROID_CERT_FINGERPRINTS.split(",").map((f) => f.trim());
  assert.ok(fingerprints.length >= 2, "debug and release");
  assert.deepEqual(await res.json(), [
    {
      relation: ["delegate_permission/common.handle_all_urls"],
      target: { namespace: "android_app", package_name: "com.unique.androidvocabularyapp", sha256_cert_fingerprints: fingerprints },
    },
  ]);
});

test("apple-app-site-association answers the app id for /s/* as JSON, without a redirect", async () => {
  const res = await get("/.well-known/apple-app-site-association");
  assert.equal(res.status, 200);
  assert.match(res.headers.get("content-type") ?? "", /^application\/json/);
  assert.match(vars.APPLE_APP_ID, /\.com\.levytskiy\.vocabularyapp$/);
  assert.deepEqual(await res.json(), {
    applinks: { details: [{ appIDs: [vars.APPLE_APP_ID], components: [{ "/": "/s/*" }] }] },
  });
});

test("the actions row has Open in the mobile app with the page's own id, hidden on a wide screen", async () => {
  const published = await publish({ entries: [{ word: "apple", translation: "яблуко" }] });
  const html = await (await get(`/s/${published.id}`)).text();
  const actions = html.match(/<p class="actions">(.*?)<\/p>/s)?.[1] ?? "";
  const link = actions.match(/<a class="btn open-app" href="([^"]+)" data-intent="([^"]+)">Open in the mobile app<\/a>/);
  assert.ok(link, actions);
  assert.equal(link[1], `vocabapp://open/s/${published.id}`);
  const intent = link[2];
  assert.ok(intent.startsWith(`intent://open/s/${published.id}#Intent;scheme=vocabapp;package=com.unique.androidvocabularyapp;`), intent);
  assert.ok(intent.includes(`S.browser_fallback_url=${encodeURIComponent(published.url)}`), intent);
  assert.ok(intent.endsWith(";end"), intent);
  // The wide layout shows none: the button is display:none until the phone-width media query.
  assert.match(html, /\.open-app \{ display: none;/);
  assert.match(html, /@media[^{]*\{[^@]*\.open-app \{ display: inline-block; \}/s);
});
