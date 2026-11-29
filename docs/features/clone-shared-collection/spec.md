---
status: Draft
owner: "Maksym (learner, app owner)"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-11-29"
feature_size: "M"
---

# Spec — clone-shared-collection

> **Glossary:** [project CONTEXT](../../../CONTEXT.md) (adds *cloned collection*, *original page*)
> **Reference module / docs / channels used:** the owner's conversation of 2026-11-29 (raw idea + decisions below) · `vocab-photo-api/src/session/page.ts` (shared page layout: title, meta line, actions row) · `vocab-photo-api/migrations/0001_sessions.sql`, `0003_set_sources.sql`, `0007_session_title.sql` (what a shared page stores) · `lib/core/services/collection_publish_service.dart` (what a publish sends) · `lib/core/models/word_collection.dart`, `word_pair.dart` (what the phone stores) · `lib/features/app_menu/app_drawer.dart` (main menu)

**Raw idea (owner, verbatim, 2026-11-29):** "I want to add posibility to add clone of collection to my collections from shared page. So shared page should have qr code. when I scan this QR code I want to have posibility to add this collection to my collections and pick folder for it if I want or create it in root folder."

**Owner decisions (2026-11-29):** both ways of scanning, one QR code for both; copy everything the page has except what the publisher kept private (photos only when published), never learning progress; keep a link to the original page and check it every 10 seconds only while the cloned collection is the current collection and the app is open, then show a notice in the app; the QR code is approved as a visible change, on every shared page including old ones; at phone width an "Open in the mobile app" button sits next to the QR button and does what scanning the code on that phone does (owner, 2026-11-29, after design); the in-app scanner is reached from the main menu; QR placement variant D (wide screens: small QR always in the header corner; phone widths: a QR button in the actions row opening a large QR); size M, route standard; Update shows each change with a checkbox; a repeated scan offers "Open it" or "Add another copy". Clarify (2026-11-29): a dismissed notice means "remind me later"; taking a change keeps the word's learning progress; the notice is a snackbar on whatever screen is open; a published collection also carries its description, tags, each word's example sentence and word origin, and the page shows them; the QR link must open the app in every build (Android and iPhone, debug and release); no "Publish as my own page" on a gone page.

## 1. Context

Two learners meet (a speaking club, a lesson) and one of them publishes a collection to a shared page. Today anyone at the table can read, edit and download the page, like a partner does, but the second learner, who also has the app, cannot get those words into their own collections. The only ways are the AnkiDroid file or typing the words again. The shared page is a dead end for anyone with the app.

Why now: the app is used in pairs, and the owner wants the other side of the table to end up with the same collection on their phone, filed where they want it, in a single scan.

Committed approach: every shared page shows one QR code holding its own link. Scanning it, with the phone's camera or with a scanner inside the app, leads to an "Add to my collections" sheet. The sheet makes a **cloned collection**: a copy of everything the page shows (words with their translations, definitions, example sentences and word origins; the name, description and tags; Quizlet sets, film dialogues with their scene pictures, photos when the publisher included them), with no learning progress, filed in the root or in a folder the learner picks or makes. The cloned collection remembers its **original page**. While it is the current collection and the app is open, the app checks the page every 10 seconds and offers what changed; it never applies a change by itself.

Today the page holds less than the publisher's phone: only words, translations, definitions, the name and the published sources. This feature makes a publish also carry the collection's description and tags, and each word's example sentence (with its word form and the publisher's own sentence translation) and word origin (film name, season, episode, time). The page shows them read-only. Translation and definition options, word groups and all learning data stay on the publisher's phone. PDF, subtitle and web-page sources themselves are still never published. A sentence taken from them does become public once published, and the share sheet says so. A word whose example sentence is missing gets one from the receiving phone's own background preparation, as any imported word does.

## 2. Goals

- A learner gets a partner's shared collection into their own collections with one scan and one confirmation, filed where they want it.
- The same QR code works whether it is scanned with the phone's camera or from inside the app, on every shared page, old and new.
- A cloned collection stays close to its original page: while the learner works in it, they learn about the page's changes and choose which to take, without losing their own edits.

