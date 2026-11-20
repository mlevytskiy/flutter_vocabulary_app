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
- [ ] Review 4 (AC-09): an article with a collapsed "Read more" box (max-height + overflow hidden) reads only the visible part; a page whose body has `overflow-x: hidden` and a page with a scrolling `main` pane still read the whole article.
- [ ] Review 10: an article whose headline sits in its own `<header>` inside `<article>` keeps the headline; the site's top `<header>` (outside the article, or `role="banner"`) is left out.
- [ ] Review 1 (AC-05, Android): a public page whose script POSTs a form to a local address (e.g. 192.168.x) ends with "Paste a web link (https://…)." and no text is read.
- [ ] Review 2 (AC-11, iOS): Cancel while a slow page loads stops it at once (no late requests in the proxy log) and the next link open works.
