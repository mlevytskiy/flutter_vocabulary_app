# Tracker — words-from-link

| Task | Title | Layer | Deps | Status |
|---|---|---|---|---|
| L1 | Write the pure link rules | domain | — | done |
| L2 | Build the checked HTTP probe | infra | L1 | todo |
| L3 | Read a page's visible main text in a hidden WebView | infra | L1 | todo |
| L4 | Add the web-page source kind across the app | domain | — | done |
| L5 | Join link sources by cleaned address | app | L1, L4 | todo |
| L6 | Add the From web link speed-dial item | ui | — | todo |
| L7 | Build the link dialog and Opening link… dialog | ui | L1 | todo |
| L8 | Give the PDF settings dialog a web-page mode | ui | L1 | todo |
| L9 | Build the text highlight view | ui | L1 | todo |
| L10 | Start the PDF import from downloaded bytes | app | L5 | todo |
| L11 | Open a link PDF from Notes by downloading it again | ui | L2, L4 | todo |
| L12 | Wire the link import into the Words screen | wiring | L2, L3, L5, L6, L7, L8, L9, L10 | todo |
| L13 | Document the feature and its device checks | docs | L12, L11 | todo |