## 3. Non-goals

- **Copying learning progress or phone-only details** (boxes, statuses, results, review logs, word groups, translation and definition options): learning progress is personal, and the other details stay unpublished.
- **Editing the new fields on the page**: partners see the description, tags, example sentences and word origins but edit only words, translations and definitions, as today.
- **Sending the publisher's edits by themselves**: the publisher's app changes reach the page, and so the clones, when the publisher republishes (Share link), as today.
- **Copying sources the publisher kept private** (photos not included, PDFs, subtitles, web pages): the publisher chose not to share them.
- **Changing the original page from the clone**: the clone is the learner's own copy. Editing or publishing it never touches the original page.
- **Watching in the background or with system notifications**: checks run only while the app is open and the cloned collection is current, to save battery and data.
- **Accounts or access control on the QR code**: like the link, the QR code is the only credential, as the shared page already works.

## 4. User stories

### US-01: See the QR on the page

**As a** partner
**I want** to see a QR code for the collection on its shared page
**So that** a learner next to me can scan it straight from my screen

### US-02: Scan with the phone camera

**As a** learner
**I want** to scan the shared page's QR code with my phone's camera
**So that** the app opens ready to add that collection

### US-03: Scan from inside the app

**As a** learner
**I want** to open a QR scanner from the app's main menu
**So that** I can add a shared collection even when my camera app doesn't open links in apps

### US-04: Add the collection where I want it

**As a** learner
**I want** to see the collection's name and word count and pick its folder (root by default, or a new folder)
**So that** the clone lands where I keep my collections

### US-05: Get everything the page shows

**As a** learner
**I want** the clone to hold every word, translation, definition, set, dialogue and published photo of the page, with no one's learning progress
**So that** I learn it as my own from the start

### US-06: Keep the link to the original page

**As a** learner
**I want** my cloned collection to show and open its original page
**So that** I can go back to the page we shared

### US-07: Take the page's changes when I choose

**As a** learner
**I want** to be told, while I work in the cloned collection, that words were added, changed or deleted on the original page, and to pick which changes to take
**So that** my copy stays up to date without losing my own edits

### US-08: Don't add the same page twice by mistake

**As a** learner
**I want** to be told when a scanned page is already in my collections
**So that** I open the one I have, or add another copy on purpose

### US-09: Publish the whole collection

**As a** learner
**I want** my published collection to carry its description, tags, example sentences and word origins, and the page to show them
**So that** partners see them and learners who clone it get them

## 5. Acceptance criteria

### AC-01 (US-01) — happy path

**Given** a shared page is opened on a wide screen
**When** the page has loaded
**Then** a small QR code holding the page's own link sits in the header corner, and tapping it shows the same code large enough to scan from across a table; it closes with a close button, Escape or a tap outside

### AC-02 (US-01) — happy path

**Given** a shared page is opened at phone width
**When** the page has loaded
**Then** the actions row shows a QR button next to "Download for AnkiDroid", "Learn" and the photo button, no QR code is in the header, and tapping the button shows the large QR code with a close button

### AC-03 (US-01) — cross-context

**Given** a shared page that was published before this feature existed and has not expired
**When** anyone opens it
**Then** it shows the QR code exactly as a newly published page does, without the learner republishing it

### AC-04 (US-02) — happy path

**Given** a learner with the app installed, on Android or iPhone, in a debug or a release build
**When** they scan a shared page's QR code with the phone's camera and open the link
**Then** the app opens and shows the "Add to my collections" sheet for that page; where the phone opens the page in the browser instead, the page offers "Open in the mobile app", which does the same

### AC-28 (US-02) — happy path

**Given** a shared page opened in a phone's browser (phone width)
**When** the page has loaded
**Then** the actions row shows an "Open in the mobile app" button next to the QR button; tapping it opens the app on that phone with the page's own link and leads to the same "Add to my collections" sheet (or "Already in your collections") as scanning the QR code with that phone

