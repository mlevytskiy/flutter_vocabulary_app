---
id: T20
title: "Show the original page in the collection details"
layer: "ui"
deps: ["T07"]
acs: ["AC-16", "AC-22"]
files_hint: ["lib/features/collections/collection_details_sheet.dart", "test/collection_details_sheet_test.dart"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T20 — Show the original page in the collection details

## Why

The learner can get back to the page their copy came from ([spec §AC-16](../spec.md), [screens SCR-10](../screens.md)).

## What

For a clone, add a `ListTile` under Learning progress: "Copied from a shared page", with the link as subtitle and `open_in_new`; tapping it opens the browser through `url_launcher`. Gone: `link_off` and "The page is gone", not tappable. Any other collection gets no row.

**Screens:** SCR-10 (default clone, gone, not a clone) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/features/collections/collection_details_sheet.dart`, `test/collection_details_sheet_test.dart`

## Definition of Done

- [ ] Widget test: a clone shows the row and a tap launches the page link
- [ ] Widget test: a gone clone shows "The page is gone" and does nothing on tap; another collection shows no row
- [ ] SCR-10 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

`url_launcher` is already in `pubspec.yaml`.

Built: the link shown is the full `VocabApiConfig.baseUrl/s/<id>` (not shortened as in the wireframe). The sheet takes `originalPageId` and `originalPageGone`, passed from `words_screen.dart`; the opener is `originalPageOpenerProvider` (tests swap it). Tests are in `test/collection_details_sheet_test.dart`.
