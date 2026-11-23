---
status: Draft
owner: "Maksym (learner, app owner); details answered by an owner proxy (Opus 5.5), 2026-11-21"
reviewers: ["Tech Lead"]
updated_at: "2026-11-21"
feature_size: "S"
---

# Spec — words-from-table

> **Glossary:** [project CONTEXT](../../../CONTEXT.md) · **Builds on:** [words-from-link](../words-from-link/spec.md) (LINK-AC-nn) · [import-from-quizlet](../import-from-quizlet/spec.md) (cards become words without AI picking) · results dialog `lib/features/words/widgets/vocab_result_dialog.dart`

## 1. Context

Word lists often live in tables: a teacher's Google Sheet with English and Ukrainian columns, a CSV file, or the learner's own Google Translate "Saved" list exported to Google Sheets (the only export Google offers). Today a Sheets link pasted into "From web link" goes the PDF way and the AI *picks* words, which loses rows and ignores the translations already in the table.

Committed approach (owner, 2026-11-21): "From web link" recognises a table — a Google Sheets link, a published-sheet CSV link, or any link whose download is CSV — and reads it as CSV, never as PDF. A column dialog shows the first rows and lets the learner choose which column is the word, the translation, the definition and the context; the app pre-selects a guess. Every row with a word then opens in the existing results dialog, where the learner removes what they don't want, and Done adds them. No AI is used.

- Decision (owner, 2026-11-21): tables have their own logic, not the PDF path; a column dialog for word / translation / definition / context; all rows imported.
- Decision (owner proxy T1–T12, 2026-11-21): this replaces LINK-AC-02 for Sheets (a Sheet no longer opens as a PDF); Excel files are out; the column choice is not remembered; empty translations stay empty (no machine translation, as Quizlet); at most 1 000 rows, cells cut at 500 characters, files up to 5 MB; the source is a link source keyed by the Google file id or the cleaned address; the Google Translate export is recognised and pre-filled.
- Decision (owner proxy Q8): no KPIs; no remembered mapping.
- Decision (critic resolution, 2026-11-21): tables get their own 5 MB message; the words-from-link spec notes that Sheets left its §2 promise of the highlight flow, LINK-AC-02, the LINK-AC-06 text for Sheets and LINK-AC-17 for Excel/CSV files on Drive.

## 2. Goals

- A learner turns any shared table of words into collection words with their own translations, definitions and contexts, without retyping.
- The learner decides which column means what, with a correct guess for common tables (English | Ukrainian, Google Translate export).

## 3. Non-goals

- Excel (.xlsx/.xls) files — no package; the learner can save as Google Sheets or CSV.
- Several tabs at once — one tab per import (the one the link names, else the first).
- Editing cells or machine-translating empty translations in the app.
- Private sheets — the same sharing rule as other Google links.

## 4. User stories

### US-01: Import a word table from its link
**As a** learner **I want** to paste a Sheets or CSV link and get its rows as words **So that** a ready-made list doesn't need retyping.

### US-02: Say what each column means
**As a** learner **I want** to choose which column is the word, translation, definition and context **So that** any table layout works.

### US-03: Bring my Google Translate list
**As a** learner **I want** my exported Google Translate Saved list recognised **So that** my saved words become a collection.

### US-04: Know why a table fails
**As a** learner **I want** a plain message when a table is private, too big, not a table or empty **So that** I know what to do.

## 5. Acceptance criteria

