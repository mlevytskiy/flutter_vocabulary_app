---
id: T05
title: "Show the description, tags, sentences and film origins on the shared page"
layer: "ui"
deps: ["T01", "T04"]
acs: ["AC-25"]
files_hint: ["vocab-photo-api/src/session/page.ts", "vocab-photo-api/src/session/style.ts", "vocab-photo-api/test/page-details.test.mjs"]
owner: "Maksym"
estimate: "S"
status: "done"
---

# T05 — Show the description, tags, sentences and film origins on the shared page

## Why

A published collection shows its description, tags, example sentences and word origins, read-only ([spec §AC-25](../spec.md), [screens SCR-01](../screens.md) "with new fields").

## What

In `page.ts`: the description under the `h1`, then the tags, then under each word row its example sentence and, for a film word, its origin (film · S · E · time). All text is escaped as words are today.

**Screens:** SCR-01 (with new fields, old page) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `vocab-photo-api/src/session/page.ts`, `vocab-photo-api/src/session/style.ts`, `vocab-photo-api/test/page-details.test.mjs`

## Definition of Done

- [x] Worker test: a page with the new fields shows each of them in place; HTML in them is escaped
- [x] Worker test: a page without them shows none and no empty blocks
- [x] SCR-01 "with new fields" and "old page" states built as in [screens.md](../screens.md)
- [x] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Not editable on the page; partner edits still cover word, translation and definition only.
