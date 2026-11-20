---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0007 — Share the PDF import settings for link imports

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Clarify K9: Rules, level and maximum are one setting shared by PDF and link imports.

## Considered options

1. **Reuse `PdfImportPrefsNotifier`** — the web page dialog reads and records the same values.
2. **A second notifier** — against K9.

## Decision outcome

**Chosen:** option 1; the web page settings dialog is the PDF settings dialog with the Pages field replaced by a paragraph range and the title "Words from web page" (cut-and-paste parameterisation, not a rewrite).

## Consequences

+ One place for the learner's choices.
− The PDF settings dialog gains a mode parameter.
