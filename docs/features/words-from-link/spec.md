---
status: Draft
owner: "Maksym (learner, app owner); questions answered by an owner proxy (Opus 5.5), 2026-11-20"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-11-20"
feature_size: "M"
---

# Spec — words-from-link

> **Glossary:** [project CONTEXT](../../../CONTEXT.md)
> **Reference module / docs / channels used:** [words-from-pdf spec](../words-from-pdf/spec.md) (the PDF import this feature reuses — its AC are referred to as PDF-AC-nn) · `docs/approved-changes.md` · `lib/features/words/widgets/words_speed_dial.dart` · `lib/features/words/widgets/quizlet_link_dialog.dart` · `lib/features/words/pdf_import_flow.dart` · a check on 2026-11-20 that Google's export of a Slides deck shared "anyone with the link" returns a PDF without sign-in

## 1. Context

A learner's reading material often lives behind a link, not in a file on the phone: Google Slides decks and Docs from a teacher, PDFs on a website, articles. Today the learner has to download a file first and then use "From PDF", which works badly on a phone (the Google viewer, Downloads, finding the file again), and an article can't be imported at all.

Why now: the owner asked for it on 2026-11-20 right after the PDF import was built, with a teacher's Google Slides deck as the example. The PDF import, its settings dialog, its highlight view, the AI word picking and its checks on the service, the results dialog and the PDF source are all in place.

Committed approach: a fifth speed-dial item, "From web link", opens a link dialog. The app works out what the link is, in this order: (A) a Google Slides, Docs, Sheets or Drive file link is turned into Google's own download-as-PDF address; (B) any link whose download is a PDF; both then run the PDF import exactly as today, starting at its settings dialog. (C) Any other web page is opened invisibly on the phone, its visible main text is read and split into paragraphs, and the learner sees a settings dialog and then a full-screen text highlight view that looks and works like the PDF highlight view; Get words then uses the same AI word picking. Everything is fetched by the phone; links and documents never pass through the service, only the chosen text does. The sharpest risks from the failure-mode review are unsafe addresses (the phone's own files, the home network), wall pages read as content, and the link — a key to a private document — leaking to the partner; AC-05, AC-12, AC-13 and §6.1 are there to prevent them.

- Decision (owner proxy L1–L14, 2026-11-20): a separate item right after "From PDF"; a Quizlet-style link dialog; the order A → B → C; a PDF from a link is an ordinary PDF source; one page only, no crawling; no Google sign-in, no new package, no fetching on the service, no logins in the hidden page; Rules shared with the PDF import; the PDF import's allowance shared; titles "Words from PDF" / "Words from web page".
- Decision (owner proxy, from the failure-mode review and clarify K1–K12, 2026-11-20): only public http(s) addresses — the pasted link, every redirect and every load of the hidden page (blocked loads are skipped silently); a download stops at 50 MB; a wall is recognised before Get words (less than 500 characters of visible main text with English wall words — a teaser above a paywall goes through); only text the page shows after loading is read (up to 3 s for late text, nothing expanded or scrolled); a long page gets a paragraph range like a PDF's page range, at most 150 000 characters; a link source keeps the web link and joins an existing source by cleaned address, never by name; the link is never published or exported; Rules, level and maximum are one setting shared with the PDF import; no language check on the phone (the service's "No English text" message, as PDF).
- Decision (owner proxy L11, 2026-11-20): no KPIs (§7).
- Decision (orchestrator for the owner, review 2026-11-21): a public link that fails to open has its own message, "This link can't be opened. Check it and try again." (AC-07); the AC-05 text with "Paste a web link (https://…)." is only for addresses that are not public and unsafe redirects.

## 2. Goals

- A learner turns a shared Google document, a PDF on the web, or an article into a reviewed word list from just its link, without downloading anything by hand.
- Every link either reaches the familiar highlight-and-pick flow or ends with a plain message saying why it can't, before any AI allowance is used.
- Nothing about the link reaches anyone but the learner and, for the chosen text only, the AI.

> **Sheets moved to words-from-table (2026-11-21):** a Google Sheet, a published-sheet link or any CSV download no longer reaches the highlight-and-pick flow; it opens the "Words from table" column dialog and its rows become words without AI ([words-from-table](../words-from-table/spec.md) AC-01).

## 3. Non-goals

- Signing in to Google or any site — needs a new package and a Google project; the learner can share the file "Anyone with the link" or download it and use From PDF.
- Following links or reading several pages — one link, one page.
- YouTube or other video — cancelled by the owner (docs/features/words-from-youtube); a video page is read like any page.
- Other export formats (Docs as text, Sheets as a table) — the PDF export is one known path.

## 4. User stories

### US-01: Get words from a link
**As a** learner
**I want** to paste a link from the + button and get words from what it points to
**So that** I don't have to download files first

### US-02: Google files just work
**As a** learner
**I want** a shared Google Slides deck, Doc, Sheet or Drive file to open like a PDF
**So that** my teacher's materials become word lists

