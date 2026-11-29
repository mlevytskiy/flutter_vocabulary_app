---
id: T12
title: "Diff the base, the page and the learner's words into change lines"
layer: "domain"
deps: ["T09"]
acs: ["AC-18", "AC-19", "AC-20", "AC-23"]
files_hint: ["lib/core/clone/clone_merge.dart", "test/clone_merge_test.dart"]
owner: "Maksym"
estimate: "M"
status: "todo"
---

# T12 — Diff the base, the page and the learner's words into change lines

## Why

The learner's edits and progress are never overwritten without asking ([ADR-0004](../adr/0004-keep-the-page-base-as-json-on-the-word-collection.md), [sad §10 QG-1](../sad.md), [sad §6 F7](../sad.md)).

## What

Pure Dart. `diff(base, page, words, boxes)` returns change lines (added, changed field old→new, deleted, collection name/description/tags), each with a checked flag and a conflict reason. A moved word is not a change. Words deleted on both sides, and words the learner added, are left out. Also: snackbar counts, line keys (`rowId|field|hash`) and which keys are new against `notified`, and `apply(chosen)` returning the new words (added after their page neighbour, else at the end), the rewritten boxes and the new base.

**Files:** `lib/core/clone/clone_merge.dart`, `test/clone_merge_test.dart`

## Definition of Done

- [ ] Unit table test over every QG-1 case: edited/changed, edited/deleted, studied/deleted, deleted/changed, deleted/deleted, learner-added, moved
- [ ] Unit test: `apply` keeps each word's box and rewrites `WordBox.word` when the text changes; unchecked lines move the base only
- [ ] Unit test: a broken base offers every page value unchecked; the counts and new keys match the lines
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Accepted by the owner, 2026-11-29: no text match for old pages' one-time id change (sad §11).