### AC-01 (US-01) — happy
**Given** a Google Sheet shared "Anyone with the link" (also a published-sheet CSV link, a Drive link to a Google Sheet, or any link whose download is CSV)
**When** the learner pastes it in "From web link" and taps Next
**Then** after "Opening link…" the "Words from table" dialog opens for that table — the tab the link names (in its address or after #), else the first — and the PDF import does not open (this replaces LINK-AC-02 for Sheets); a Drive link counts as a Sheet when Google points it to the spreadsheet; Drive PDF, Doc and Slides links work exactly as before

### AC-02 (US-02) — happy
**Given** the "Words from table" dialog
**When** it opens
**Then** it shows the table's first 5 data rows, a "First row is a header" switch set by a guess, and four choices — Word (required), Translation, Definition, Context (each may be "None") — pre-selected by a guess (a column at least half in Cyrillic → Translation; the English text column → Word; other columns only when their header names them); one column can't fill two choices; Import is off until Word is chosen and reads "Import N words", N counting the rows that have a word

### AC-03 (US-01, US-02) — happy
**Given** a mapping with Word = column A, Translation = column B, Context = column D
**When** the learner taps Import
**Then** the results dialog opens with the sheet's name as its header, listing every row that has a word in table order with its translation, definition and context from the chosen columns (none machine-made); Done adds the kept rows to the collection the import started in, under the table's source, each row's context marked "from the source"; no AI allowance is used

### AC-04 (US-01) — domain invariant
**Given** a table with rows without a word, repeated words (any letter case) and words already in the collection
**When** it is imported
**Then** those rows are left out, the results dialog says "N rows skipped: already in the collection, repeated, without a word or in another language", and if nothing is left it says "No new words in this table."; a line break inside a cell becomes "; " and a cell longer than 500 characters is cut to 500 ending in "…"

### AC-05 (US-03) — happy
**Given** a Google Translate "Saved" export (two language columns and two text columns, English and any other language in either direction, with or without a header)
**When** the dialog opens
**Then** the language columns are not offered as a guess, Word is pre-set to the English text and Translation to the other text, row by row whichever side is English; rows with no English side are left out and counted
*(owner, 2026-11-23: was English + Ukrainian only; an English ↔ Russian export lost every row. In any other table a row whose Word cell is Cyrillic and whose Translation cell is Latin is read the other way round, so mixed directions in one column still give the English word.)*

### AC-06 (US-04) — error
**Given** a Google Sheet not shared with "Anyone with the link"
**When** the learner opens its link
**Then** the app says "This sheet isn't shared with 'Anyone with the link'. Share it that way and try again." — also for a published sheet link that no longer opens (this replaces the LINK-AC-06 text for Sheets)

### AC-07 (US-04) — error
**Given** a link to an Excel file, a table over 5 MB, a table of more than 1 000 rows, or a table with no rows
**When** the learner opens it
**Then** respectively: "This is an Excel file. Save it as Google Sheets or CSV and share that link."; "This table is too large. The largest accepted is 5 MB."; only the first 1 000 rows are read, with "Only the first 1 000 rows are read" at the top of the results dialog; "No rows to read in this table."

### AC-08 (US-01) — domain invariant
**Given** CSV with quoted cells holding commas, quotes or line breaks, a byte-order mark, and comma, semicolon or tab separators
**When** it is read
**Then** every cell reads as written ("a table reads as the spreadsheet shows it")

### AC-09 (US-01) — cross-context
**Given** the same Google Sheet imported twice into one collection, once by its edit link and once by a Drive link
**When** each Done adds words
**Then** both join one source named after the sheet (the file name Google sends, without ".csv" and without the tab name after " - ", else the site's host), a table source, shown as a link source (link badge, opens in the browser) and never published or exported (LINK-AC-12, LINK-AC-13, LINK-AC-14)

### AC-10 (US-01) — authorization
**Given** a table link
**When** it is fetched
**Then** it goes through the same safety checks as every link (LINK-AC-05): public addresses only, every redirect checked, the 30 s limit

### AC-11 (US-01) — cross-context
**Given** this feature is in the app
**When** the learner imports a PDF, a web page, a Google Doc or Slides deck, subtitles, a photo or a Quizlet set
**Then** those imports behave exactly as before

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Table of 1 000 rows | column dialog ≤ 3 s after the download on the owner's phone | device pass |
| Parsing | 100% of the cells of 6 sample CSV files (quotes, line breaks, BOM, ; and tab) | unit tests |
| Limits | 5 MB, 1 000 rows, 500 characters per cell | unit tests at the boundaries |

## 6.1 Security / privacy

- **Data classification:** confidential (a private word list; the sheet link is a key).
- **Personal data touched:** the sheet's link and name in the source, its rows as words — on the phone only; nothing goes to the service.
- **AuthZ/AuthN impact:** none; fetching follows LINK-AC-05.
- **Abuse cases:** huge or endless downloads (5 MB cap, LINK-AC-07); a CSV with formula-like cells ("=HYPERLINK…") — read as plain text, never evaluated; a link leak to the partner (never published, AC-09).
- **Security review:** N/A — no new network surface beyond words-from-link's checked fetcher.

## 7. Metrics / KPIs

<!-- N/A: owner proxy, 2026-11-21 — no KPIs. -->

## 8. Open questions

None.
