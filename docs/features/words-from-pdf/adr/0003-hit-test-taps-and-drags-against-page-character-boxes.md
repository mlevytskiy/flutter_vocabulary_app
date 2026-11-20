---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0003 — Hit-test taps and drags against page character boxes

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

The learner highlights a word with one tap and a phrase of up to 6 words with a long-press drag, a tap on a highlight removes the whole entry, and highlights must not be written into the PDF (spec AC-03, AC-04, AC-25). pdfrx's built-in text selection gives handles and a context menu, which neither taps a word nor toggles entries.

## Decision drivers

- One tap = one word, as the owner asked.
- Entries, not selections: the same text is one entry with several places.
- Drawn only in the app.

## Considered options

1. **Own gestures** — `onGeneralTap` and a long-press-drag recogniser map the point to document coordinates, find the character box on that page from `loadStructuredText`, expand to the word (or the dragged span), and draw entries with `pageOverlaysBuilder`.
2. **pdfrx text selection + a Highlight button** — standard handles, but two steps per word and no tap-to-remove.

## Decision outcome

**Chosen:** option 1; pdfrx text selection off. Word boundaries and the 6-word trim live in the pure `pdf_text_rules.dart`, tested without pdfrx. A spike task proves the coordinate mapping on a sample PDF first; if it fails, phrases fall back to option 2 and the owner is told (§11).

## Consequences

**Positive**
- Exactly the spec's gestures; pure rules are unit-testable.

**Negative**
- Relies on pdfrx coordinate details that are not yet verified.

## Links

- Spec: [[../spec.md]] AC-03, AC-04, AC-05, AC-25
- SAD: [[../sad.md]] §4, §11
