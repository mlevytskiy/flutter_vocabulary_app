---
id: T13
title: "Watch the current clone's original page about every 10 seconds"
layer: "app"
deps: ["T07", "T09", "T10", "T12"]
acs: ["AC-17", "AC-21", "AC-22", "AC-23", "AC-27"]
files_hint: ["lib/core/clone/original_page_watcher.dart", "lib/core/providers.dart", "test/original_page_watcher_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T13 — Watch the current clone's original page about every 10 seconds

## Why

Changes reach the learner while the clone is current and the app is open, and at almost no cost ([ADR-0007](../adr/0007-run-one-app-wide-page-watcher-with-a-global-snackbar-host.md), [sad §6 F6](../sad.md), [sad §10 QG-2](../sad.md)).

## What

A keepAlive provider watches the current collection and the app lifecycle. It checks at once on resume or when a clone becomes current, then every 10 s, one check at a time. There are no checks in the background, for a binned or gone clone, or while another collection is current. A delta updates the page-as-last-read and the revision through `update`. `reload` triggers a full read. `gone` sets `originalPageGoneAt` once and emits a one-time notice. A failure is silent, with a 30/60/120 s backoff after a refusal. Missing pictures are fetched again. A notice is emitted only for line keys not yet notified, and those keys are recorded.

**Files:** `lib/core/clone/original_page_watcher.dart`, `lib/core/providers.dart`, `test/original_page_watcher_test.dart`

## Definition of Done

- [ ] Fake-clock test: checks counted while resumed (every 10 s), at once on resume and on becoming current, none paused, none with another collection current, binned or gone
- [ ] Test: a 429 then 500 waits 30 s then 60 s, then back to 10 s after a success, with no notice
- [ ] Test: delta and reload update the stored page and revision; gone marks once and stops; a missing picture arrives on a later check
- [ ] Test: a second check with the same changes emits no notice; a new change does
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

No real waiting (docs/testing.md rule 2).
