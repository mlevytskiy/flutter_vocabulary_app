---
status: Accepted
updated_at: "2026-11-21"
---

# 0002 — Read CSV and guess columns in pure Dart

- **Status:** Accepted · **Date:** 2026-11-21 · **Deciders:** Maksym (owner) through an owner proxy

## Context
No new package is allowed (CLAUDE.md rule 5); cells may hold quotes, separators and line breaks (AC-08); the guess must handle English | Ukrainian tables and the Google Translate export (AC-02, AC-05).

## Considered options
1. **A small hand-written RFC 4180 reader + pure guess rules** in `core/table/`, unit-tested on sample files.
2. **The `csv` package** — tested, but a new package needs the owner's approval for a few dozen lines of code.

## Decision outcome
**Chosen:** option 1. Separator from the first 5 lines (the one giving the most consistent column count among `,` `;` tab); header guessed when the first row has no Cyrillic and differs in kind from the rows below or matches known names (word, term, english, translation, ukrainian, definition, meaning, context, example, sentence); Cyrillic share ≥ 50% → translation; language columns (values only language names/codes) are never guessed.

## Consequences
+ No package, fully testable. − Exotic CSV dialects (other quote chars) aren't supported.
