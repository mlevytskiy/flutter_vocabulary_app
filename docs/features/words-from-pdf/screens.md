---
status: approved
tool: code
updated_at: "2026-11-20"
board: https://claude.ai/artifact/XWqQoNtak1JL4QEW2LDUYZ
---

# Screens — words-from-pdf

> Variant **B in reverse order**, picked by the owner (2026-11-20) on the board above: the settings dialog first, then the highlight view. Messages, badge and "in collection" label per owner proxy S3–S5.
> Reuse first: the import dialogs' Material widgets, `vocab_result_dialog.dart`, the photo panel tile, `AppDecor`.

## SCR-01 Words screen — speed dial (changed)

| State | Content |
|---|---|
| default | 4th `SpeedDialChild` "From PDF", `Icons.picture_as_pdf`, `AppDecor.dialPdf` / `onDial`, after "From subtitles", before "Import from Quizlet" |
| message | the subtitle import's message style (SnackBar) for AC-13, AC-16, AC-17 texts (`PdfImportMessages`) |

## SCR-02 File chooser — system (`file_selector` `openFile`, `XTypeGroup` pdf)

## SCR-03 Settings dialog (new, `AlertDialog` like the subtitle import dialog)

| Part | Content |
|---|---|
| title | "Words from PDF", the file name without ".pdf" under it |
| fields | My English level (A1–C2 dropdown, as the subtitle dialog); Maximum (number 1–100); Pages ("all (1–N)" or "a–b"; "At most 50 pages are read at a time" when the PDF is longer) |
| Rules | multi-line field labelled "Rules", holding the learner's last Rules or the default text (spec AC-10), "N / 800" counter, a "Reset to default" text button |
| note | "The text of the chosen pages is sent to the AI to pick words." |
| actions | Close, Next (off while a value is invalid; the message under the field in the error colour) |

## SCR-07 Highlight view (new, full-screen `Dialog.fullscreen`)

| Part | Content |
|---|---|
| top bar (56 px) | Back ← (to SCR-03, nothing lost), file name, "N pages · page P" |
| body | pdfrx viewer; highlights drawn under the text in `AppDecor.pdfHighlight` (amber `#FFE082` in Classic), 3 px radius |
| bottom bar | "N highlighted · up to M words"; the message line in the error colour ("Raise the maximum or remove highlights", "These pages hold too much text — choose fewer pages", "A highlight holds up to 6 words" for 2 s); Get words (filled button) off while a message stands |
| states | loading (spinner until page 1 renders) |

## SCR-04 Progress dialog (new, like the subtitle progress dialog without word preview)

"Picking words from the PDF…" with an indeterminate bar and Cancel.

## SCR-05 Results dialog (changed: `showPdfResultDialog`)

The subtitle results dialog with the PDF name as the header text and no poster; highlights first; a highlight already in the collection shows a small "in collection" label after the word in the secondary text colour (S4) and has no remove control (Done skips it); the model · time · cost line; empty message "No new words on these pages." when only in-collection highlights and no AI words remain.

## SCR-06 Photo panel tile / Notes / Collections badge (changed)

A PDF source tile shows its first-page JPEG, "N words" over its name, and a "PDF" badge with `Icons.picture_as_pdf` drawn as the Quizlet and film badges (S5). Collections screen badge kind: `pdf`.
Notes (owner, 2026-11-20, AC-27): tapping a PDF source's picture opens the PDF in a plain full-screen viewer (`Dialog.fullscreen`: top bar with Close ✕ and the source name, pdfrx `PdfViewer`, no highlights); a missing file or no link → SnackBar "This PDF is no longer on the phone. Import it again to open it."; password/damaged → "Can't open this PDF.".

## New `AppDecor` slots

`dialPdf` (speed-dial background) and `pdfHighlight` (highlight fill), set in all five themes.
