---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0008 — Keep highlights per file name and size in shared_preferences

> **Superseded in part (owner, 2026-11-20): highlights are no longer stored.** They live in memory
> for the current import only (kept between the settings dialog and the highlight view, gone when the
> import is closed, finished or fails); `PdfHighlightStore` was removed and the old `pdf_hl_*` keys are
> deleted once when the PDF prefs first load. The PDF prefs part (maximum, level, rules in
> shared_preferences) still stands. See spec AC-18.

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Highlights must survive closing the dialog, cancelling and failures, and clear after a successful Done (AC-18, AC-24). The PDF prefs (maximum, level, rules) are remembered separately from subtitles (AC-02b). No new domain model is allowed.

## Decision drivers

- No new Isar model (rule 5).
- Small data: entries of ≤ 6 words with page and char offsets.

## Considered options

1. **`shared_preferences`, one JSON value per file key `pdf_hl_<name>_<size>`, at most 20 files (oldest dropped)** — plus `pdf_level`, `pdf_maximum`, `pdf_rules`.
2. **An Isar collection** — a new model; not approved.
3. **In memory only** — lost on app restart; fails D7.

## Decision outcome

**Chosen:** option 1 via `PdfHighlightStore` and `PdfImportPrefsNotifier` (keepAlive, like `SubtitleImportPrefsNotifier`). Saved on every change, cleared on Done that adds words.

## Consequences

**Positive**
- No schema change; survives restarts.

**Negative**
- Same name and size for two different files shares highlights; accepted (spec AC-18).

## Links

- Spec: [[../spec.md]] AC-02b, AC-10, AC-18, AC-24
- SAD: [[../sad.md]] §4, §5
