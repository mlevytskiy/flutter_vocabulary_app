---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0006 — Count PDF imports in D1 apart from subtitles

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Spec §6: ≤ 10 PDF imports per 10 minutes per address and ≤ 20 per UTC day across all addresses, counted apart from subtitles; every Get words that reaches the service counts (clarify C8). Subtitles already do exactly this in D1 (words-from-subtitles ADR-0003).

## Decision drivers

- Same rule, separate counters.
- Reuse the reviewed atomic batch.

## Considered options

1. **New tables `pdf_imports` / `all_pdf_imports` with the subtitle batch pattern** — a generic allowance helper parameterised by table names, used by both.
2. **One shared table with a kind column** — needs a migration of the subtitle tables; risk to a live feature.

## Decision outcome

**Chosen:** option 1. Migration `0011_pdf_import_allowance.sql`; `src/pdf/allowance.ts` copies the subtitle logic (cut-and-paste rule: no refactor of `subtitles/allowance.ts`). The daily cron also deletes old `pdf_imports` rows.

## Consequences

**Positive**
- Worst-case spend bounded per day; subtitles unaffected.

**Negative**
- One more migration to apply before deploy; duplicated logic.

## Links

- Spec: [[../spec.md]] AC-16, §6
- SAD: [[../sad.md]] §4, §7, §10 QG-3
