# Tracker — words-from-table

| Task | Title | Deps | Status |
|---|---|---|---|
| W1 | Read CSV tables in pure Dart | — | done |
| W2 | Guess columns and build word candidates | W1 | done |
| W3 | Teach the link probe tables | — | done |
| W4 | Build the Words from table dialog | W2 | done |
| W5 | Show table rows in the results dialog | W2 | done |
| W6 | Wire tables into the link import | W3, W4, W5 | done |
| W7 | Document the table import | W6 | done |

## Device checks

- [ ] A real shared Sheet with English | Ukrainian imports with the right columns.
- [ ] A Google Translate Saved export to Sheets imports.
- [ ] A CSV link imports.
- [ ] A private Sheet shows "This sheet isn't shared with 'Anyone with the link'. Share it that way and try again."
- [ ] An .xlsx on Drive shows "This is an Excel file. Save it as Google Sheets or CSV and share that link."
- [ ] 1 000 rows: from Next to the dialog in 3 s or less.
- [ ] The name of the source is shown for the imported table.
