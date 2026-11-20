---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0004 — Send cleaned page text, not the PDF file

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Claude can read a PDF file directly, but files up to 50 MB would be costly, slow and private, and the highlights already need the text on the phone. Hyphen breaks and ligatures must be cleaned (AC-05), and the 50-page / 150 000-character bound must be checked before Get words turns on (AC-12).

## Decision drivers

- Bounded, cheap request; the Worker checks plain strings.
- Same cleaning for highlights and text.
- Privacy: less leaves the phone.

## Considered options

1. **Cleaned text from the app** — chosen pages' text (≤ 150 000 characters) plus highlights, each with its sentence (≤ 300 characters, ≤ 100 highlights).
2. **The PDF file to the Worker as a document block** — the model reads layout too, but scanned pages are out of scope anyway and the cost bound is lost.

## Decision outcome

**Chosen:** option 1. The app sends `text`, `highlights[{text, sentence}]`, `rules`, `level`, `maximum`, `collectionWords`. The Worker re-checks every bound and refuses an oversized body before the allowance.

## Consequences

**Positive**
- Small requests; the subtitle route's bounds pattern applies.

**Negative**
- Two-column layouts may read in the PDF's own order; accepted.

## Links

- Spec: [[../spec.md]] AC-05, AC-12, AC-12b, AC-26, §6.1
- SAD: [[../sad.md]] §4, §8
