# Epic — clone-shared-collection

> **Spec:** [spec.md](../spec.md) · **Design:** [sad.md](../sad.md) · **Data model:** [data-model.md](../data-model.md) · **API:** [openapi.yaml](../contracts/openapi.yaml) · **Screens:** [screens.md](../screens.md) · **ADRs:** [adr/](../adr/)

## Goal

A partner shows the shared page's QR code, and the learner scans it to get the same collection, filed where they want and with no learning progress ([spec §2](../spec.md)). While the copy is current, the app watches the original page and lets the learner take its changes line by line, without overwriting their own edits or progress.

## Scope

- **In:** Worker (migration 0013, row ids and new fields on publish, full read on the feed, QR code, read-only fields, app-link files, "Open in the mobile app"); app (original-page fields, link acceptance, page client, clone maker, three-way merge, watcher, deep links, scanner, the SCR-04 to SCR-13 screens and sheets, publish payload).
- **Out:** spec §3 non-goals; matching words by text when an old page's first republish changes every row id (owner, 2026-11-29: accepted, sad §11); changes to a set, photo or dialogue alone.

## Task map

```mermaid
flowchart LR
    T01["T01 migration: page details migration"]
    T02["T02 ports: worker publish row ids and details"]
    T03["T03 ports: worker feed full read"]
    T04["T04 ui: page qr code"]
    T05["T05 ui: page read only details"]
    T06["T06 ports: app links and open in app"]
    T07["T07 domain: original page fields"]
    T08["T08 domain: shared page link"]
    T09["T09 infra: shared page client"]
    T10["T10 app: clone maker"]
    T11["T11 app: publish details and share warning"]
    T12["T12 domain: clone merge"]
    T13["T13 app: original page watcher"]
    T14["T14 wiring: pending scan and deep links"]
    T15["T15 ui: scan qr screen"]
    T16["T16 ui: open shared list"]
    T17["T17 ui: add clone sheet"]
    T18["T18 ui: change snackbar"]
    T19["T19 ui: update list"]
    T20["T20 ui: details original page row"]
    T01 --> T02
    T01 --> T03
    T01 --> T05
    T04 --> T05
    T04 --> T06
    T08 --> T09
    T07 --> T10
    T09 --> T10
    T09 --> T12
    T07 --> T13
    T09 --> T13
    T10 --> T13
    T12 --> T13
    T08 --> T14
    T08 --> T15
    T14 --> T15
    T07 --> T16
    T09 --> T16
    T14 --> T16
    T10 --> T17
    T16 --> T17
    T13 --> T18
    T16 --> T18
    T19 --> T18
    T07 --> T19
    T12 --> T19
    T07 --> T20
```

Parallel starts: T01, T04, T07, T08, T11. Worker lane (T01–T06) and app lane (T07–T20) meet only through the contract.

## Tasks

See [tracker.md](./tracker.md) for status. Machine contract: [tasks.json](../tasks.json).