### AC-29 (US-02) — error

**Given** a phone without the app installed
**When** the person taps "Open in the mobile app"
**Then** they stay on the shared page, which tells them the button needs the app installed; nothing else changes on the page

### AC-05 (US-02) — cross-context

**Given** a person without the app installed
**When** they scan the same QR code with the phone's camera
**Then** the shared page opens in their browser as it does today

### AC-06 (US-03) — happy path

**Given** a learner in the app
**When** they choose "Scan QR code" in the main menu and point the camera at a shared page's QR code
**Then** the scanner closes and the "Add to my collections" sheet for that page appears

### AC-07 (US-03) — authorization

**Given** a learner who has refused the app permission to use the camera
**When** they open "Scan QR code"
**Then** the scanner shows no camera picture, explains that scanning needs the camera, and offers a way to the phone's settings to allow it

### AC-08 (US-03) — error

**Given** a learner in the scanner
**When** they scan a QR code that does not hold a shared page's link of this app
**Then** the scanner stays open and tells them "This QR code is not a shared word list", and nothing is added or opened

### AC-09 (US-04) — happy path

**Given** the "Add to my collections" sheet for a shared page
**When** it opens
**Then** it shows the page's name (or "Vocabulary" for a page without one), its number of words, and a folder choice set to the root of the Collections screen; tapping Add puts a cloned collection with that name in the root, makes it the current collection and shows its words

### AC-10 (US-04) — happy path

**Given** the "Add to my collections" sheet
**When** the learner picks an existing folder, or makes a new folder from the sheet, and taps Add
**Then** the cloned collection is filed in that folder (a new folder is made in the root), and the sheet closes

### AC-11 (US-04) — error

**Given** the learner is making a new folder from the sheet
**When** they leave the folder name blank
**Then** the sheet does not make the folder and tells them the folder needs a name; Add stays possible with the folder choice it had before

### AC-12 (US-04) — error

**Given** a scanned page that has expired or been removed, or a phone without internet
**When** the app tries to show the sheet
**Then** it shows "This word list is gone" for a gone page, or "Can't reach the shared page — check the internet" offline with a Try again button, and adds nothing

### AC-13 (US-05) — happy path

