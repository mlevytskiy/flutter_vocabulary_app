---
id: T04
title: "Draw the QR code on the shared page and open the large QR view"
layer: "ui"
deps: []
acs: ["AC-01", "AC-02", "AC-03"]
files_hint: ["vocab-photo-api/src/session/qr.ts", "vocab-photo-api/src/session/page.ts", "vocab-photo-api/src/session/style.ts", "vocab-photo-api/src/session/client/page.js", "vocab-photo-api/src/session/client/page.d.ts", "vocab-photo-api/test/page-qr.test.mjs"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T04 — Draw the QR code on the shared page and open the large QR view

## Why

Every shared page, old ones too, shows one QR code with its own link ([ADR-0006](../adr/0006-draw-the-qr-code-in-the-worker-with-a-vendored-encoder.md), [screens SCR-01, SCR-02](../screens.md)).

## What

Vendor an MIT-licensed QR encoder into `qr.ts`, keeping its notice, and render it as inline SVG. `page.ts`: a small code in the `header.title` corner on wide screens, and a QR `.btn` in `p.actions` at phone width. `client/page.js`: the large view as a `<dialog>` like the photo dialog, closed by its button, Escape or a tap outside.

**Screens:** SCR-01 (default phone, default wide, old page), SCR-02 (default) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `vocab-photo-api/src/session/qr.ts`, `vocab-photo-api/src/session/page.ts`, `vocab-photo-api/src/session/style.ts`, `vocab-photo-api/src/session/client/page.js`, `vocab-photo-api/src/session/client/page.d.ts`, `vocab-photo-api/test/page-qr.test.mjs`

## Definition of Done

- [ ] Worker test: a page stored without the new data (old page) renders the QR SVG and the actions-row QR button (AC-03, QG-5)
- [ ] Worker test: the encoder's output for a fixed link matches a reference matrix, and the SVG is the page's own `/s/<id>` link
- [ ] Page-client test: the QR button and the header code open the dialog; close, Escape and a tap outside close it
- [ ] SCR-01 default (phone, wide) and old-page states and SCR-02 open state built as in [screens.md](../screens.md); `tool/worker_typecheck.sh` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Reuses `.actions .btn`, `header.title` and the photo dialog's `<dialog>`/`.dialog-bar`. NEW component: `qr-code` (screens §New components). Shares `page.ts` with T05 and T06, so those run after it.

Built 2026-11-29. Feature tests: `vocab-photo-api/test/page-qr.test.mjs` (Worker + encoder) and
`vocab-photo-api/test/page-client-qr.test.mjs` (page script, node:vm, no Worker). The reference
matrix comes from python-qrcode (an independent encoder); with a fixed mask the vendored encoder
matched it on versions 5–40 at every error correction level. `renderSessionPage` now takes the
page's own link (`publicUrl` in handlers.ts). Every page now has a `<dialog>` (the QR view), so
`page.test.mjs` checks for no *photo* dialog and the `page-dialogues.test.mjs` snapshot leaves the
QR parts out. `page.d.ts` needed no change.
