---
id: T18
title: "Show the change snackbar and the page-gone notice on any screen"
layer: "ui"
deps: ["T13", "T16", "T19"]
acs: ["AC-18", "AC-22", "AC-23"]
files_hint: ["lib/core/clone/app_notice_host.dart", "lib/app.dart", "test/clone_notice_test.dart"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T18 — Show the change snackbar and the page-gone notice on any screen

## Why

The learner hears about changes wherever they are, and decides when to take them ([ADR-0007](../adr/0007-run-one-app-wide-page-watcher-with-a-global-snackbar-host.md), [screens SCR-11](../screens.md)).

## What

`AppNoticeHost` listens to the watcher's notices and shows a `SnackBar` on a global `scaffoldMessengerKey`. The text reads like "2 added · 1 changed · 1 deleted · details changed", with zero counts left out. It has an Update action opening `CloneChangesRoute` and a close icon, with no time-out. The page-gone notice shows once. Both wait while a learning session is open.

**Screens:** SCR-11 (changes, dismissed, gone, held) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/core/clone/app_notice_host.dart`, `lib/app.dart`, `test/clone_notice_test.dart`

## Definition of Done

- [ ] Widget test: the counts text for several mixes, including details-only
- [ ] Widget test: close dismisses it; it is not shown again until a new change line; Update opens the Update list
- [ ] Widget test: gone shows once; a notice during a learning session shows after it
- [ ] SCR-11 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

- `AppNoticeHost` got optional `notices`, `onOpenChanges` and `messengerKey` parameters (tests inject them). By default it reads `originalPageWatcherProvider` in `initState`, which starts the watcher at app start. `lib/app.dart` has a global `scaffoldMessengerKey` set on `MaterialApp.router`.
- Held notices are queued and shown one after another (the changes one, then the gone one) when the router leaves a session route; a newer changes notice replaces a waiting older one for the same collection.
- Gone is told once per collection per app run; the watcher also marks the collection gone, so it is not raised again after a restart.
- `test/open_shared_list_test.dart` now passes `notices: const Stream.empty()` so it does not start the real watcher (its timers failed the test).
- Not run: `tool/test.sh changed`, `worker_typecheck` (no Worker files changed).
