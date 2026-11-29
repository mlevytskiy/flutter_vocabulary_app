---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0001 — Build the feature across the app, the Worker API and the shared page

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

The spec asks for a QR code on every shared page (US-01), a clone in the app (US-02 to US-08) and a publish that carries four more fields that the page shows (US-09). The pieces live in three runnable things: the Flutter app, the Worker's JSON API and the HTML shared page the Worker renders. This decision fixes which of them the feature changes, and so the `target_surfaces` every later stage reads.

## Decision drivers

- Spec US-01, AC-01 to AC-03: the QR code and the new read-only fields are on the shared page.
- Spec AC-13, AC-19: the clone needs every field and a stable row identity, which only the Worker can give.
- Spec AC-04: links must open the app, which needs verification files on the page's domain.

## Considered options

1. **App + Worker API + shared page** — the app clones and merges, the Worker serves a JSON full read, keeps row ids and serves the link files, the page draws the QR code and the fields.
2. **App + shared page only, the app reads the page's HTML** — no Worker API change; the app parses the HTML table.

## Decision outcome

**Chosen:** option 1. The HTML holds no row ids that survive a republish and no fields that are not shown, and parsing markup ties the app to every visual change of the page. A JSON read is what the page script already uses.

## Consequences

**Positive**
- Each surface does one job; the clone reads data, not markup.
- Downstream stages know to plan app, Worker and page tasks and their test tiers.

**Negative**
- Three surfaces to change and test, and a Worker deploy plus a migration before the app release.

**Neutral**
- The page's own polling keeps working on the same feed.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §4
- Related ADR: [[0002-keep-the-phones-row-ids-on-the-shared-page]], [[0005-open-page-links-with-flutters-built-in-deep-linking]]
