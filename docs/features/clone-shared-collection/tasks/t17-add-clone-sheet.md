---
id: T17
title: "Build the \"Add to my collections\" sheet with its folder choice"
layer: "ui"
deps: ["T10", "T16"]
acs: ["AC-09", "AC-10", "AC-11", "AC-13"]
files_hint: ["lib/features/clone/add_clone_sheet.dart", "lib/core/clone/app_notice_host.dart", "test/add_clone_sheet_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T17 — Build the "Add to my collections" sheet with its folder choice

## Why

The learner files the clone where they want ([spec §AC-09 to §AC-11](../spec.md), [screens SCR-08](../screens.md)).

## What

A modal sheet in the collection details sheet's layout. It shows the page's name (or "Vocabulary"), "N words", a Folder `ListTile` (default "Collections (top level)") opening a `RadioListTile` folder list, and New folder through `showNameDialog(NameDialogMode.newFolder)`. A blank name shows the dialog's error, and Cancel keeps the earlier choice. Add (disabled while adding) calls `createClone`, closes the sheet and shows the Words screen with the clone current.

**Screens:** SCR-08 (default, folder picked, new folder, blank name, adding, success) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/features/clone/add_clone_sheet.dart`, `lib/core/clone/app_notice_host.dart`, `test/add_clone_sheet_test.dart`

## Definition of Done

- [ ] Widget test: the sheet shows the name or "Vocabulary", the word count and the root choice
- [ ] Widget test: a picked folder and a new named folder file the clone there; a blank new name makes no folder and keeps the earlier choice
- [ ] Widget test: Add shows the clone's words on the Words screen; Add is disabled while adding
- [ ] SCR-08 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Shares `app_notice_host.dart` with T16 and T18. The host's default `onAddCopy` now opens the sheet; `CollectionStore.openFolders()` was added for the folder list.
