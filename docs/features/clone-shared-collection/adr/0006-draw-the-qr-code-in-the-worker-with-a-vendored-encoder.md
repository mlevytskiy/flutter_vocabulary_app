---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0006 — Draw the QR code in the Worker with a vendored encoder

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

Every shared page, old ones included, shows a QR code holding its own link: small in the header corner on wide screens, a QR button in the actions row at phone width, and a large view (AC-01 to AC-03). The page is HTML rendered by the Worker; neither the Worker nor the page script has a QR library, and new packages need approval.

## Decision drivers

- Spec AC-03 and §6 "Old pages": 100% of unexpired pages show the QR code with no republish.
- Spec §6 QR readability at 1 m (large view) and 30 cm (header corner).
- No new package without approval.

## Considered options

1. **A vendored MIT encoder in the Worker** — copy a small, stable QR encoder (for example Project Nayuki's TypeScript QR Code generator, MIT) into `vocab-photo-api/src/session/qr.ts` with its licence notice; render inline SVG into the page HTML.
2. **A pinned npm package in the Worker** — for example `qrcode-generator`, rendering SVG on the server.
3. **Draw it in the browser** — the page script draws the code with a library bundled into the page script.

## Decision outcome

**Chosen:** option 1 (owner, 2026-11-29). The code is in the HTML on every render, so old pages get it, it works without JavaScript and no package is added. The large view scales the same SVG.

## Consequences

**Positive**
- No dependency; a sharp vector code at any size.
- One SVG serves the header corner, the button's view and the large view.

**Negative**
- We own a few hundred lines of copied code (stable, rarely changed).

**Neutral**
- The copy is recorded in `docs/approved-changes.md` as vendored code, not a package.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §5
- Related ADR: [[0001-build-the-feature-across-the-app-the-worker-api-and-the-shared-page]]
