---
id: T07
title: "Add the original-page fields to WordCollection and keep them on autosave"
layer: "domain"
deps: []
acs: ["AC-14", "AC-16", "AC-22"]
files_hint: ["lib/core/models/word_collection.dart", "lib/core/models/word_collection.g.dart", "lib/core/services/collection_store.dart", "test/clone_collection_fields_test.dart"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T07 — Add the original-page fields to WordCollection and keep them on autosave

## Why

A clone remembers its original page, revision, gone mark and base ([ADR-0004](../adr/0004-keep-the-page-base-as-json-on-the-word-collection.md), [data-model.md](../data-model.md) `WordCollection`).

## What

Add `originalPageId` (indexed), `originalPageRev`, `originalPageGoneAt` and `originalPageBase` (String JSON). The autosave `put` copies all four from the stored record, as it does for `boxes`. `update(collectionId, change)` can set them. Regenerate with build_runner.

**Files:** `lib/core/models/word_collection.dart`, `lib/core/models/word_collection.g.dart`, `lib/core/services/collection_store.dart`, `test/clone_collection_fields_test.dart`

## Definition of Done

- [ ] Store test: a `put` of a copy without the fields keeps the stored values
- [ ] Store test: `update` sets and clears them; a lookup by `originalPageId` uses the index
- [ ] `dart run build_runner build --delete-conflicting-outputs` and `flutter analyze` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

One Isar store per test file (docs/testing.md rule 4). No new model.
