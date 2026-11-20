# Tracker — words-from-link

| Task | Title | Layer | Deps | Status |
|---|---|---|---|---|
| L1 | Write the pure link rules | domain | — | done |
| L2 | Build the checked HTTP probe | infra | L1 | done |
| L3 | Read a page's visible main text in a hidden WebView | infra | L1 | done |
| L4 | Add the web-page source kind across the app | domain | — | done |
| L5 | Join link sources by cleaned address | app | L1, L4 | done |
| L6 | Add the From web link speed-dial item | ui | — | done |
| L7 | Build the link dialog and Opening link… dialog | ui | L1 | done |
| L8 | Give the PDF settings dialog a web-page mode | ui | L1 | done |
| L9 | Build the text highlight view | ui | L1 | done |
| L10 | Start the PDF import from downloaded bytes | app | L5 | done |
| L11 | Open a link PDF from Notes by downloading it again | ui | L2, L4 | done |
| L12 | Wire the link import into the Words screen | wiring | L2, L3, L5, L6, L7, L8, L9, L10 | done |
| L13 | Document the feature and its device checks | docs | L12, L11 | done |

## Device checks

- [ ] A real shared Slides, Doc, Sheet and Drive link (strategy A, a real Google deck).
- [ ] A private Google file: the sign-in message.
- [ ] A direct PDF link.
- [ ] 5 articles: the hidden page loads inside the dialog on Android and iOS; headings come out as headings; QG-4 extraction quality on 10 pages.
- [ ] A cookie wall.
- [ ] A paywall teaser.
- [ ] Cancel while loading.
- [ ] A plain-http page on iOS (ATS).
- [ ] The 9 JS checks listed in tasks/L3.md.
- [ ] QG-5 timings.
