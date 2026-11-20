---
status: approved
tool: code
updated_at: "2026-11-20"
---

# Screens — words-from-link

> Code-mode manifest (owner proxy L1: no board). Everything reuses existing widgets and the words-from-pdf look.

| SCR | Screen | Reuse | States |
|---|---|---|---|
| SCR-01 | speed dial item "From web link" | `SpeedDialChild`, `Icons.link`, new `AppDecor.dialLink` (all five themes), after "From PDF" | default; messages as SnackBar |
| SCR-02 | link dialog "Words from web link" | the Quizlet link dialog's layout without its how-to animation: a paste field (clipboard prefill for http(s) text), a Paste button, Close, Next | empty → Next off; non-address → "Paste a web link (https://…)" under the field |
| SCR-03 | "Opening link…" | the PDF progress dialog's look (indeterminate bar + Cancel) | loading; cancelled |
| SCR-04 | web page settings "Words from web page" | `pdf_settings_dialog.dart` in web mode: the page title under the title, level, maximum, "Paragraphs" ("all (1–N)" or a–b, note "At most 150 000 characters are read at a time"), Rules + Reset to default, note, Close, Next | as PDF |
| SCR-05 | text highlight view | the PDF highlight view's top bar (Back, page title, site host) and bottom bar; body: a scrolling list of paragraphs in the app's body text style, headings in the title style, highlights in `AppDecor.pdfHighlight` with 3 px radius | loading none (text is ready); Get words' progress dialog is the PDF one titled "Picking words from the page…" (the PDF keeps "Picking words from the PDF…", AC-16; review 2026-11-21); messages as PDF |
| SCR-06 | web-page source tile | the PDF tile without picture: link badge `Icons.link`, "N words" over the name; Collections badge kind `link` | — |
