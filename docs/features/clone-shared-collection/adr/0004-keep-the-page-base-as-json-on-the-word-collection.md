---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0004 — Keep the page base as JSON on the word collection

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

To list changes and never overwrite the learner's edits without asking, the clone compares three versions of every field: the page as it was when copied or last updated (the base), the page as last read, and the learner's own value. CLAUDE.md rule 5 forbids new domain models without approval; `docs/approved-changes.md` approves the fields on `WordCollection` that design names.

## Decision drivers

- Spec AC-19, AC-20, AC-23: checked by default except conflicts; declined changes are not offered again unless the page changes them again; dismissed changes keep waiting.
- `CollectionStore.update` changes one record in one transaction.
- No new model without approval.

## Considered options

1. **Fields on `WordCollection` with the base as a JSON string** — `originalPageId`, `originalPageRev` (last revision read), `originalPageGoneAt`, `originalPageBase` (JSON: base and last-read page, each with the collection fields and every row by id; the keys of the change lines the snackbar already told about, a row id or collection field with the page's value, so a revision raised by a photo or an unchanged republish does not bring it back (AC-23); and the pictures still missing). The main screen's autosave `put` copies these fields from the stored record and never changes them.
2. **A new embedded Isar model per base row** — typed and visible in the inspector, but a new domain model and a database format change.

## Decision outcome

**Chosen:** option 1 (owner, 2026-11-29). The base lives in the same record as the words, so a taken or declined change, the new revision and the base move together in one `update`. Declining a change moves the base to the page's value and leaves the learner's value alone, so it is not offered again until the page changes it again.

## Consequences

**Positive**
- No new model; one record, one transaction.
- The merge is plain Dart over two parsed snapshots and the words, easy to unit-test.

**Negative**
- The base is not typed in Isar; parsing needs its own tests, and a broken base must degrade to "no base" (every page value offered, all lines unchecked).
- About 30 KB more per clone of 100 words.

**Neutral**
- Moving to a typed model later is a one-time conversion on store open, like the WordContext move.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §5
- Related ADR: [[0002-keep-the-phones-row-ids-on-the-shared-page]], [[0003-poll-the-change-feed-and-read-the-whole-page-after-a-republish]]
