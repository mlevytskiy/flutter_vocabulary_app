# Data-model audit — clone-shared-collection (2026-11-29)

**Migrations are staged, not yet in the live `migrations/` tree; `implement` promotes them.**

| Staged file | Promote to |
|---|---|
| `docs/features/clone-shared-collection/migrations/01_add_page_details.up.sql` | `vocab-photo-api/migrations/0013_page_details.sql` |
| `docs/features/clone-shared-collection/migrations/01_add_page_details.down.sql` | `vocab-photo-api/migrations/down/0013_page_details.sql` |

**Promote-time hint:** the repo uses sequential 4-digit files (`0001`–`0012`, `0012_ai_word_allowance.sql` last), with reverts in `migrations/down/` ending in `DELETE FROM d1_migrations`. The next number is about `0013`, but `implement` assigns the real one at promotion, since another feature may promote first. Rename the `d1_migrations` line to match.

**Conventions followed (detected from 0001, 0007):** SQLite/D1 types; nullable `ALTER TABLE … ADD COLUMN … TEXT`, NULL meaning "not sent"; JSON in `*_json` TEXT; text limits checked in code, not `CHECK`; header comment with the promote and revert paths. No deviation.

**Breaking changes:** none. Add-only, all nullable, so no expand/backfill/contract is needed. Row ids from the app are a code change on an unchanged PK.

**Self-check (4):**
1. Naming follows the repo's convention (`snake_case`, `*_json`): pass.
2. Down reversibility: 6 `ADD COLUMN` lines, 6 `DROP COLUMN` lines, and the migration forgotten: pass.
3. FK indexes: no new FK: n/a, pass.
4. Convention adherence: pass, no house style imposed.

**Drift (limited):** no `architecture-map.md`. Compared the columns `readSession` / `readFeed` select (`src/session/store.ts`, `changes.ts`) with migrations 0001–0012: no `field-without-column` or `column-without-field` found for `sessions`/`rows`. The new columns are expected code changes (the `PublishInput` entry type, `INSERT_ROW`, the full read and the page render), not drift. No `_drift/` fixes.

**TBD:**
- "Most recently opened" uses `lastLocalModifiedAt` (data-model.md, `WordPair, WordBox` section); decide in `tasks` if an open without a change must count.

**Carried open question (sad §11):** match by word text once when an old page's first republish shares no row id. If adopted, it needs no schema change.
