---
id: T01
title: "Promote the page-details migration as 0013"
layer: "migration"
deps: []
acs: ["AC-13", "AC-25"]
files_hint: ["docs/features/clone-shared-collection/migrations/01_add_page_details.up.sql", "docs/features/clone-shared-collection/migrations/01_add_page_details.down.sql", "vocab-photo-api/migrations/0013_page_details.sql", "vocab-photo-api/migrations/down/0013_page_details.sql", "vocab-photo-api/test/session-title-schema.test.mjs"]
owner: "Maksym"
estimate: "S"
status: "todo"
---

# T01 — Promote the page-details migration as 0013

## Why

The Worker must store what a publish now carries: [data-model.md](../data-model.md) `sessions`/`rows`, [spec §AC-25](../spec.md).

## What

Copy the staged up/down pair into the Worker's `migrations/` as `0013_page_details.sql` (down into `migrations/down/`). Description and tags go on `sessions`; context, form, sentence translation and origin go on `rows`. Add a schema assertion next to the existing title-schema test.

**Files:** `docs/features/clone-shared-collection/migrations/01_add_page_details.up.sql`, `docs/features/clone-shared-collection/migrations/01_add_page_details.down.sql`, `vocab-photo-api/migrations/0013_page_details.sql`, `vocab-photo-api/migrations/down/0013_page_details.sql`, `vocab-photo-api/test/session-title-schema.test.mjs`

## Definition of Done

- [ ] The staged migration is promoted to `vocab-photo-api/migrations/0013_page_details.sql`; it applies on the local D1 and the down file reverts it cleanly
- [ ] A Worker schema test asserts the new columns exist and are nullable
- [ ] `tool/worker_typecheck.sh` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Serialized as a migration. Production apply happens on the owner's deploy (`wrangler d1 migrations apply`), not in this task.