| # | Task | Layer | Blocked by | DoD (short) |
|---|---|---|---|---|
| T01 | [Promote the page-details migration as 0013](./t01-page-details-migration.md) | migration | — | The staged migration is promoted to `vocab-photo-api/migrations/0013_page_details.sql`; it applies on the loca |
| T02 | [Keep the phone's row ids and store the new fields on publish, republish and append](./t02-worker-publish-row-ids-and-details.md) | ports | T01 | Worker test: a publish with row ids stores them as the row ids; a missing, malformed or repeated id gets a ran |
| T03 | [Answer the change feed without a cursor with the whole page](./t03-worker-feed-full-read.md) | ports | T01 | Worker test: a full read returns every field of the contract's full-read schema in page order, wordless rows i |
| T04 | [Draw the QR code on the shared page and open the large QR view](./t04-page-qr-code.md) | ui | — | Worker test: a page stored without the new data (old page) renders the QR SVG and the actions-row QR button (A |
| T05 | [Show the description, tags, sentences and film origins on the shared page](./t05-page-read-only-details.md) | ui | T01, T04 | Worker test: a page with the new fields shows each of them in place; HTML in them is escaped |
| T06 | [Serve the app-link files and add "Open in the mobile app" to the page](./t06-app-links-and-open-in-app.md) | ports | T04 | Worker test: both files are served as JSON with the configured package, fingerprints and app id, and `/s/*` pa |
| T07 | [Add the original-page fields to WordCollection and keep them on autosave](./t07-original-page-fields.md) | domain | — | Store test: a `put` of a copy without the fields keeps the stored values |
| T08 | [Accept only this app's shared page links and take the page id](./t08-shared-page-link.md) | domain | — | Unit test: every accepted form returns the same id |
| T09 | [Read the shared page and its feed into a page snapshot](./t09-shared-page-client.md) | infra | T08 | MockClient test: a full-read fixture parses into a snapshot with every field, a null title included |
| T10 | [Make the clone in one transaction and fetch its pictures](./t10-clone-maker.md) | app | T07, T09 | Store test: from a snapshot fixture the clone holds every copied field in page order and no progress |
| T11 | [Publish row ids and the new fields, and warn that they become public](./t11-publish-details-and-share-warning.md) | app | — | MockClient test: the publish body matches the contract's `EntryDetails`, description and tags; append entries  |
| T12 | [Diff the base, the page and the learner's words into change lines](./t12-clone-merge.md) | domain | T09 | Unit table test over every QG-1 case: edited/changed, edited/deleted, studied/deleted, deleted/changed, delete |
| T13 | [Watch the current clone's original page about every 10 seconds](./t13-original-page-watcher.md) | app | T07, T09, T10, T12 | Fake-clock test: checks counted while resumed (every 10 s), at once on resume and on becoming current, none pa |
| T14 | [Hand links and scans to a pending scan, and open the app from page links](./t14-pending-scan-and-deep-links.md) | wiring | T08 | Router test: `/s/<id>` and `vocabapp://open/s/<id>` set the pending id and land on the earlier screen (Words o |
| T15 | [Add "Scan QR code" to the menu and build the scanner page](./t15-scan-qr-screen.md) | ui | T08, T14 | Widget test with a fake scan source: a shared link closes the page and sets the pending id |
| T16 | [Open a pending scan: "Opening shared list…" and "Already in your collections"](./t16-open-shared-list.md) | ui | T07, T09, T14 | Widget test: gone and offline show their dialogs and add nothing; Try again reads again |
| T17 | [Build the "Add to my collections" sheet with its folder choice](./t17-add-clone-sheet.md) | ui | T10, T16 | Widget test: the sheet shows the name or "Vocabulary", the word count and the root choice |
| T18 | [Show the change snackbar and the page-gone notice on any screen](./t18-change-snackbar.md) | ui | T13, T16, T19 | Widget test: the counts text for several mixes, including details-only |
| T19 | [Build the Update list and Take changes](./t19-update-list.md) | ui | T07, T12 | Widget test: lines are grouped with old → new values; conflict lines start unchecked with their reason |
| T20 | [Show the original page in the collection details](./t20-details-original-page-row.md) | ui | T07 | Widget test: a clone shows the row and a tap launches the page link |

## Risks / Hard rules

- CLAUDE.md rules: typed routes only (`ScanQrRoute`, `CloneChangesRoute`, `/s/:id`); services from `providers.dart`; screen data in `@riverpod` notifiers; looks only as approved in `docs/approved-changes.md` "Clone shared collection" and [screens.md](../screens.md); new colours go into `AppDecor`; `mobile_scanner` is the only new package, pinned exactly; no `permission_handler`.
- Collection writes: `createClone` (one transaction) and `update` only; the autosave `put` never changes the `originalPage*` fields (sad §8).
- Only the Worker's 404 `gone` means gone; any other failure is silent (AC-21).
- Page text is shown as plain text in the app and escaped on the page (spec §6.1).
- Device checks the tests cannot cover: camera → app on Android/iPhone, debug/release (owner's fingerprints and Apple team id needed); QR readable at 1 m / 30 cm; QG-3 timings. Worker deploy and the 0013 apply are owner steps.
