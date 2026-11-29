---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0002 — Keep the phone's row ids on the shared page

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

Today a publish sends words without ids and the Worker gives each row a new random id (`insertContent` in `src/session/store.ts`); a republish deletes every row and inserts them again with new random ids. Clarify settled that a clone's word is matched to its page row by the row's identity, not by text or position. With today's ids every republish would look like "all deleted, all added" and the learner's progress would be lost.

## Decision drivers

- Spec AC-19: a taken change keeps the word's learning progress; a word moved on the page is not a change.
- Spec AC-20 and KPI "Lost learner edits" = 0.
- `WordPair.rowId` already is a UUID that stays with a row for good (mnemonic-story ADR-0003).

## Considered options

1. **Send `WordPair.rowId` with each entry, on publish, republish and append (`appendToSession`, the film import's push to a live page); the Worker stores it as the row id** — a random id only when it is missing, does not match `ID_PATTERN` or repeats within the publish.
2. **Keep random ids and match by word text** — no Worker change.

## Decision outcome

**Chosen:** option 1. One identity from the publisher's phone through the page to every clone; editing a word's text stays a change of that word, and duplicates cannot be confused.

## Consequences

**Positive**
- Republish keeps ids, which also lets the Worker diff a republish (ADR-0003).
- Dialogues keep their word links by id across republishes.

**Negative**
- A page published before this feature keeps Worker-made ids until the publisher republishes with the new app; that first republish changes every id once (§11 risk and open question).

**Neutral**
- Ids are unique within one page only; two pages may hold the same row id, which is harmless.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §4
- Related ADR: [[0003-poll-the-change-feed-and-read-the-whole-page-after-a-republish]], [[0004-keep-the-page-base-as-json-on-the-word-collection]]
