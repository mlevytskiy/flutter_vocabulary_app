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
| T10 | Add PDF sources to the words notifier | app | T8 | todo |
| T11 | Add the From PDF speed-dial item and the two theme slots | ui | — | done |
| T12 | Build the PDF settings dialog and the highlight view's bottom bar | ui | T2, T3, T11 | todo |
| T13 | Add the PDF page view with tap and drag highlights | ui | T1, T2, T3, T12 | todo |
| T14 | Add the PDF results dialog | ui | — | todo |
| T15 | Wire the PDF import flow into the Words screen | wiring | T1, T4, T9, T10, T11, T12, T13, T14 | todo |
| T16 | Document the feature and the deploy order | docs | T7, T15 | todo |

## Release notes
- Deploy the Worker with migration 0011 before the app (sad §7).
- Device checks: QG-1c (p95 ≤ 45 s), QG-7 (first page ≤ 2 s, highlight ≤ 100 ms).
