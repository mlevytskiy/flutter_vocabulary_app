---
status: Draft
owner: "Maksym (owner, Backend Lead)"
reviewers: []
updated_at: "2026-11-29"
feature_size: "M"
---

# Data model — clone-shared-collection

Two stores change, both by adding nullable fields only:

- **Shared page store (D1, Worker):** four columns on `rows` and two on `sessions` for what a publish now carries (US-09). One staged migration: [`migrations/01_add_page_details.up.sql`](migrations/01_add_page_details.up.sql) / [`.down.sql`](migrations/01_add_page_details.down.sql), promoted by `implement` as `0013_page_details.sql`.
- **Collection store (Isar, phone):** four fields on `WordCollection` for the cloned collection's link to its original page and its page base (ADR-0004, approved in `docs/approved-changes.md`). Isar adds nullable fields without a migration script.

No new table, collection, embedded model or index in D1. One new Isar index (`originalPageId`).

## ER diagram

```mermaid
erDiagram
    sessions ||--o{ rows : holds
    sessions ||--o{ sources : holds
    sessions ||--o{ dialogues : holds
    sessions {
        text id PK
        integer rev
        integer replaced_rev
        text title
        text description "new, NULL = not sent"
        text tags_json "new, origin and topic tags"
    }
    rows {
        text session_id PK "FK sessions.id"
        text id PK "now the publisher's WordPair.rowId"
        integer position
        text word
        text translation
        text definition
        text context "new"
        text context_form "new"
        text context_translation "new"
        text origin_json "new, film rows only"
    }
    WordCollection ||--o{ WordPair : "words (embedded)"
    WordCollection ||--o{ WordBox : "boxes (embedded)"
    WordCollection {
        string collectionId PK
        string publishedId "own page, null on a new clone"
        string originalPageId "new, indexed"
        int originalPageRev "new"
        datetime originalPageGoneAt "new"
        string originalPageBase "new, JSON"
    }
    WordPair {
        string rowId "= page row id in a clone"
        string word
        string translation
        string definition
    }
    WordBox {
        string rowId
        string word "rewritten when a taken change edits the word"
    }
```

`sessions`/`rows` live in D1 on the Worker; `WordCollection` lives in Isar on the phone. They are linked only by value: `WordCollection.originalPageId` = `sessions.id` of the original page, and each clone `WordPair.rowId` = `rows.id`. There is no foreign key across stores.

## Entities

### `sessions` (D1) — aggregate root of a shared page

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `description` | TEXT | NULL | new. The collection's description, shown under the title (AC-25). NULL = not sent (old page or old app). Length checked in code, as `title` is (0007). |
| `tags_json` | TEXT | NULL | new. `{"origin": [..], "topic": [..]}` from `WordCollection.originTags` / `topicTags`, shown read-only (AC-25). NULL = not sent. JSON in a `*_json` TEXT column, as `dialogues.lines_json` does. |

Existing columns unchanged. A republish overwrites both with what the app sends, in the same batch that raises `rev` and `replaced_rev` (sad §6 F8).

### `rows` (D1) — owned by `sessions`

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | part of PK (`session_id`, `id`) — unchanged | **Behaviour change, no DDL:** the Worker now stores the publisher's `WordPair.rowId` when it matches `ID_PATTERN` and is unique within the publish; otherwise a random UUID as today (ADR-0002). Same on republish and on append. |
| `context` | TEXT | NULL | new. `WordContext.text`, the example sentence. |
| `context_form` | TEXT | NULL | new. `WordContext.form`, the word as the sentence writes it. |
| `context_translation` | TEXT | NULL | new. `WordContext.translation`, the publisher's own sentence translation. |
| `origin_json` | TEXT | NULL | new. A film word's origin `{"film", "season", "episode", "time"}` from `WordOrigin.movieName`/`season`/`episode`/`time`; NULL for non-film rows. |

The four new columns have **no `*_rev` column**: partners never edit them on the page, and they change only on a create, a republish or an append. A republish raises `replaced_rev`, so the change feed answers `reload` and clones take them through the full read (ADR-0003). They are read only by the full read (feed without a cursor) and by the page render, never by the delta feed.

### `WordCollection` (Isar, phone) — aggregate root of a collection

