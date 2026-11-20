---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0005 — Check the model reply on the Worker before answering

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

The Rules field is free text — the whole word-picking prompt, up to 800 characters (owner, 2026-11-20) — and the PDF may hide instructions; with the app secret in the app, the route could become a general AI (spec §6.1, the sharpest vector). The spec requires: highlights always kept and translated, AI words found in the text (or a form of them), not already in the collection, at most the maximum, and all or nothing (AC-08, AC-14, AC-17, AC-21, AC-26).

## Decision drivers

- Never return anything but a word list.
- Never trust the model for the invariants.

## Considered options

1. **Strict parse + Worker check** — the prompt fences the text in `<pdf_text>` and the rules in `<learner_rules>`, stating both are data and the Rules only steer word choice; a fixed frame the learner never sees adds the level, the maximum, the answer format and "return every highlight"; the Worker parses a JSON array of {word, seen, translation, definition, context}, where `seen` is the exact form the model saw in the text; anything else is `words_not_picked`. Then: a highlight missing or untranslated → `words_not_picked`; AI words dropped when neither their `seen` form is in the text (case-insensitive) nor, as a fallback, the word itself after removing -s/-es/-ed/-ing/-d endings on either side (owner proxy E5: irregular forms like "took" pass through `seen`), untranslated, a repeat, or in `collectionWords` (trimmed, lower-case); trim to the maximum.
2. **Model-enforced structured output (a tool / JSON schema) without a Worker check** — guarantees the shape, but not the invariants: a schema can't say "found in this text", "not in the collection" or "every highlight present".
3. **Structured output and the Worker check** — the shape by schema, invariants by the Worker; one more moving part than option 1 for the same guarantees, since the strict parse already rejects any other shape.

## Decision outcome

**Chosen:** option 1 in `src/pdf/check.ts`, pure and unit-tested. The text check uses the chosen pages' `text` only, never the highlight sentences (AC-12b). Highlights found in `collectionWords` are returned with `inCollection: true` and not counted toward the maximum (AC-21). When the pages hold no English running text the model answers `{"no_english": true}` and the Worker returns `no_english_text` (AC-13). Highlights come first in PDF order, then AI words in the model's order. Output tokens are capped for the call ((all highlights + room left) × ~90 + 400 tokens, below the model's cap; review-6).

## Consequences

**Positive**
- The route can only ever return a checked word list.

**Negative**
- The check trusts the model to report `seen`, but `word` is tied to it (review-2): at most 6 words and 100 characters, as many words as `seen`, each equal or the same once an ending is stripped; only a one-word `seen` may stand for another one-word base form (took → take). Translations over 150 and definitions over 300 characters drop an AI word (a highlight's definition is cut, its long translation is `words_not_picked`). An AI word's `context` is set by the Worker from the sentence around `seen` in the text (≤ 300 characters), never the model's, so a wrong `seen` only drops a word or lets in one short word, never free text.

## Links

- Spec: [[../spec.md]] AC-08, AC-14, AC-17, AC-21, AC-26, §6.1
- SAD: [[../sad.md]] §4, §8, §10 QG-1, QG-4
