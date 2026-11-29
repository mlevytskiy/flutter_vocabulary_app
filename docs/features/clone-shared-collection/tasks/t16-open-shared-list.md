---
id: T16
title: "Open a pending scan: \"Opening shared list…\" and \"Already in your collections\""
layer: "ui"
deps: ["T07", "T09", "T14"]
acs: ["AC-04", "AC-06", "AC-12", "AC-24", "AC-28"]
files_hint: ["lib/core/clone/app_notice_host.dart", "lib/features/clone/open_shared_list_sheet.dart", "lib/features/clone/already_have_it_sheet.dart", "lib/app.dart", "lib/core/services/collection_store.dart", "test/open_shared_list_test.dart"]
owner: "Maksym"
estimate: "M"
status: "todo"
---

# T16 — Open a pending scan: "Opening shared list…" and "Already in your collections"

## Why

Both ways in end in one reading step and its branches ([sad §6 F3](../sad.md), [ADR-0007](../adr/0007-run-one-app-wide-page-watcher-with-a-global-snackbar-host.md), [screens SCR-06, SCR-07](../screens.md)).

## What

`AppNoticeHost` sits above the router and listens to `pendingScanProvider`. It holds the scan while a learning session is open, then shows the `showLinkOpeningDialog` look "Opening shared list…" and reads the page. Gone → "This word list is gone". Any failure → "Can't reach the shared page — check the internet" with Try again. When read, it looks up clones by `originalPageId` and own collections by `publishedId`, both outside the bin. A match → the SCR-07 sheet ("Already in your collections" / "This is your own collection"): Open it makes the most recently changed match (`lastLocalModifiedAt`) current, Add another copy hands on to SCR-08. No match → SCR-08.

**Screens:** SCR-06 (loading, gone, offline, held, success), SCR-07 (clone, own) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/core/clone/app_notice_host.dart`, `lib/features/clone/open_shared_list_sheet.dart`, `lib/features/clone/already_have_it_sheet.dart`, `lib/app.dart`, `lib/core/services/collection_store.dart`, `test/open_shared_list_test.dart`

## Definition of Done

- [ ] Widget test: gone and offline show their dialogs and add nothing; Try again reads again
- [ ] Widget test: a clone match and an own match show the right title; Open it makes the most recently changed copy current; a binned own collection does not count
- [ ] Widget test: a scan during a learning session shows nothing until the session is left
- [ ] SCR-06 and SCR-07 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

"Most recently opened" uses `lastLocalModifiedAt`, the data-model's default (data-model TBD closed here).
