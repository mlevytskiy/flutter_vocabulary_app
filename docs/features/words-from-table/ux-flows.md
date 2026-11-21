---
status: approved
feature_size: "S"
updated_at: "2026-11-21"
---

# UX flows — words-from-table

| ID | Screen | Entry | Exit |
|---|---|---|---|
| SCR-01 | link dialog + "Opening link…" (words-from-link) | + → From web link | SCR-02, message |
| SCR-02 | "Words from table" column dialog | a table link opened | SCR-03, Close → Words screen |
| SCR-03 | results dialog (existing) | Import | Done → Words screen |

```mermaid
flowchart TD
    A[SCR-01 link and Opening link] -->|a table| B[SCR-02 Words from table]
    A -->|private sheet, Excel, too big, empty| M[Words screen message]
    B -->|close| W[Words screen]
    B -->|Import N words| C[SCR-03 results dialog]
    C -->|Done| D[Words screen, rows added under the table source]
    C -->|close| W
```

A Sheets or CSV link opens the column dialog instead of the PDF import; the learner checks the preview and the four choices and taps "Import N words"; the results dialog lists the rows with the skip line, and Done adds them. A private sheet, an Excel file, a too-large or empty table ends with its message.

| AC | Shown by |
|---|---|
| AC-01, AC-06, AC-07, AC-10 | SCR-01 → table / message |
| AC-02, AC-05 | SCR-02 |
| AC-03, AC-04, AC-09 | SCR-03 → Done |
| AC-08, AC-11 | N/A: parsing rule / other imports unchanged |
