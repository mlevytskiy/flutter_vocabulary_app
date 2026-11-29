---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0007 — Run one app-wide page watcher with a global snackbar host

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

Checks run only while the clone is the current collection and the app is in the foreground, and check right away on resume (AC-17). The change snackbar shows on whatever screen is open, and both it and a scan that arrives during a learning session wait until the learner leaves the session (AC-18, ux-flows). Today snackbars are shown per screen through `ScaffoldMessenger.of(context)`; there is no global messenger key.

## Decision drivers

- Spec §6: 10 s ± 2 s while current and in the foreground; 0 checks in the background.
- Spec AC-18, AC-22, AC-23: one notice on any screen; a gone page told once.
- `docs/architecture.md` rule 2: services from providers; no screen owns app-wide work.

## Considered options

1. **One keepAlive watcher provider plus one notice host above the router** — `originalPageWatcherProvider` watches the current collection (its `originalPageId`, `binnedAt`, gone mark) and an `AppLifecycleListener`, runs one timer and one request at a time; `AppNoticeHost`, in `MaterialApp.router`'s builder, listens to the watcher's notice and to `pendingScanProvider` and shows the snackbar through a global `scaffoldMessengerKey` and the sheets over the current screen, holding both while the router's location is inside a learning session.
2. **Each screen observes the lifecycle and shows its own snackbar** — no global key; every screen that can be open must join in.

## Decision outcome

**Chosen:** option 1. One place decides when to check and when to speak, so the interval and the "0 in the background" rule hold whatever screen is open, and the learning-session wait is one rule.

## Consequences

**Positive**
- The watcher is testable with a fake clock and a fake lifecycle.
- Scans and change notices share one host and one waiting rule.

**Negative**
- A global `scaffoldMessengerKey` is new app-wide state; screens that show their own snackbars must keep using their local messenger.

**Neutral**
- The learning-session test is the router location (under the learn routes `session`, `exercise`, `talk`, `gap-read`, `story`, `dialogue`, `flow`); a new session route must be added to that list.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §5
- Related ADR: [[0003-poll-the-change-feed-and-read-the-whole-page-after-a-republish]], [[0005-open-page-links-with-flutters-built-in-deep-linking]]
