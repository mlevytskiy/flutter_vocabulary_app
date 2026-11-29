---
id: T02
title: "Keep the phone's row ids and store the new fields on publish, republish and append"
layer: "ports"
deps: ["T01"]
acs: ["AC-13", "AC-25"]
files_hint: ["vocab-photo-api/src/session/store.ts", "vocab-photo-api/src/session/handlers.ts", "vocab-photo-api/src/session/types.ts", "vocab-photo-api/test/publish-details.test.mjs"]
owner: "Maksym"
estimate: "M"
status: "todo"
---

# T02 — Keep the phone's row ids and store the new fields on publish, republish and append

## Why

A word must keep one id from the publisher's phone to every clone ([ADR-0002](../adr/0002-keep-the-phones-row-ids-on-the-shared-page.md)); the page must carry description, tags, sentences and origins ([spec §AC-25](../spec.md), [openapi.yaml](../contracts/openapi.yaml) `POST /sessions`, `/sessions/{id}/dialogues`).

## What

In `store.ts`, `insertContent` uses the entry's `rowId` when it is valid and unique, else a random UUID. This holds on publish, republish (rows still replaced, `replaced_rev` raised) and append. Store `description`, tags and the per-row `EntryDetails`. A value over its limit is dropped to NULL. Raise the publish body limit from 256 KB to 1 MB as the contract says.

**Files:** `vocab-photo-api/src/session/store.ts`, `vocab-photo-api/src/session/handlers.ts`, `vocab-photo-api/src/session/types.ts`, `vocab-photo-api/test/publish-details.test.mjs`

## Definition of Done

- [ ] Worker test: a publish with row ids stores them as the row ids; a missing, malformed or repeated id gets a random one
- [ ] Worker test: a republish with the edit token keeps the phone's row ids and raises `replaced_rev`; an append keeps its entries' row ids
- [ ] Worker test: description, tags, context, form, sentence translation and origin are stored; over-limit values are NULL; a 900 KB body is accepted
- [ ] Existing `publish*.test.mjs` stay green; `tool/worker_typecheck.sh` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Run with `tool/test.sh feature vocab-photo-api/test/publish-details.test.mjs vocab-photo-api/test/publish.test.mjs`.
