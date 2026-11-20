---
status: approved
tool: code
updated_at: "2026-11-20"
board: https://claude.ai/artifact/XWqQoNtak1JL4QEW2LDUYZ
---

# Screens — words-from-pdf

> Variant **A** picked by the owner proxy (S1–S5, 2026-11-20) from the board above (A, B, C; drawn in the Classic theme).
> Reuse first: the import dialogs' Material widgets, `vocab_result_dialog.dart`, the photo panel tile, `AppDecor`.

## SCR-01 Words screen — speed dial (changed)

| State | Content |
|---|---|
| default | 4th `SpeedDialChild` "From PDF", `Icons.picture_as_pdf`, `AppDecor.dialPdf` / `onDial`, after "From subtitles", before "Import from Quizlet" |
| message | the subtitle import's message style (SnackBar) for AC-13, AC-16, AC-17 texts (`PdfImportMessages`) |

## SCR-02 File chooser — system (`file_selector` `openFile`, `XTypeGroup` pdf)

## SCR-03 PDF dialog (new, full-screen `showDialog` / `Dialog.fullscreen`)

| Part | Content |
|---|---|
| top bar (56 px) | close ✕ (48 px), file name without ".pdf" (ellipsis), "N pages · page P" |
| body | pdfrx viewer on the theme's surface-variant background, pages with a light shadow; highlights drawn under the text in `AppDecor.pdfHighlight` (amber `#FFE082` in Classic) with 3 px radius |
| bottom panel — collapsed (default, S2) | drag handle; "N highlighted · up to M words" + expand chevron; message line (S3); Get words (filled button, 48 px, full width) |
| bottom panel — expanded | + highlight chips (each with ×, in `pdfHighlight`), a row of three fields: Maximum (number), Level (A1–C2 dropdown), Pages ("all (1–N)" or "a–b"); "Extra rules (optional)" field with a Clear ✕, hint "e.g. only phrasal verbs, skip medical terms", counter at 300; note "The text of the chosen pages is sent to the AI to pick words." |
| message line (S3) | directly under the counter line, theme error colour, in both panel states: "Raise the maximum or remove highlights" · "At most 50 pages are read at a time" · "These pages hold too much text — choose fewer pages" · "A highlight holds up to 6 words" (2 s) · field limits (AC-11); the faulty field is also marked when expanded |
| states | loading (spinner over the body until page 1 renders), Get words disabled (any message above, or 0 pages) |

## SCR-04 Progress dialog (new, like the subtitle progress dialog without word preview)

"Picking words from the PDF…" with an indeterminate bar and Cancel.

## SCR-05 Results dialog (changed: `showPdfResultDialog`)

The subtitle results dialog with the PDF name as the header text and no poster; highlights first; a highlight already in the collection shows a small "in collection" label after the word in the secondary text colour (S4) and has no remove control (Done skips it); the model · time · cost line; empty message "No new words on these pages." when only in-collection highlights and no AI words remain.

## SCR-06 Photo panel tile / Notes / Collections badge (changed)

A PDF source tile shows its first-page JPEG, "N words" over its name, and a "PDF" badge with `Icons.picture_as_pdf` drawn as the Quizlet and film badges (S5). Collections screen badge kind: `pdf`.

## New `AppDecor` slots

`dialPdf` (speed-dial background) and `pdfHighlight` (highlight fill), set in all five themes.
