---
id: T09
title: "Read the shared page and its feed into a page snapshot"
layer: "infra"
deps: ["T08"]
acs: ["AC-12", "AC-13", "AC-21", "AC-22"]
files_hint: ["lib/core/clone/shared_page_client.dart", "lib/core/clone/page_snapshot.dart", "lib/core/providers.dart", "test/shared_page_client_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T09 — Read the shared page and its feed into a page snapshot

## Why

The app reads the whole page, polls its feed and fetches pictures; only `gone` means gone ([openapi.yaml](../contracts/openapi.yaml) `GET /s/{id}/changes`, [sad §8](../sad.md) "Error handling").

## What

`SharedPageClient` (http, provided through `providers.dart`) offers a full read returning a `PageSnapshot`, a feed read since a revision (delta, `reload`, or gone), and photo and scene-picture bytes. Results are sealed: `Read`, `Gone` (404 with `code: "gone"` only), and `Failed` (refused for 429/5xx, offline otherwise). `PageSnapshot` parses the full-read JSON and the base JSON (`v: 1`). A broken base parses as "no base".

**Files:** `lib/core/clone/shared_page_client.dart`, `lib/core/clone/page_snapshot.dart`, `lib/core/providers.dart`, `test/shared_page_client_test.dart`

## Definition of Done

- [ ] MockClient test: a full-read fixture parses into a snapshot with every field, a null title included
- [ ] MockClient test: 404 `gone` → Gone; another 404, 429, 500 and a socket error → Failed with the right kind
- [ ] MockClient test: delta and `reload` answers parse; picture bytes are returned or Failed
- [ ] Unit test: the base JSON round-trips; a broken one is "no base"
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

No real network (docs/testing.md rule 1). `providers.dart` is shared with T13, so they are serialized.
