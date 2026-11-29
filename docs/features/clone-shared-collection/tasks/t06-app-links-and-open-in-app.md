---
id: T06
title: "Serve the app-link files and add \"Open in the mobile app\" to the page"
layer: "ports"
deps: ["T04"]
acs: ["AC-04", "AC-05", "AC-28", "AC-29"]
files_hint: ["vocab-photo-api/src/links.ts", "vocab-photo-api/src/index.ts", "vocab-photo-api/wrangler.jsonc", "vocab-photo-api/src/session/page.ts", "vocab-photo-api/src/session/client/page.js", "vocab-photo-api/test/links.test.mjs"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T06 — Serve the app-link files and add "Open in the mobile app" to the page

## Why

The camera's link must open the app in every build, and the page offers a fallback ([ADR-0005](../adr/0005-open-page-links-with-flutters-built-in-deep-linking.md), [openapi.yaml](../contracts/openapi.yaml) `/.well-known/*`, [screens SCR-01](../screens.md)).

## What

Add `links.ts` with `/.well-known/assetlinks.json` (the package name plus every signing fingerprint from `wrangler.jsonc` vars) and `apple-app-site-association` (`<team>.<bundle>` for `/s/*`), routed in `index.ts`. At phone width the page gets an "Open in the mobile app" `.btn`: `vocabapp://open/s/<id>`, or on Android `intent://` with the page as the browser fallback. If the page is still visible about 1.5 s after the tap, the page script shows the `.toasts` hint "Open in the mobile app needs the app installed".

**Screens:** SCR-01 (default phone: Open in the mobile app, no-app hint) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `vocab-photo-api/src/links.ts`, `vocab-photo-api/src/index.ts`, `vocab-photo-api/wrangler.jsonc`, `vocab-photo-api/src/session/page.ts`, `vocab-photo-api/src/session/client/page.js`, `vocab-photo-api/test/links.test.mjs`

## Definition of Done

- [ ] Worker test: both files are served as JSON with the configured package, fingerprints and app id, and `/s/*` paths
- [ ] Worker test: the phone-width actions row has the button with the page's own id; the wide layout has none
- [ ] Page-client test (fake timers): a tap that leaves the page visible for 1.5 s shows the hint and changes nothing else (AC-29)
- [ ] SCR-01 no-app hint state built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Owner supplies the debug and release fingerprints and the Apple team id (sad §11). Real camera-to-app opening is a device check, not a test.

Built: `vocab-photo-api/wrangler.jsonc` `vars` holds PLACEHOLDERS the owner must replace before the links verify: `ANDROID_CERT_FINGERPRINTS` (debug and release SHA-256, comma-separated) and `APPLE_APP_ID` (`<team id>.com.levytskiy.vocabularyapp`). The Android package is the constant `ANDROID_PACKAGE` in `src/links.ts`. Feature tests: `vocab-photo-api/test/links.test.mjs`, `vocab-photo-api/test/page-client-qr.test.mjs` (hint tests added).