**Given** a shared page with words (each with its translation and definition as the page shows them now, partners' edits included), Quizlet sets, film dialogues with scene pictures, and photos the publisher included
**When** the learner adds it
**Then** the cloned collection holds the same words in the page's order with the same translations, definitions, example sentences (with word form and sentence translation) and word origins, the page's description and tags, the sets with their names and links, the dialogues with their lines and pictures, and the photos linked to their words; a row with no word on the page is not copied

### AC-14 (US-05) — domain invariant

**Given** a shared page whose collection was learned by its publisher
**When** the learner adds it
**Then** every word of the cloned collection is new to the learner (no box, status, result or review history), because a clone starts with no learning progress

### AC-15 (US-05) — authorization

**Given** a cloned collection
**When** the learner publishes it from the app
**Then** it gets its own new shared page and never overwrites or edits the original page, because only the original's publisher may republish it

### AC-16 (US-06) — happy path

**Given** a cloned collection
**When** the learner looks at its details on the Collections screen or the main screen
**Then** they see that it was copied from a shared page, with the page's link, and tapping the link opens the original page in the browser

### AC-17 (US-07) — cross-context

**Given** a cloned collection whose original page is still online
**When** it is the current collection and the app is in the foreground
**Then** the app checks the original page about every 10 seconds, and checks right away when the app comes back to the foreground; it does not check while the app is in the background, while another collection is current, or while the cloned collection is in the recycle bin

### AC-18 (US-07) — happy path

**Given** a cloned collection is current and, on its original page, words were added or deleted, or a field of a word (word, translation, definition, example sentence, word origin) or of the collection (name, description, tags) changed, and the learner has not taken or declined that change yet
**When** the next check finds a change the learner has not been told about
**Then** the app shows a snackbar on whatever screen is open (after the learner leaves a running learning session), saying how many words were added, changed and deleted (and that the collection's details changed, when they did), with an Update button; nothing in the clone changes yet. Dismissing the snackbar means "remind me later": the changes stay waiting and are listed at the next Update

### AC-19 (US-07) — happy path

**Given** the change notice
**When** the learner taps Update
**Then** they see each change on its own line with a checkbox, checked except the lines of AC-20: an added word with its translation, a changed word with the old and the new value of the field that changed, and a deleted word. Taking the checked changes applies only those to the clone and declines the unchecked ones, which are not offered again unless the page changes them again. A taken change keeps the word's learning progress; a taken added word lands after the word that comes before it on the page (at the end when there is none). A word moved on the page is not a change

### AC-20 (US-07) — domain invariant

**Given** the learner edited or deleted a word in the clone, or studied it, and the page also changed or deleted it
**When** the change is listed after Update
**Then** the line starts unchecked, because the app never overwrites the learner's edits or progress without asking: a word the learner edited and the page changed shows both values; a word the learner edited or studied and the page deleted says so; a word the learner deleted and the page changed offers to bring it back; a word deleted on both sides is not listed, and words the learner added are never listed

### AC-21 (US-07) — error

**Given** a cloned collection is current and its checks fail for any reason other than the page being gone (no internet, the service busy or refusing too many checks)
**When** checks keep failing
**Then** the app shows no error and no notice, keeps checking (waiting longer after a refusal for too many checks, then back to 10 seconds), and shows the changes once a check succeeds

### AC-22 (US-07) — cross-context

**Given** a cloned collection whose original page has expired or been removed
**When** a check gets the answer that the page is gone (and no other failure counts as gone)
**Then** the app tells the learner once that the original page is gone and their copy stays, stops checking that page for good, and the collection's details show the page as gone

### AC-23 (US-07) — happy path

**Given** the learner dismissed the change snackbar
**When** later checks find no new change on the page
**Then** the snackbar does not come back; it comes back when the page changes again, and Update then lists the waiting changes and the new ones together

### AC-24 (US-08) — domain invariant

**Given** a learner who already has a cloned collection of a page (outside the recycle bin), or who published that page from their own collection
**When** they scan that page's QR code
**Then** instead of the plain sheet they see "Already in your collections" (or "This is your own collection") with Open it and Add another copy; Open it makes that collection current (the most recently opened one when there are several copies), and Add another copy goes on to the sheet. A page is the same page whatever way its link is written; an own collection in the recycle bin does not count

### AC-25 (US-09) — happy path

**Given** a learner's collection with a description, tags, words with example sentences and words from a film
**When** they publish it (or republish it)
**Then** the shared page shows the description under the title, the tags, each word's example sentence under the word, and a film word's origin (film, season, episode, time), all read-only; a collection published before this feature shows none of them until republished

### AC-26 (US-09) — cross-context

**Given** a learner publishing a collection whose example sentences came from a PDF, web page or subtitles they never publish
**When** they open the share sheet
**Then** the sheet tells them that example sentences and the description become public with the link, as it already says of the name

### AC-27 (US-05) — error

**Given** a cloned collection whose photos or scene pictures did not all arrive when it was added
**When** it is the current collection and the next checks run
**Then** the missing pictures are fetched again on those checks, and until one arrives its place shows "Photo not available", as the photo panel does today

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Scan to sheet | ≤ 3 s p95 for a page of 100 words on a mobile connection | manual device check on the owner's phone, 10 scans |
| Adding the clone | ≤ 2 s p95 from Add to the words shown, photos and pictures may arrive later | manual device check, 10 adds |
| Check interval | 10 s ± 2 s while current and in the foreground; 0 checks in the background | Worker log of the page's change requests during a 5-minute device check |
| Data per check with no change | ≤ 2 KB | Worker log / response size in a test |
| QR readability | readable by the phone camera at 1 m from a laptop screen (large view) and at 30 cm (header corner) | manual device check with the stock camera on Android and iOS |
| Old pages | 100% of unexpired pages show the QR code with no republish | Worker test rendering a page stored without the new data |

## 6.1 Security / privacy

- **Data classification:** internal: the copied words are what the shared page already shows to anyone holding its link.
- **Personal data touched:** none new. The clone stores the original page's link on the learner's phone. Nothing about the learner is sent to the page beyond the checks themselves.
- **AuthZ/AuthN impact:** the QR code carries only the public link, which already gives read and edit rights to the page. A clone never receives the publisher's right to republish. A new entry point opens the app from a link: the app accepts only links of its own shared pages and ignores the rest.
- **Abuse cases:**
  - Republish takeover: a clone never holds the publisher's republish right, so the original page can't be overwritten from a clone (AC-15).
  - Private sentences made public: an example sentence from a PDF, web page or subtitles becomes public once published; the share sheet says so before publishing (AC-26).
  - Link exposure: anyone who sees the screen can scan the code. This is the same exposure as showing the link, which the share sheet already warns about.
  - Harmful text from partners: words edited on the page are shown in the app as plain text only, never as markup or links that run.
  - Malicious QR codes: a code holding any other link is refused in the scanner (AC-08), and a deep link to another address doesn't open the sheet.
  - Check flooding: checks run only from a foreground app on one current collection, every 10 seconds, and stay under the shared page's existing per-address rate limit.
- **Security review:** Required, light: the app gets a new entry point from outside (links and QR codes).

## 7. Metrics / KPIs

- **Scans that end in an added collection** — baseline: 0 (no feature). Target: ≥ 80% of sheets shown end in Add or Open it, over the first 30 days, counted on the owner's device checks.
- **Clones made** — baseline: 0. Target: ≥ 5 cloned collections across the owner's pair sessions within 30 days of release.
- **Change notices acted on** — baseline: 0. Target: ≥ 50% of change notices lead to Update within 30 days, counted on the owner's device checks.
- **Lost learner edits** — baseline: n/a. Target: 0 reports of a learner edit overwritten by an update, within 30 days.

## 8. Open questions

- [x] Which builds open the app from the camera? Resolved 2026-11-29: all of them, Android and iPhone, debug and release (AC-04); the page's "Open in the mobile app" covers a phone that opens the browser. Design picks the mechanism; the owner supplies the signing fingerprints and the Apple team id. — owner: Maksym
- [x] "Publish as my own page" on a gone page? Resolved 2026-11-29: no; the learner publishes the copy as usual. — owner: Maksym
- [x] The scope grew in clarify (the publish side and the page now carry and show four more fields). Re-classify size (M → L?) before design? Resolved 2026-11-29 in design: stay M, standard route (sad §1 ¶4). — owner: Maksym

## Assumptions ledger (easy depth: veto any in clarify)

- After Add, the cloned collection becomes the current collection and its words are shown (AC-09), which also starts the checks.
- A scan that reaches the app while a learning session is running shows the sheet after the learner leaves the session. The session is not interrupted; the change snackbar waits the same way.
- Clarify (settled without asking, veto any): a clone's word is matched to its page row by the row's own identity on the page, not by its text or position, so editing a word's text is a change; only the page's answer "gone" ends checking; added words land after their page neighbour; pictures that did not arrive are fetched again on later checks (AC-27); with several copies, Open it opens the most recently opened one.
- "Already in your collections" ignores clones in the recycle bin (AC-24).
- Updating a clone never changes its name unless the learner keeps a "name changed" line checked. The name is listed like any other change and counts for the notice (AC-18).
- A new folder made from the sheet is made in the root, not inside another folder (AC-10); deeper filing stays on the Collections screen.
- The clone's sources (sets, photos, dialogue pictures) and film dialogues are listed as changes only when a word linked to them is added. A new or edited dialogue, set or photo alone is not offered.
