# Tracker — words-from-pdf

| Task | Title | Layer | Deps | Status |
|---|---|---|---|---|
| T1 | Add pdfrx 2.11.0 and the PDF reader with a spike on character boxes | infra | — | done |
| T2 | Write the pure PDF text rules | domain | — | done |
| T3 | Write the highlight entries model | domain | — | done |
| T4 | Keep highlights per file and the PDF import prefs | infra | T3 | done |
| T5 | Add the PDF import allowance migration | migration | — | done |
| T6 | Write the Worker PDF prompt and reply check | app | — | done |
| T7 | Add the Worker PDF words route with its allowance | ports | T5, T6 | done |
| T8 | Add the PDF source kind across the app | domain | — | done |
| T9 | Add the app's PDF words service | app | — | done |
| T10 | Add PDF sources to the words notifier | app | T8 | done |
| T11 | Add the From PDF speed-dial item and the two theme slots | ui | — | done |
| T12 | Build the PDF settings dialog and the highlight view's bottom bar | ui | T2, T3, T11 | done |
| T13 | Add the PDF page view with tap and drag highlights | ui | T1, T2, T3, T12 | done |
| T14 | Add the PDF results dialog | ui | — | done |
| T15 | Wire the PDF import flow into the Words screen | wiring | T1, T4, T9, T10, T11, T12, T13, T14 | done |
| T16 | Document the feature and the deploy order | docs | T7, T15 | done |

## Release notes
- Deploy the Worker with migration 0011 before the app (sad §7).
- Device checks: QG-1c (p95 ≤ 45 s), QG-7 (first page ≤ 2 s, highlight ≤ 100 ms).

## Device checks
- QG-7 (T13): on an Android phone and an iPhone with a text PDF of 20+ pages: the first page shows within 2 s of Next; a tap paints the highlight within 100 ms; the highlight sits under the text in Classic and Aurora and follows zoom and scroll; a long press then drag paints the phrase, the page does not pan, moving onto the next page keeps the end on the first page; pinch zoom and scrolling still work.
- pdfrx waits ~300 ms for a possible double tap before a single tap fires, against the 100 ms highlight target (QG-7); if it misses, tell the owner (turning double-tap zoom off needs a pdfrx change).
- QG-1c: p95 of Get words <= 45 s on real PDFs.
- T1: PdfDocumentReader's first-page JPEG (flutter_image_compress, a platform plugin) is only tested with a fake encoder; check it on a device (<= 300 KB); check the iOS deployment target and the iOS build with pdfrx.
- T15: the whole flow on a phone: pick, settings, highlight, Get words, results, Done; cancel in progress; Done after switching collection.
- T8: a collection with all four source kinds (photo, set, subtitles, PDF) may clip its badges on the Collections screen.
- T1: Android `flutter build apk` needs Gradle >= 8.14 or a JDK <= 21 on this Mac.
