---
id: T10
title: "Make the clone in one transaction and fetch its pictures"
layer: "app"
deps: ["T07", "T09"]
acs: ["AC-09", "AC-10", "AC-13", "AC-14", "AC-27"]
files_hint: ["lib/core/clone/clone_maker.dart", "lib/core/services/collection_store.dart", "test/clone_maker_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T10 — Make the clone in one transaction and fetch its pictures

## Why

Add copies everything the page shows, with no learning progress, filed where the learner chose ([sad §6 F4](../sad.md), [sad §5](../sad.md) `createClone`).

## What

`CollectionStore.createClone` inserts the clone and its filing in one transaction (root, a picked folder, or a new folder in the root) and makes it current. `clone_maker.dart` turns a `PageSnapshot` into the `WordCollection`: rows in page order with page row ids, wordless rows skipped, translation, definition, sentence (form, translation), origin, description, tags, sets, dialogues, no boxes/results/logs, `publishedId` and `editToken` null, base = page, revision. It then fetches photos and scene pictures, links those that arrive and lists the rest in `missingPictures`.

**Files:** `lib/core/clone/clone_maker.dart`, `lib/core/services/collection_store.dart`, `test/clone_maker_test.dart`

## Definition of Done

- [ ] Store test: from a snapshot fixture the clone holds every copied field in page order and no progress
- [ ] Store test: filing in the root, a picked folder and a new root folder each happen in the one transaction; the clone is current
- [ ] Test: an arrived picture is stored and linked; a failed one is listed as missing and shows `PhotoNotAvailable`
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Shares `collection_store.dart` with T07, T16 and T19, so they are serialized.
