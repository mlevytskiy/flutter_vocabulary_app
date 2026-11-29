---
id: T03
title: "Answer the change feed without a cursor with the whole page"
layer: "ports"
deps: ["T01"]
acs: ["AC-09", "AC-12", "AC-13", "AC-17"]
files_hint: ["vocab-photo-api/src/session/changes.ts", "vocab-photo-api/test/changes-full-read.test.mjs"]
owner: "Maksym"
estimate: "M"
status: "todo"
---

# T03 — Answer the change feed without a cursor with the whole page

## Why

The app reads a scanned page and a republished page in one request ([ADR-0003](../adr/0003-poll-the-change-feed-and-read-the-whole-page-after-a-republish.md), [openapi.yaml](../contracts/openapi.yaml) `GET /s/{id}/changes`, [sad §6 F3/F6](../sad.md)).

## What

`GET /s/{id}/changes` with no `since` returns the full-read shape: title (or null), description, tags, live rows in page order with ids and the new fields, sets, photo slots whose bytes arrived, live dialogues, and the revision. The delta answer with `since` stays unchanged. Expired or missing pages return 404 with `code: "gone"`.

**Files:** `vocab-photo-api/src/session/changes.ts`, `vocab-photo-api/test/changes-full-read.test.mjs`

## Definition of Done

- [ ] Worker test: a full read returns every field of the contract's full-read schema in page order, wordless rows included as the page shows them
- [ ] Worker test: an expired page answers 404 `gone`; a bad `since` keeps its existing 400
- [ ] Worker test: the no-change delta answer is ≤ 2 KB (QG-2)
- [ ] Existing `changes*.test.mjs` stay green; `tool/worker_typecheck.sh` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Runs in parallel with T02 (different files). The full read never needs a rate limit (sad §8).
