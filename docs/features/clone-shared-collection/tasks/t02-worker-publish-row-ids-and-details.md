---
id: T02
title: "Keep the phone's row ids and store the new fields on publish, republish and append"
layer: "ports"
deps: ["T01"]
acs: ["AC-13", "AC-25"]
files_hint: ["vocab-photo-api/src/session/store.ts", "vocab-photo-api/src/session/handlers.ts", "vocab-photo-api/src/session/types.ts", "vocab-photo-api/test/publish-details.test.mjs"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T02 — Keep the phone's row ids and store the new fields on publish, republish and append

## Why

A word must keep one id from the publisher's phone to every clone ([ADR-0002](../adr/0002-keep-the-phones-row-ids-on-the-shared-page.md)); the page must carry description, tags, sentences and origins ([spec §AC-25](../spec.md), [openapi.yaml](../contracts/openapi.yaml) `POST /sessions`, `/sessions/{id}/dialogues`).

## What

In `store.ts`, `insertContent` uses the entry's `rowId` when it is valid and unique, else a random UUID. This holds on publish, republish (rows still replaced, `replaced_rev` raised) and append. Store `description`, tags and the per-row `EntryDetails`. A value over its limit is dropped to NULL. Raise the publish body limit from 256 KB to 1 MB as the contract says.

**Files:** `vocab-photo-api/src/session/store.ts`, `vocab-photo-api/src/session/handlers.ts`, `vocab-photo-api/src/session/types.ts`, `vocab-photo-api/test/publish-details.test.mjs`

## Definition of Done

- [x] Worker test: a publish with row ids stores them as the row ids; a missing, malformed or repeated id gets a random one
- [x] Worker test: a republish with the edit token keeps the phone's row ids and raises `replaced_rev`; an append keeps its entries' row ids
- [x] Worker test: description, tags, context, form, sentence translation and origin are stored; over-limit values are NULL; a 900 KB body is accepted
- [x] Existing `publish*.test.mjs` stay green; `tool/worker_typecheck.sh` clean
- [x] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Run with `tool/test.sh feature vocab-photo-api/test/publish-details.test.mjs vocab-photo-api/test/publish.test.mjs`.

Done 2026-11-29. Over-limit or malformed row details (context, form, sentence translation,
origin) are stored NULL; `description` (> 500) and `tags` (> 10 per kind, tag not 1-30, extra
keys) refuse with 400 `description_invalid` / `tags_invalid`, as the contract says ("checked like
`title`"). The body limit is a new `MAX_PUBLISH_BODY_BYTES` (1 MB) for publish and append;
`MAX_SESSION_JSON_BYTES` stays 256 KB as the cell-text cap (AC-38). An append's `rowId` that the
page already holds (live or tombstone) gets a random id. `limits.test.mjs` "over 256 KB" became
"over 1 MB". The new fields are written only; reading them (feed, page) is T03/T05.
