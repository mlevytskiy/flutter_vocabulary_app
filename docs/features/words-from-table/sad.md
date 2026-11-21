---
status: Draft
owner: "Maksym; owner proxy (Opus 5.5), 2026-11-21"
updated_at: "2026-11-21"
feature_size: "S"
target_surfaces: [mobile-app]  # no Worker change
---

# Software Architecture Document — words-from-table

## 1. Introduction and goals
Turn a shared table (Google Sheet, published CSV, CSV download) into collection words through a column dialog and the existing results dialog, with no AI (spec §2). Quality goals: cells read exactly (AC-08); the right path for every table link (AC-01); the same safety as every link (AC-10).

## 2. Constraints
CLAUDE.md rules; no new package (hand-written CSV reader, no Excel); reuse words-from-link's checked `LinkFetcher`, `link_rules.dart`, link sources (`SourceKind.link`, `linkSourceKey`), and the results dialog.

## 3. Context and scope
Same as words-from-link §3; the Worker is not called.

## 4. Solution strategy
- The probe learns tables (ADR-0001): Sheets links → `…/export?format=csv&gid=<gid>`; published `/d/e/<id>/pub` → `output=csv`; a Drive link that lands on a Google Sheet → its CSV export; any download with `text/csv` or a `.csv` name → table; `.xlsx`/`.xls` (by type or name) → Excel message; a Sheets sign-in/request-access → the sheet message. Result `LinkTable(bytes, name, keepUrl)`. Tables are checked before the PDF route.
- Pure table rules (ADR-0002): RFC 4180 reader (quotes, "" escapes, line breaks in cells, BOM, `,` `;` tab detected from the first lines), limits (5 MB at the fetcher, 1 000 rows, 500-char cells with "…", line breaks → "; "), header guess, column guess, Google Translate export detection, rows → word candidates with skip counts.
- UI: a new "Words from table" dialog (styled like the PDF settings dialog: AlertDialog, preview table, four dropdowns, header switch); then the results dialog with the Quizlet-style skip line.

## 5. Building block view

| Block | Responsibility |
|---|---|
| `core/table/table_csv.dart` | pure CSV reader + limits |
| `core/table/table_columns.dart` | pure header/column guess, Translate export rule, rows → candidates (dedupe, collection skip, empty word skip, language filter) |
| `core/link/link_rules.dart`, `link_fetcher.dart` (changed) | table recognition, CSV export addresses, `LinkTable`, Excel + private-sheet failures |
| `core/link/link_import_messages.dart` (changed) | the AC-06/AC-07 texts |
| `features/words/widgets/table_columns_dialog.dart` | SCR-02 |
| `features/words/widgets/vocab_result_dialog.dart` (changed) | `showTableResultDialog` (sheet name header, skip line, empty message) |
| `features/words/link_import_flow.dart` (changed) | `LinkTable` → column dialog → results → Done via `upsertLinkSource(kind: link)` / `addWordsTo(link:)`; rows: origin `SourceType.link`, context kind source |

## 6. Runtime view

```mermaid
sequenceDiagram
    actor L as learner
    participant A as App
    participant G as Google or web
    L->>A: paste link, Next
    A->>G: checked probe (CSV export address)
    alt table
        G-->>A: CSV bytes and file name
        A->>A: read CSV, guess header and columns
        A-->>L: Words from table dialog
        L->>A: choose columns, Import N words
        A-->>L: results dialog with skip line
        L->>A: Done
        A->>A: rows added under the table's link source
    else private, Excel, too large, empty
        A-->>L: message on the Words screen
    end
```

## 7. Deployment view
App only; no Worker deploy.

## 8. Crosscutting concepts
Safety and limits from words-from-link; formula-looking cells are plain text; nothing leaves the phone; late results as words-from-pdf.

## 9. Architecture decisions

| ADR | Title | Status |
|---|---|---|
| [0001](./adr/0001-recognise-tables-in-the-link-probe-and-read-them-as-csv.md) | Recognise tables in the link probe and read them as CSV | Accepted |
| [0002](./adr/0002-read-csv-and-guess-columns-in-pure-dart.md) | Read CSV and guess columns in pure Dart | Accepted |

## 10. Quality requirements

| ID | Scenario | How verified |
|---|---|---|
| QG-1 | "100% of the cells of 6 sample CSV files (quotes, line breaks, BOM, ; and tab)" | unit tests |
| QG-2 | "5 MB, 1 000 rows, 500 characters per cell" | boundary unit tests |
| QG-3 | "column dialog ≤ 3 s after the download on the owner's phone" (1 000 rows) | device pass |

## 11. Risks and technical debt

| Risk | Severity | Mitigation |
|---|---|---|
| The Google Translate export's exact columns are unconfirmed | Medium | detection by content, not position; the dialog lets the learner fix it; device check with a real export |
| Drive links to a Sheet may not redirect predictably | Low | a Drive answer pointing to the spreadsheet address is the signal (ADR-0001); otherwise the Drive rules of words-from-link apply; device check |

## 12. Glossary
[CONTEXT.md](../../../CONTEXT.md): learner, collection, web-page source (a table source is a link source too).