| Field | Type | Constraints | Notes |
|---|---|---|---|
| `originalPageId` | `String?` | `@Index()` | new. The original page's id (`sessions.id`); null for every collection that is not a clone. Never changed after `createClone`. |
| `originalPageRev` | `int?` | — | new. The last page revision the clone read; sent as `since` on each check (F6). |
| `originalPageGoneAt` | `DateTime?` | — | new. When a check got the `gone` answer; set once, checks stop for good (AC-22), details show "page is gone" (AC-16). |
| `originalPageBase` | `String?` | — | new. JSON, schema below. |

**Write rules (sad §8):** `createClone` sets all four in the insert transaction. Every later write goes through `CollectionStore.update(collectionId, change)`. The autosave `put` copies the four fields from the stored record and never changes them, as it does for `boxes`. A new clone has `publishedId` and `editToken` null (AC-15).

**`originalPageBase` JSON (version 1):**

```json
{
  "v": 1,
  "base": { "collection": { "title": "…", "description": "…", "originTags": [], "topicTags": [] },
            "order": ["rowId", "…"],
            "rows": { "<rowId>": { "word": "", "translation": "", "definition": "",
                                   "context": "", "contextForm": "", "contextTranslation": "",
                                   "origin": { "film": "", "season": 1, "episode": 2, "time": "" } } } },
  "page": { "…": "same shape as base: the page as last read" },
  "notified": ["<rowId>|<field>|<page value hash>", "collection|description|<hash>"],
  "missingPictures": [ { "kind": "photo", "id": "<sourceId>" }, { "kind": "scene", "id": "<dialogueId>" } ]
}
```

- `base`: the page as copied or as last updated or declined (ADR-0004). `page`: the page as last read (feed deltas applied, or replaced by a full read).
- `notified`: keys of change lines already told about in a snackbar (AC-23). A key is the row id (or `collection`), the field, and a hash of the page's value. A line whose key is not here raises the snackbar.
- `missingPictures`: pictures that did not arrive, fetched again on later checks (AC-27).
- A base that does not parse is treated as "no base": every page value is offered, and every line starts unchecked (sad §11).

### `WordPair`, `WordBox` (Isar, embedded) — owned by `WordCollection`

No new fields. In a clone, `WordPair.rowId` is the page row id, and the sentence and origin go into the existing `wordContext` and `origin`. `WordBox` is matched by `rowId` + `word`. When a taken change edits a word's text, F7 rewrites `WordBox.word` in the same `update`, so progress is kept (AC-19). A clone starts with `boxes`, `results` and review logs empty (AC-14).

**"Most recently opened" (AC-24, Open it):** ordered by the existing `lastLocalModifiedAt` (which the device touches on every change and restore). No new field. <!-- TBD: if "opened" must also count an open without a change, use the current-collection pointer's history instead; decide in tasks. -->

## Indexes

| Index | Columns | Query it serves |
|---|---|---|
| Isar `WordCollection.originalPageId` | `originalPageId` | F3 "Already in your collections": clones of a scanned page id, outside the bin (AC-24) |
| — (existing) `rows_changed_idx` | `session_id`, `max(…_rev…)` | F6 delta feed, unchanged |
| — (existing) PK `rows (session_id, id)` | `session_id`, `id` | F3/F6 full read of one page's live rows, F8 append |

Not added:
- **`WordCollection.publishedId`.** F3 also matches own collections by `publishedId`. This runs once per scan over the few hundred collections a phone holds, which is a filter, not an index (rule: no index without a load).
- **Nothing on the four new D1 columns.** None is ever queried by value.

## Test fixtures

Not in migrations. In the forms the repo already uses:

- **Worker (vitest):** a `publishInput({ rows: [{ rowId, word, translation, context, contextForm, contextTranslation, origin }], description, tags })` builder next to the existing publish tests, plus an "old page" fixture inserted without the new columns (QG-5, AC-03).
- **App (flutter_test):** `cloneOf(PageSnapshot)` and `pageSnapshot(rows: [...])` builders in `test/core/clone/`, and an in-memory `CollectionStore` (the existing test store) with a clone holding `originalPageBase` for the merge and `put`-keeps-fields tests.
- **Data:** example words only, page ids like `test-page-1`, no names or emails.