### US-03: Read any page
**As a** learner
**I want** an article's text shown in readable paragraphs where I can highlight words as in a PDF
**So that** I can import words from what I read online

### US-04: Know why a link fails
**As a** learner
**I want** a plain message when a link is private, blocked, too big or has no text
**So that** I know what to do instead

### US-05: Keep my links private
**As a** learner
**I want** the link to stay in my app
**So that** a private document's link never reaches my partner

## 5. Acceptance criteria

### AC-01 (US-01) — happy
**Given** a learner on the Words screen
**When** the learner opens the + button
**Then** "From web link" is offered right after "From PDF", and choosing it opens the link dialog with a paste field, filled with the clipboard's text when that text starts with http:// or https://

### AC-02 (US-02) — happy
**Given** a Google Slides deck shared "Anyone with the link"
**When** the learner pastes its edit link and taps Next
**Then** "Opening link…" shows with Cancel, then the PDF import's settings dialog opens titled "Words from PDF" with the deck's name and its pages, and from there everything works as the PDF import (PDF-AC-02 … PDF-AC-27); the same holds for a Doc, a Sheet and a Drive file link

> **Changed by words-from-table (2026-11-21):** not for a Sheet — a Sheet (or a Drive link Google points to a spreadsheet) opens the "Words from table" dialog, never the PDF import ([words-from-table](../words-from-table/spec.md) AC-01). Slides, Docs and Drive PDFs are unchanged.

### AC-03 (US-01) — happy
**Given** a link to a page that sends a PDF, with or without ".pdf" in its address
**When** the learner taps Next
**Then** it opens in the PDF import as in AC-02, decided by what the address actually sends, never by the address alone

### AC-04 (US-03) — happy
**Given** a link to an English article
**When** the learner taps Next
**Then** after "Opening link…" a settings dialog titled "Words from web page" opens (level, maximum, paragraphs "all (1–N)", the shared Rules, the privacy note, Next), then a full-screen text view shows the page's visible main text in paragraphs, with the page title and site in the top bar and the PDF view's bottom bar; highlighting works as in the PDF view (PDF-AC-03, PDF-AC-04, PDF-AC-25, adjacent taps) with a paragraph in the place of a page — adjacent taps join words of one paragraph with only spaces between them, however the screen wraps it, and a drag stays within one paragraph; Get words, progress, results and Done work as in PDF-AC-06 … PDF-AC-21, except that the source is a web-page source joined by address (AC-13) and the PDF page and file rules (PDF-AC-11, PDF-AC-12, PDF-AC-13) are replaced by AC-07, AC-08 and AC-10

### AC-05 (US-04) — error
**Given** the learner pastes text that is not a public http or https address — another scheme, a phone file, a local network or loopback address — or a link that redirects to one
**When** the learner taps Next, or the redirect happens
**Then** nothing is opened or read, and the app says "This link can't be opened. Paste a web link (https://…)."; a public page that tries to load something from such an address while it opens gets nothing from it, without a message

### AC-06 (US-04) — error
**Given** a Google file that is not shared "Anyone with the link"
**When** the learner opens its link
**Then** no word picking starts and the app says "This file isn't shared with 'Anyone with the link'. Share it that way, or download it and use From PDF."

> **Changed by words-from-table (2026-11-21):** for a Google Sheet (and a published sheet link that no longer opens) the text is "This sheet isn't shared with 'Anyone with the link'. Share it that way and try again." ([words-from-table](../words-from-table/spec.md) AC-06).

### AC-07 (US-04) — error
**Given** a link that downloads more than 50 MB, a page whose readable text is longer than allowed for one import (PDF-AC-12), a page with no readable text, or a link that doesn't open within 30 s (60 s for a download)
**When** the learner opens it
**Then** the download stops at 50 MB, and the app says, respectively, "This file is too large. The largest accepted is 50 MB.", lets the learner choose fewer paragraphs, "No text to read on this page.", or "The link took too long to open. Try again."
- A public link that does not open — a "not found" or server error, a site name that does not exist, a download that is neither a PDF nor a web page, a page that fails to load, or an error while opening — gets "This link can't be opened. Check it and try again." ("Paste a web link (https://…)." is kept for the AC-05 cases only) (added by review 2026-11-21).

### AC-08 (US-04) — error
**Given** a page that is a cookie or consent wall, a sign-in page, a paywall or a "checking your browser" page
**When** the learner opens it
**Then** when the page's visible main text is shorter than 500 characters and reads as a wall, no word picking starts and the app says "This page blocks reading. Open it in a browser, or download it.", and the allowance is not used; a teaser of real text above a paywall goes on with what is visible, and a consent banner over an article is left out as not part of the main text

### AC-09 (US-03) — domain invariant
**Given** a page with text hidden from the reader (hidden elements, invisible text) or added outside the main content (menus, footers, cookie banners, "read next" feeds)
**When** its text is read
**Then** only the main text the page shows after it has loaded (waiting up to 3 s for late text) is shown and sent; collapsed "Read more" parts and text further down that the page has not loaded are not read ("only what the learner can see is material")

