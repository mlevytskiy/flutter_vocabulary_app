---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0003 — Poll the change feed and read the whole page after a republish

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

The clone checks its original page every 10 seconds. The owner's direction: the publisher rarely changes a page after publishing, so the clone keeps the page state it copied as the default, remembers the last revision it applied and asks the server for changes after it. The Worker already has that feed, `GET /s/:id/changes?since=<rev>`, for the page's own polling. After a republish it answers only `reload`, and it does not carry the new fields.

## Decision drivers

- Spec §6: data per check with no change ≤ 2 KB; check interval 10 s ± 2 s.
- Spec AC-21, AC-22: only "gone" ends checking; other failures are retried silently.
- Partner edits on the page touch only word, translation and definition; the new fields change only on a republish.

## Considered options

1. **Feed after the revision; a whole-page read when the feed says `reload`** — the feed without a cursor becomes the full read (all live rows with every field, the collection's title, description and tags, sets, arrived photos, dialogues, revision). It also serves the Add sheet and the first copy.
2. **Feed after the revision plus a diffing republish** — the Worker compares a republish with the stored rows by id and raises revisions only for what changed, so the feed never says `reload`; the new fields get revision columns.
3. **A whole-page snapshot with a conditional read (ETag = revision, 304 when unchanged)** — one endpoint, the app diffs the full page each time it changed.

## Decision outcome

**Chosen:** option 1 (owner, 2026-11-29). The common case is the empty feed answer of about 60 bytes. A republish is rare, so reading the whole page then and diffing it by row id is cheap and keeps the Worker's republish as it is. Option 2 rewrites the Worker's main write path for a rare event; option 3 sends the whole page after every partner edit.

## Consequences

**Positive**
- Reuses the feed the page already polls; one new mode (no cursor) instead of a new endpoint.
- The new fields need no per-cell revisions: they reach the clone through the full read.

**Negative**
- The clone has two paths into its page state: apply feed deltas, or replace it with a full read. Both feed the same three-way diff.
- After a republish the whole page comes down (about 30 KB for 100 words).

**Neutral**
- The feed stays public and not rate-limited; the app still backs off on 429 or 5xx.
- The republish keeps today's delete-and-insert, now with the phone's row ids; a diffing republish (option 2) can be added later without changing the clone.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §4
- Related ADR: [[0002-keep-the-phones-row-ids-on-the-shared-page]], [[0007-run-one-app-wide-page-watcher-with-a-global-snackbar-host]]
