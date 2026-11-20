---
status: Draft
updated_at: "2026-11-20"
feature_size: "M"
mode: brownfield
---

# Data model — words-from-pdf

> Sources: [spec.md](./spec.md) AC-02b, AC-07, AC-16, AC-18, AC-22; [sad.md](./sad.md) §5, §8; ADR-0006, ADR-0007, ADR-0008.

## 1. Worker — D1 (new, migration 0011)

| Table | Columns | Rule |
|---|---|---|
| `pdf_imports` | `ip_hash` TEXT(64) · `window_start` TEXT · `used` INTEGER ≥ 0 · PK (`ip_hash`, `window_start`) | ≤ 10 per 10-minute window per address; rows older than the current window deleted daily |
| `all_pdf_imports` | `utc_day` TEXT PK · `used` INTEGER ≥ 0 | ≤ 20 per UTC day across addresses |

Staged: [`migrations/01_create_pdf_imports.up.sql`](./migrations/01_create_pdf_imports.up.sql) / [`.down.sql`](./migrations/01_create_pdf_imports.down.sql) → promoted by implement to `vocab-photo-api/migrations/0011_pdf_import_allowance.sql` (+ `down/`). The daily cron in `src/index.ts` also deletes old `pdf_imports` rows. No PDF text is ever stored.

## 2. App — Isar (changed enums, approved 2026-11-20)

| Model | Change | Storage note |
|---|---|---|
| `SourceKind` (`session_source.dart`) | append `pdf` → `{photo, set, subtitles, pdf}` | stored by ordinal: append only; older records unaffected; `.g.dart` regenerated |
| `SourceType` (`word_origin.dart`) | append `pdf` | stored by name (`EnumType.name`) |
| `SessionSource` | no new field: a PDF source uses `kind = pdf`, `name` = file name without ".pdf", `fileName` = the kept first-page JPEG under `source_photos/`, `url` = null | reuse by (`kind`, `name`) within one collection (clarify C9) |
| `WordPair` | no change: rows get `sourceId` of the PDF source, `origin` with `SourceType.pdf` and the PDF name, `context` = the sentence, `contextKind` = source | |

## 3. App — shared_preferences (new keys, ADR-0008 as superseded in part)

| Key | Value | Default |
|---|---|---|
| `pdf_maximum` | int 1–100 | 20 |
| `pdf_level` | `EnglishLevel` name | the subtitle import's level |
| `pdf_rules` | string 1–800 chars, the learner's edited Rules | absent = the default Rules text (`pdfDefaultRules`, spec AC-10) |
Highlights are not stored (owner, 2026-11-20): they live in memory for one import only. The keys
they were once saved under, `pdf_hl_index` and `pdf_hl_<name>_<size>`, are removed from
shared_preferences the first time the PDF prefs load after the update
(`PdfImportPrefsNotifier`).
