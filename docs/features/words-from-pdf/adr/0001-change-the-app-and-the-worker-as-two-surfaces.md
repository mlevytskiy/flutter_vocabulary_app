---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0001 — Change the app and the Worker as two surfaces

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

The PDF must be shown and highlighted on the phone, and the AI word picking needs the Anthropic key, which only the Worker holds. The subtitle import made the same split (words-from-subtitles ADR-0001).

## Decision drivers

- The key never ships in the app.
- The highlight gestures need the PDF on the phone.
- One reviewed pattern (subtitles) to copy.

## Considered options

1. **App + Worker** — the app reads and highlights; a new Worker route picks words.
2. **App only, calling the AI with the app secret** — no key in the app is allowed, so it would go through the existing photo route as an image; it loses the text and the highlights.
3. **Worker reads the PDF** — upload the file and extract text on the Worker; the phone still needs the PDF to highlight, so the file travels both ways.

## Decision outcome

**Chosen:** option 1. `target_surfaces: [mobile-app, backend-service]`. The shared page is unchanged.

## Consequences

**Positive**
- Same shape as the subtitle import; tests and deploy order are known.

**Negative**
- Two deploys; the Worker must go first.

## Links

- Spec: [[../spec.md]] §1, §6.1
- SAD: [[../sad.md]] §4, §7
