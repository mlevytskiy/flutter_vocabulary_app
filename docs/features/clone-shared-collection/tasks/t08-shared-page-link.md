---
id: T08
title: "Accept only this app's shared page links and take the page id"
layer: "domain"
deps: []
acs: ["AC-04", "AC-08", "AC-24"]
files_hint: ["lib/core/clone/shared_page_link.dart", "test/shared_page_link_test.dart"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T08 — Accept only this app's shared page links and take the page id

## Why

A scan or a link is accepted only when it is a shared page of this app, and a page is the same page however its link is written ([sad §8](../sad.md) "Link acceptance").

## What

A pure function maps a string or URI to a page id or null. It accepts the Worker host (from `vocab_api_config.dart`) with path `/s/<id>`, any case of the host, a trailing slash or a query string, and `vocabapp://open/s/<id>`. The id must match `[A-Za-z0-9-]{1,64}`.

**Files:** `lib/core/clone/shared_page_link.dart`, `test/shared_page_link_test.dart`

## Definition of Done

- [ ] Unit test: every accepted form returns the same id
- [ ] Unit test: another host, another path, an `http` look-alike host, an over-long or malformed id and plain text return null
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Parallel start with T07 and T09.
