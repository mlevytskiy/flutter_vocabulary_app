---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0007 — Keep a first-page JPEG as the PDF source picture

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

A PDF source shows as a tile with its first page (AC-22), but the PDF itself must not be kept in the app (owner proxy D12). Photo sources already keep JPEGs through `SourcePhotoStore`, read by the photo panel and Notes as `MemoryImage`.

## Decision drivers

- Reuse the photo picture path.
- ≤ 300 KB per picture (spec §6).
- Never published.

## Considered options

1. **Render page 1 to a JPEG and keep it with `SourcePhotoStore.keep`, `SourceKind.pdf`** — tiles read it like a photo; `pdf` stays out of `publishedSourceKinds` and photo uploads.
2. **A separate PDF-thumbnail store (own folder and reader)** — keeps PDF pictures apart from photos, so photo-only code can't pick them up by accident; but it duplicates `SourcePhotoStore` and every tile/preview reader needs a second path.

## Decision outcome

**Chosen:** option 1. Page 1 rendered at 600 px wide, JPEG quality 80, re-compressed until ≤ 300 KB. Name = file name without ".pdf"; a repeat import into the same collection reuses the source with that name and keeps its picture (clarify C9). Every exhaustive `SourceKind` switch gets a `pdf` case (badge "PDF", icon `Icons.picture_as_pdf`); `SourceType.pdf` gives rows their origin.

## Consequences

**Positive**
- Tiles, Notes and the panel work with little new code.

**Negative**
- `include photos` and photo-only code paths must explicitly exclude `pdf`.

## Note (owner, 2026-11-20, AC-27)

The PDF is still not copied into the app. Done now keeps a link to the picked file — `file://<absolute path>` in the PDF source's existing `url` field (no new field) — so the Notes page can open it in a plain viewer. `file_selector` hands over a copy the OS owns (iOS: the document picker's `asCopy` copy in the app's tmp area; Android: `{cacheDir}/{uuid}/{name}`), so the link holds only until the OS clears it; then the Notes page says the PDF is no longer on the phone.

## Links

- Spec: [[../spec.md]] AC-07, AC-22, §6.1
- SAD: [[../sad.md]] §4, §5, §10 QG-8