### AC-10 (US-03) — happy
**Given** a long article of 900 paragraphs
**When** the settings dialog opens
**Then** the paragraph range opens at the first paragraphs that fit 150 000 characters, with the note "At most 150 000 characters are read at a time", and the learner can choose another range, as pages for a PDF (PDF-AC-12); a heading is its own short paragraph, a line of fewer than 3 words that is not a heading joins the next paragraph, and captions and code are left out

### AC-11 (US-01) — happy
**Given** the learner tapped Cancel in "Opening link…"
**When** the link was still opening or downloading
**Then** it stops, nothing is read or sent, and the learner is back on the Words screen

### AC-12 (US-05) — authorization
**Given** a collection with a web-page source or a PDF source from a link
**When** the learner shares the collection's link or exports it
**Then** the partner and the export see only the words; the link, the page text and the source's name are never published

### AC-13 (US-03) — cross-context
**Given** the same article opened twice into one collection, once with tracking parameters and "www." and once without, and two unrelated pages or Google decks both titled "Home"
**When** each import's Done adds words
**Then** the two copies of the article join one source, and the two "Home" items stay separate sources ("a source is the page's address, not its title"); the address compared is the final one after redirects, with the host in lower case, "www." dropped ("m." kept), http and https equal, the part after # dropped, tracking parameters (utm_…, fbclid, gclid, ref) dropped and a trailing slash dropped; a Google file is the same file by its id; a PDF picked as a file still joins by name (PDF-AC-07)

### AC-14 (US-03) — cross-context
**Given** a web-page source on the Notes page or the photo panel
**When** the learner looks at it and taps it
**Then** its tile shows a link badge, "N words" and its name (the page title, cleaned and shortened, or the site's name), with no picture, and a tap opens the link in the browser; a PDF source from a link keeps its web link, and a tap on its picture downloads it again (50 MB, 60 s, not kept) and opens it in the plain PDF viewer, or says "This link can't be opened any more."

### AC-17 (US-02, US-04) — error
**Given** a Drive link to a file that is neither a PDF nor a Google document (a Word file, an image, a video), or a big Drive file behind Google's "can't scan for viruses" page
**When** the learner opens it
**Then** for another type the app says "This Drive file isn't a PDF or a Google document. Download it as PDF and use From PDF."; Google's confirmation step is passed once on the learner's behalf, and if a second one appears the app says "Can't download this Drive file. Download it and use From PDF."

> **Changed by words-from-table (2026-11-21):** a CSV file on Drive is read as a table, and an Excel file (.xlsx/.xls) says "This is an Excel file. Save it as Google Sheets or CSV and share that link." ([words-from-table](../words-from-table/spec.md) AC-01, AC-07).

### AC-15 (US-04) — authorization
**Given** a link import of either kind
**When** the learner taps Get words
**Then** it counts toward the same allowance as PDF imports (PDF-AC-16); opening a link and failing before Get words never counts; a page with no English text gets the service's "No English text found on these pages." after Get words and counts, as for a PDF (PDF-AC-13)

### AC-16 (US-01) — cross-context
**Given** this feature is in the app
**When** the learner imports from a photo, subtitles, a PDF file or Quizlet
**Then** those imports look and behave exactly as before

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Opening a shared Google Slides deck of 30 slides | settings dialog ≤ 10 s on Wi-Fi | device pass, 3 decks |
| Opening an article | text view ≤ 8 s on Wi-Fi | device pass, 5 news/blog pages |
| Download limit | stops at 50 MB; a 50 MB + 1 byte file gets the AC-07 message | test with a local server |
| Page load limit | 30 s page, 60 s download | test with a slow server |
| Address safety | 0 non-public addresses opened, including after redirects | unit tests over a list of unsafe addresses |
| Main-text extraction | ≥ 90% of the article's paragraphs, ≤ 5% menu/footer text | 10 saved pages, compared by hand |

## 6.1 Security / privacy

- **Data classification:** confidential — a link can be the key to a private document, and the text can be private.
- **Personal data touched:** the link and the page name are kept on the phone in the source; the page's text in the source's full text, as for PDF. The chosen text goes to the service once (as PDF). Nothing else leaves the phone.
- **AuthZ/AuthN impact:** none on the service (the existing route and its checks). On the phone the hidden page runs without the learner's cookies or logins, cannot open other apps, ask for permissions or download files by itself.
- **Abuse cases:**
  - Unsafe addresses (file, intent, javascript, local network, loopback, redirects to them): refused (AC-05).
  - Hidden text and instructions in a page: only visible main text is read; the service's checks still apply (AC-09, PDF-AC-14).
  - Huge or endless downloads: stopped at 50 MB and by time limits (AC-07).
  - A private-document link reaching the partner: never published or exported (AC-12).
  - Wall pages using up the AI allowance: recognised before Get words (AC-08, AC-15).
- **Security review:** Required — the phone loads arbitrary pages from pasted links.

## 7. Metrics / KPIs

<!-- N/A: owner proxy decision L11, 2026-11-20 — no KPIs; §6 and the device pass are the check. -->

## 8. Open questions

None.
