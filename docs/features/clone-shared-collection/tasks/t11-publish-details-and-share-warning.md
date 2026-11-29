---
id: T11
title: "Publish row ids and the new fields, and warn that they become public"
layer: "app"
deps: []
acs: ["AC-15", "AC-25", "AC-26"]
files_hint: ["lib/core/services/collection_publish_service.dart", "lib/features/words_table/words_table_screen.dart", "lib/features/words_table/safe_file_name.dart", "test/collection_publish_service_test.dart", "test/words_table_test.dart"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T11 — Publish row ids and the new fields, and warn that they become public

## Why

The page can only show what a publish sends, and the learner is told it becomes public ([spec §AC-25, §AC-26](../spec.md), [openapi.yaml](../contracts/openapi.yaml) `EntryDetails`, [screens SCR-13](../screens.md)).

## What

The publish and append payloads carry each word's `rowId`, the sentence (text, form, translation) and origin, plus the collection's description and tags, as the contract says. A clone has no `publishedId` or edit token, so it publishes as a new page. `publicNameWarning` says the name, the description and the example sentences are visible to anyone with the link.

**Screens:** SCR-13 (default, clone) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/core/services/collection_publish_service.dart`, `lib/features/words_table/words_table_screen.dart`, `lib/features/words_table/safe_file_name.dart`, `test/collection_publish_service_test.dart`, `test/words_table_test.dart`

## Definition of Done

- [ ] MockClient test: the publish body matches the contract's `EntryDetails`, description and tags; append entries carry their row ids
- [ ] Test: publishing a clone sends no publish id or edit token and stores the new page's id, leaving `originalPageId` unchanged (AC-15)
- [ ] Widget test: the share sheet's public line shows the new text (SCR-13 default)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Parallel with the Worker tasks: the contract is the interface.
