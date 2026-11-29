---
status: Draft
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-11-29"
feature_size: "M"
target_surfaces: [mobile-app, backend-service, web-frontend]  # filled in §4 — subset of: backend-service | web-frontend | mobile-app | desktop-app | cli | worker | library-sdk. Read (never re-derived) by api/sequences/tasks/plan-tests/review → _shared/surfaces.md
---

# Software Architecture Document — clone-shared-collection

<!-- 12 Arc42 sections. Empty section → <!-- N/A: <one-line reason> -->. -->
<!-- C4 Context (L1) lives inline in §3. C4 Container (L2) lives inline in §5. -->
<!-- Numbers in §10 come VERBATIM from spec.md §6 NFR — no inventing, no rounding. -->

## 1. Introduction and goals

**Intent.** A learner scans a shared page's QR code, with the phone's camera or with the app's own scanner, and gets a **cloned collection**: a copy of everything the page shows, with no learning progress, filed in the root or in a folder they pick or make. The cloned collection remembers its **original page**. While it is the **current collection** and the app is in the foreground, the app checks that page about every 10 seconds and offers the page's changes, never applying them by itself. To make the copy complete, a publish now also carries the collection's description and tags and each word's example sentence and word origin, and the shared page shows them read-only. Every shared page, old ones included, shows a QR code with its own link.

**Top-3 quality goals (1-liners; full scenarios in §10):**

1. **The learner's own edits and progress are never overwritten without asking.** A change from the page that meets a learner edit, deletion or study starts unchecked, and taking a change keeps the word's progress (spec AC-19, AC-20; KPI "Lost learner edits" = 0).
2. **Watching costs almost nothing.** One small request every 10 s ± 2 s, ≤ 2 KB when nothing changed, and 0 checks in the background (spec §6).
3. **Scan to words is quick.** ≤ 3 s p95 from scan to the sheet and ≤ 2 s p95 from Add to the words shown, for a page of 100 words (spec §6).

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| learner | scans a page, adds the cloned collection, takes the page's changes; publishes their own collection with its new fields | No |
| partner | opens the shared page, sees the QR code and the new read-only fields, edits words as today | No |
| Tech Lead (Maksym, owner) | SAD approval, supplies the signing fingerprints and the Apple team id | Yes |
| Security Lead | light review of the new entry point (links and QR codes) per spec §6.1 | No |

<!-- Decision overrides (¶4) — populated by the critic resolution loop, empty otherwise. -->

- Decision override: the change feed and the full read stay without a per-address rate limit — rationale: spec §6.1 "Check flooding" leans on "the shared page's existing per-address rate limit", but page reads have never been limited (`src/index.ts`), and a limit would also throttle open pages and several clones behind one Wi-Fi address at a speaking club. Flooding is held by the app's own cadence (one request per 10 s, foreground only, one current clone) and Cloudflare's platform limits; §11 records the residual risk (owner, 2026-11-29).
- Decision override: size stays M on route standard although the design adds a module, an API mode and a migration across three surfaces — rationale: one repo, one developer who deploys the Worker and the app; closes spec §8's size question (owner, 2026-11-29).

## 2. Constraints

**Technical.**
- App: Flutter 3.47.8 / Dart 3.13, one package, feature folders (`docs/architecture.md` §1). go_router 17.x (`^17.5.0`, held below 18) with typed routes; Riverpod 3 (`flutter_riverpod ^3.4.3`, `riverpod_annotation ^4.0.0`).
- Phone storage: Isar Community 3.4.1, pinned exactly; `CollectionStore` is the only writer of `WordCollection` (collections-screen ADR-0003, ADR-0006).
- Server: the Cloudflare Worker `vocab-photo-api/` (TypeScript), D1 for shared pages (`sessions`, `rows`, `sources`, `dialogues`), R2 for photos and scene pictures. Migrations are numbered SQL files in `vocab-photo-api/migrations/` (last: `0012_ai_word_allowance.sql`).
- The shared page is HTML rendered by the Worker plus one page script (`src/session/page.ts`, `src/session/client/`). It already polls a public change feed, `GET /s/:id/changes?since=<rev>` (good-looking-web ADR-0005), where `rev` is the page's revision counter.
- Links today: the page link is `https://vocab-photo-api.vocabphotoapi.workers.dev/s/<id>`. The app has no deep-link intent filter, no associated domains and no links package.
- App ids: Android `com.unique.androidvocabularyapp`, iOS `com.levytskiy.vocabularyapp`.

**Organisational.**
- One developer (the owner) with agents. Size M, route standard. No deadline quoted in the spec.
- The owner supplies the Android signing SHA-256 fingerprints (debug and release) and the Apple team id before the deep-link task (spec §8).

**Conventions.**
- `CLAUDE.md` rules 1–7 and `docs/architecture.md` §2: typed routes only; services from `lib/core/providers.dart`; screen data in a `@riverpod` notifier; no new packages or domain models without approval (the one approved package is a QR scanner, the approved fields are on `WordCollection`, `docs/approved-changes.md` "Clone shared collection"); new colours go into `AppDecor`.
- A background writer of a collection uses `CollectionStore.update(collectionId, change)`, never a whole-copy `put` (`docs/architecture.md` §3).
- Tests per `docs/testing.md`: `tool/test.sh smoke` while developing, `tool/test.sh -q changed` before finishing; Worker tests and `tool/worker_typecheck.sh` for Worker changes.

**Regulatory / external.**
- No personal data is added (spec §6.1). The clone stores only the original page's link on the phone.
- The QR code holds only the public link, which already gives read and edit rights; the republish right (`editToken`) never leaves the publisher's phone.
- Security review: required, light (new entry point from outside: links and QR codes).
- App Links (Android) and Universal Links (iOS) need files served from the page's domain, and the iOS entitlement needs a paid Apple developer team.

## 3. Context and scope

Two learners sit at one table. One publishes a collection and shows its shared page. The other scans the page's QR code and gets the same words into their own collections. After that their phone keeps an eye on the page while they work in the copy. The system is the app on the learner's phone plus the Worker that stores and serves the shared page.

<!-- brownfield: Flutter app (go_router + Riverpod + Isar) and a Cloudflare Worker (D1 + R2) that already serves the shared page, its edits and a public change feed by revision; no deep links, no QR library, republish replaces every row with new random ids. -->

**External systems (in / out):**

| Actor or system | Type | Interaction |
|---|---|---|
| learner | Person | scans the QR code, adds the cloned collection, takes or declines changes, publishes their own collections |
| partner | Person | opens the shared page in a browser, sees the QR code, edits words, translations and definitions |
| Phone camera app | System (external) | reads the QR code and hands its https link to the phone, which opens the app or the browser |
| Android / iOS link verification | System (external) | fetches `/.well-known/assetlinks.json` and `/.well-known/apple-app-site-association` from the Worker's domain to let the app open the page's links |
| Browser | System (external) | shows the shared page; on a phone it offers "Open in the app" through the app's own link scheme |

Trust boundary: everything the page returns (words edited by partners included) is untrusted text. The app shows it as plain text only and accepts only links of its own shared pages.

**C4 Context (L1):**

```mermaid
C4Context
    title clone-shared-collection — System Context

    Person(learner, "learner", "scans a shared page and learns its words in their own copy")
    Person(partner, "partner", "opens the shared page, shows its QR code, edits words")

    System(vocab, "Vocabulary app and its Worker", "app on the learner's phone plus the Cloudflare Worker that stores and serves shared pages")

    System_Ext(camera, "Phone camera app", "reads the QR code and opens its link")
    System_Ext(verify, "Android and iOS link verification", "checks the app may open the page's links")
    System_Ext(browser, "Browser", "shows the shared page")

    Rel(partner, browser, "opens the shared page, shows the QR code")
    Rel(browser, vocab, "loads the page, sends partner edits", "HTTPS")
    Rel(learner, camera, "scans the QR code")
    Rel(camera, vocab, "opens the page link in the app", "App Links / Universal Links")
    Rel(learner, vocab, "scans in the app, adds the clone, takes changes")
    Rel(verify, vocab, "reads the link verification files", "HTTPS")
```

## 4. Solution strategy

**Top strategic choices (the seeds for ADRs):**

1. **Build across three surfaces: the app, the Worker API and the shared page** (ADR-0001). `target_surfaces: [mobile-app, backend-service, web-frontend]`. The app scans, clones, watches and merges; the Worker carries the new fields, keeps row ids and serves the link verification files; the page draws the QR code, the new read-only fields and "Open in the app". Reading the page's HTML from the app was the alternative and was rejected: it breaks with every page change and cannot carry row ids.
2. **A word keeps one id from the publisher's phone to every clone** (ADR-0002). A publish sends each word's `WordPair.rowId`; the Worker stores it as the page row's id (a random one only when it is missing, malformed or repeated). A clone copies the page's row ids into its own `rowId`, so every later change is matched to its word by id (quality goal 1).
3. **Watch with the change feed; read the whole page only when it was republished** (ADR-0003). The clone remembers the last revision it read and asks the existing feed for changes after it, which is about 60 bytes when nothing changed (quality goal 2). The publisher rarely changes a page after publishing, so this is the common case. A republish answers `reload`; the clone then reads the whole page once (the feed without a cursor) and diffs it by row id.
4. **Three-way merge against a stored page base** (ADR-0004). The clone keeps, on `WordCollection`, the page as it was when copied or last updated (the base) and the page as last read. A change is "page value ≠ base"; a learner edit is "local value ≠ base". Lines where both hold start unchecked; declining a change moves the base to the page's value and leaves the learner's value alone. The snackbar comes back only for a change line whose key it has not shown yet, so a revision raised by a photo or an unchanged republish stays silent (AC-23).
5. **Open links with Flutter's built-in deep linking** (ADR-0005). Android App Links and iOS Universal Links on `https://<worker host>/s/<id>`, verified by files the Worker serves; the page's "Open in the app" uses the app's own scheme `vocabapp://open/s/<id>`. No links package.

**UI architecture per UI surface (inline: the alternatives are excluded by existing constraints).**
- `mobile-app`: the existing cross-platform Flutter app; typed routes for the two new full pages (QR scanner page SCR-05, Update list SCR-12); the sheets (SCR-06, SCR-07, SCR-08) and the snackbar (SCR-11) are not routes, as `docs/architecture.md` rule 1 says. State in `@riverpod` notifiers.
- `web-frontend`: the existing server-rendered shared page plus its page script. The QR code is drawn on the server as inline SVG (ADR-0006); the large QR view, Escape/close and "Open in the app" live in the page script.

Each tactical decision in later sections traces to one of these seeds. Tactical decisions that *contradict* a strategic choice are red flags — surface them in §11.

## 5. Building block view

The change extends existing modules. The app keeps its feature-folder layout: one new feature folder for the scan-and-clone flow, the merge logic as plain Dart next to it, the watcher and notice host in `core/`. The Worker gains one migration, a full-read mode on the existing change feed, app row ids kept on publish and republish, and two static verification routes. No new layer and no new style.

**Internal decomposition:**

```
lib/
├── features/clone/                     scan, open, add, update UI
│   ├── scan_qr_screen.dart             SCR-05 scanner page (mobile_scanner, permission state)
│   ├── open_shared_list_sheet.dart     SCR-06 opening / gone / offline
│   ├── already_have_it_sheet.dart      SCR-07
│   ├── add_clone_sheet.dart            SCR-08 name, word count, folder choice
│   ├── clone_changes_screen.dart       SCR-12 Update list with checkboxes
│   └── clone_changes_notifier.dart     @riverpod: lines, checks, Take changes
├── core/clone/                         no widgets
│   ├── shared_page_link.dart           parses and checks a page link → page id
│   ├── shared_page_client.dart         full read, feed read, photo and picture bytes (http)
│   ├── page_snapshot.dart              the page as read (plain Dart, from JSON)
│   ├── clone_merge.dart                three-way diff: base × page × local → change lines
│   ├── clone_maker.dart                snapshot → WordCollection (no progress) + photos
│   ├── original_page_watcher.dart      keepAlive provider: timer, lifecycle, backoff
│   ├── pending_scan.dart               provider: the page id a link or scan handed in
│   └── app_notice_host.dart            listens to scan and notice providers, global snackbar
├── core/services/collection_store.dart  + createClone(...) one-transaction action, update() for watcher writes
├── core/models/word_collection.dart     + originalPageId, originalPageRev, originalPageGoneAt,
│                                          originalPageBase (JSON: base, last-read page, notified line keys, missing pictures)
├── core/services/collection_publish_service.dart  + rowId, description, tags, context, origin in the payload
└── router/routes.dart                   + ScanQrRoute, CloneChangesRoute(collectionId); /s/:id → pending scan

vocab-photo-api/
├── migrations/0013_page_details.sql     rows: context fields + origin; sessions: description, tags
├── src/session/store.ts                 the phone's row ids on publish, republish and append (republish still replaces the rows)
├── src/session/changes.ts               full read when no cursor; new fields in the full read
├── src/session/page.ts                  QR (header corner / actions-row button), new read-only fields
├── src/session/qr.ts                    vendored MIT QR encoder → SVG
├── src/session/client/                  large QR view, Escape/close, "Open in the app"
└── src/links.ts                         /.well-known/assetlinks.json, apple-app-site-association
```

Building-block decisions (inline unless an ADR is named):
- **Page base stored as JSON on `WordCollection`** (ADR-0004): fields `originalPageId`, `originalPageRev`, `originalPageGoneAt`, `originalPageBase`. The JSON holds the base, the page as last read, the keys of the change lines the learner was already told about (a row id or collection field with the page's value; AC-23) and the pictures still missing (AC-27). No new model. The main screen's autosave `put` keeps all four fields from the stored record, as it keeps `boxes`, so only `createClone` and `update` change them.
- **QR drawn in the Worker by a vendored encoder** (ADR-0006): `src/session/qr.ts`, an MIT-licensed encoder copied with its notice, inline SVG. No npm package. Old pages get the code because the page is rendered on every open (AC-03).
- **One app-wide watcher and one notice host** (ADR-0007): a keepAlive provider watches the current collection and the app's lifecycle; a widget above the router shows the snackbar through a global `scaffoldMessengerKey` and opens waiting scans, holding both while a learning session runs.
- **A link or a scan hands a page id to a provider, not to a screen route.** The `/s/:id` location only stores the id in `pendingScanProvider` and redirects to where the learner was (cold start: the Words screen); the notice host then shows SCR-06 over that screen. This keeps sheets out of routes and makes the camera path and the scanner path the same (ux-flows "One way in after a scan").
- **Scanner package `mobile_scanner`, pinned to one exact version** (the package approved in `docs/approved-changes.md`). The way to the phone's settings when the camera is refused (AC-07) is a small `MethodChannel` in `MainActivity` and `AppDelegate`, not `permission_handler` (which would be a second package).
- **`createClone` is a new one-transaction `CollectionStore` action.** It inserts the clone with its filing (root, a picked folder, or a folder made in the root), which the glossary's *filing* entry allows for the "Add to my collections" sheet. The watcher and Take changes write through `update(collectionId, change)`.

**C4 Container (L2):**

```mermaid
C4Container
    title clone-shared-collection — Containers

    Person(learner, "learner")
    Person(partner, "partner")

    Container_Boundary(phone, "learner's phone") {
        Container(app, "Vocabulary app", "Flutter, go_router, Riverpod", "scanner, add sheet, clone maker, page watcher, three-way merge, Update list, publish")
        ContainerDb(isar, "Collection store", "Isar 3.4.1", "WordCollection with original page id, revision and base; photo files")
    }

    Container_Boundary(cf, "Cloudflare") {
        Container(api, "Worker API", "TypeScript Worker", "publish with row ids, change feed with full read, photos and pictures, link verification files")
        Container(page, "Shared page", "HTML rendered by the Worker plus page script", "words table, QR code, read-only new fields, Open in the app")
        ContainerDb(d1, "Shared page store", "D1", "sessions, rows with revisions, sources, dialogues")
        ContainerDb(r2, "Picture store", "R2", "photos and scene pictures")
    }

    System_Ext(camera, "Phone camera app", "reads the QR code")
    System_Ext(verify, "Android and iOS link verification", "checks app links")

    Rel(partner, page, "views, shows QR, edits words", "HTTPS")
    Rel(learner, camera, "scans the QR code")
    Rel(camera, app, "opens the page link", "App Links / Universal Links")
    Rel(page, app, "Open in the app", "vocabapp scheme")
    Rel(learner, app, "scans in the app, adds, takes changes")
    Rel(app, isar, "creates the clone, writes base and revision", "Isar")
    Rel(app, api, "publishes, reads the page, polls the feed, fetches pictures", "JSON/HTTPS")
    Rel(page, api, "polls the feed, sends edits", "JSON/HTTPS")
    Rel(api, d1, "reads and writes pages", "D1")
    Rel(api, r2, "reads pictures", "R2")
    Rel(verify, api, "reads verification files", "HTTPS")
```

## 6. Runtime view

Seed flows; the `sequences` stage covers every AC.

**Critical flow 1: scan, open and add the cloned collection (AC-04, AC-06, AC-09, AC-12, AC-13, AC-24)**

```mermaid
sequenceDiagram
    actor Learner as learner
    participant App as Vocabulary app
    participant Store as Collection store
    participant API as Worker API
    Learner->>App: scans the QR code (camera link or in-app scanner)
    App->>App: checks it is a shared page link of this app, keeps the page id as the pending scan
    App->>API: reads the whole page (feed without a cursor)
    alt page gone
        API-->>App: gone
        App-->>Learner: "This word list is gone", nothing added
    else no internet
        App-->>Learner: "Can't reach the shared page", Try again
    else page read
        API-->>App: title, description, tags, rows with ids, sets, photos, dialogues, revision
        App->>Store: is there a clone of this page or an own collection published as it, outside the bin?
        alt already have it
            App-->>Learner: "Already in your collections": Open it / Add another copy
        else new
            App-->>Learner: Add sheet: name, word count, folder (root)
            Learner->>App: picks a folder, taps Add
            App->>Store: createClone: words with page row ids, no progress, base = this page, revision
            App-->>Learner: clone is current, its words shown
            App->>API: fetches photo and scene-picture bytes (later, missing ones retried on checks)
        end
    end
```

**Critical flow 2: watch the original page and take its changes (AC-17 to AC-23)**

```mermaid
sequenceDiagram
    actor Learner as learner
    participant App as Vocabulary app
    participant Store as Collection store
    participant API as Worker API
    loop every 10 s while the clone is current and the app in the foreground
        App->>API: changes since the stored revision
        alt nothing new
            API-->>App: revision only, empty lists
        else partner edits
            API-->>App: changed cells, added rows, deleted rows
            App->>Store: update: page state and revision
        else republished
            API-->>App: reload
            App->>API: reads the whole page
            API-->>App: whole page
            App->>Store: update: page state and revision
        else gone
            API-->>App: gone
            App->>Store: update: page gone, checks stop
            App-->>Learner: once: original page is gone, your copy stays
        else failed or too many requests
            App->>App: no message, waits longer after a refusal, then 10 s again
        end
    end
    App->>App: three-way diff of base, page and local words
    App-->>Learner: snackbar with counts and Update (waits while a learning session runs)
    Learner->>App: Update, checks or unchecks lines, Take changes
    App->>Store: update: checked lines applied with progress kept, unchecked declined (base moves to the page value)
    App-->>Learner: updated words
```

## 7. Deployment view

Nothing new is deployed beside the existing units. The Worker is redeployed with migration `0013_page_details.sql` applied to D1 first (columns only, all nullable, so old pages keep working, AC-03). The verification files are served by the same Worker on its `workers.dev` host: the Android SHA-256 fingerprints (debug and release, and the Play signing key if the app is ever published through Play) and the Apple app id (`<team id>.com.levytskiy.vocabularyapp`) sit in `wrangler.jsonc` vars, since they are public. The app ships in the same Android and iOS builds; Android gets a `VIEW` intent filter with `autoVerify` for `https://vocab-photo-api.vocabphotoapi.workers.dev/s/*` and one for the `vocabapp` scheme, and iOS gets `Runner.entitlements` with `applinks:vocab-photo-api.vocabphotoapi.workers.dev` and a `CFBundleURLTypes` entry for `vocabapp`, plus `NSCameraUsageDescription` and Android `CAMERA` for the scanner.

**Monitoring:**
- Worker `logEvent` lines for the full read (`page read full`) and the feed (existing), with the page id's first characters only, so the 5-minute device check of the check interval (spec §6) can count requests per page.
- No alerting: a single-owner app; failures show in `wrangler tail` during device checks.
- No tracing.

**Scaling thresholds:**
- One clone polls one feed every 10 s: 360 requests an hour per learner in the foreground. The feed is a single indexed D1 batch; Cloudflare's free tier (100 000 Worker requests a day) covers about 270 learner-hours a day, far above the pair-session use in spec §7.
- If clones ever exceed that, raise the interval for pages unchanged for a day; not needed in v1.

## 8. Crosscutting concepts

| Concept | Convention | Where defined |
|---|---|---|
| Navigation | typed routes only; `ScanQrRoute` and `CloneChangesRoute(collectionId)` are new; sheets and the snackbar are not routes; `/s/:id` only hands the id to `pendingScanProvider` | `docs/architecture.md` §2 rule 1, §5 here |
| State + DI | services via `lib/core/providers.dart`; Update list data in a `@riverpod` notifier; scanner controller and sheet flags in widget `State` | `CLAUDE.md` rule 2 |
| Collection writes | the clone is created by `CollectionStore.createClone` in one transaction; every later write (revision, base, gone, taken changes, arrived pictures) goes through `update(collectionId, change)`; the autosave `put` copies the `originalPage*` fields from the stored record and never changes them; a dropped write (collection erased) is logged | `docs/architecture.md` §3 |
| Learning progress | a clone starts with no boxes, results or review logs (AC-14); taking a change keeps the word's `WordBox`, and when the word's text changes the box's `word` is rewritten with it, because a box belongs to a row only while `rowId` and `word` both match | `lib/core/models/word_box.dart`, AC-19 |
| ID strategy | a page row's id is the publisher's `WordPair.rowId` (UUID); a word appended to a live page (a film import's push) also carries its `rowId`; a partner-added row has a Worker UUID; a clone's `WordPair.rowId` is the page row id; ids are unique within one collection or page only | ADR-0002 |
| Link acceptance | a page link is accepted only when its host is the Worker's host (or the `vocabapp://open` scheme) and its path is `/s/<id>` with `id` matching the Worker's `ID_PATTERN` `[A-Za-z0-9-]{1,64}`; the page id is the identity, however the link is written (AC-08, AC-24) | `core/clone/shared_page_link.dart` |
| Error handling | app: only the Worker's `gone` answer (404 with `code: "gone"`) means gone; any other failure is "try again" with no message during watching (AC-21); `CollectionStore` never throws. Worker: existing `pageError` JSON | `src/session/edit.ts` `gone()` |
| Rate limiting | the feed and the full read are public and not rate-limited, as page reads are today; the app still backs off on 429 or 5xx (30 s, then 60 s, capped at 120 s, then back to 10 s) | `src/index.ts` ROUTES, ADR-0003 |
| Untrusted text | page text is shown as plain `Text` in the app, never as markup or tappable links; the page escapes the new fields as it escapes words today | spec §6.1 |
| Logging | Worker `logEvent`; app `debugPrint` for dropped writes and failed checks, no page content logged | existing |
| Look | every new screen and sheet follows `docs/approved-changes.md` "Clone shared collection"; new colours go into `AppDecor` slots | `CLAUDE.md` rule 3 |
| Internationalisation | English UI strings, as the rest of the app | — |

## 9. Architecture decisions

| # | Title | Status | Section |
|---|---|---|---|
| 0001 | Build the feature across the app, the Worker API and the shared page | Accepted | §4 |
| 0002 | Keep the phone's row ids on the shared page | Accepted | §4 |
| 0003 | Poll the change feed and read the whole page after a republish | Accepted | §4 |
| 0004 | Keep the page base as JSON on the word collection | Accepted | §5 |
| 0005 | Open page links with Flutter's built-in deep linking | Accepted | §4 |
| 0006 | Draw the QR code in the Worker with a vendored encoder | Accepted | §5 |
| 0007 | Run one app-wide page watcher with a global snackbar host | Accepted | §5 |

ADR files live under `docs/features/clone-shared-collection/adr/NNNN-<title>.md`.

## 10. Quality requirements

**QG-1. The learner's edits and progress are never overwritten without asking**
- **When:** the page changed or deleted a word that the learner edited, deleted or studied in the clone, and the learner opens Update.
- **Then:** that line starts unchecked (AC-20); a taken change keeps the word's box (AC-19); a declined change is not offered again unless the page changes it again. KPI target: 0 reports of a learner edit overwritten by an update, within 30 days (spec §7).
- **How verify:** unit tests of `clone_merge.dart` over the full table of base × page × local cases (edited/changed, edited/deleted, studied/deleted, deleted/changed, deleted/deleted, learner-added); a store test that Take changes keeps the `WordBox` when the word's text changes.

**QG-2. Watching costs almost nothing**
- **When:** a cloned collection is the current collection.
- **Then:** check interval 10 s ± 2 s while current and in the foreground; 0 checks in the background. Data per check with no change ≤ 2 KB.
- **How verify:** Worker log of the page's change requests during a 5-minute device check; Worker log / response size in a test (a Worker test asserts the no-change feed answer's size); a widget test with a fake clock and lifecycle that counts checks while resumed, paused, with another collection current and with the clone binned.

**QG-3. Scan to words is quick**
- **When:** the learner scans the QR code of a page with 100 words and taps Add.
- **Then:** scan to sheet ≤ 3 s p95 for a page of 100 words on a mobile connection; adding the clone ≤ 2 s p95 from Add to the words shown, photos and pictures may arrive later.
- **How verify:** manual device check on the owner's phone, 10 scans; manual device check, 10 adds.

**QG-4. The QR code is readable**
- **When:** a learner points the stock camera at the page's QR code.
- **Then:** readable by the phone camera at 1 m from a laptop screen (large view) and at 30 cm (header corner).
- **How verify:** manual device check with the stock camera on Android and iOS.

**QG-5. Old pages show the QR code**
- **When:** a page published before this feature is opened.
- **Then:** 100% of unexpired pages show the QR code with no republish.
- **How verify:** Worker test rendering a page stored without the new data.

## 11. Risks and technical debt

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
| iOS Universal Links need a paid Apple team and the Associated Domains entitlement in every build; without it the camera opens Safari, not the app | Medium | the page's "Open in the app" through the `vocabapp` scheme covers it (AC-04); device check on a debug and a release build before release | Maksym |
| Android App Links fail verification if a signing key's fingerprint is missing (a new debug machine, Play App Signing) and the camera opens the browser | Medium | all fingerprints in `wrangler.jsonc` vars; "Open in the app" as fallback; device check per build type | Maksym |
| The links are tied to the `workers.dev` host; moving the Worker to another domain breaks App Links and every printed QR code | Low | keep the host; a later move needs both hosts in the verification files and the intent filters | Maksym |
| A page published before this feature has Worker-made row ids; its first republish from the new app gives every word a new id, so a clone sees all words deleted and added once | Medium | see the open question below; until then, the Update list shows it and nothing is applied by itself | Maksym |
| Open architectural decision: match by word text once when a republished page shares no row id with the clone's base | Open question | Resolve before `tasks`; it would keep progress across the one-time id change of old pages, but goes against clarify's "match by row identity, not text" rule | Maksym |
| A republish still replaces every row, so each republish makes every clone read the whole page (about 30 KB for 100 words) and every open page reload | Low | republishes are rare (owner, 2026-11-29); a diffing republish (ADR-0003 option 2) stays possible later | Maksym |
| The page base JSON can drift from the words if a write skips it | Medium | only `createClone` and `update` change the base, inside the same transaction as the words; parsing tests; a broken base is treated as "no base" (every page value offered, all lines unchecked) | Maksym |
| `vocabapp://open/s/<id>` from a page when the app is not installed shows a browser error on iOS | Low | the button shows only on phone widths and says "Open in the app"; Android uses `intent://` with a browser fallback | Maksym |
| The change feed and the full read have no per-address rate limit (§1 ¶4 override), so a script could flood them, as it already can today | Low | the app polls only every 10 s in the foreground with backoff on 429/5xx; add a read limit if `wrangler tail` ever shows abuse | Maksym |
| A sentence from a private PDF, web page or subtitle becomes public when published | Low | the share sheet warning (AC-26) | Maksym |

**Accepted debt (acceptable in v1, plan to fix later):**
- The base keeps the whole page per clone in one JSON string (about 30 KB for 100 words); fine for the pair-session scale, worth a typed model if clones grow to thousands of words.
- Changes of a set, photo or dialogue alone are not offered (spec assumptions ledger); only those linked to an added word come along.

## 12. Glossary

| Term | Meaning |
|---|---|
| cloned collection | a collection the learner added from a shared page they scanned: a copy of what the page showed, with no learning progress, that remembers its original page (CONTEXT.md) |
| original page | the shared page a cloned collection was copied from, watched while the clone is current and the app is open (CONTEXT.md) |
| shared page | the public web page of a published collection, opened through its link; anyone holding the link can read and edit it (CONTEXT.md) |
| current collection | the one collection the main screen is editing; only the current clone is watched (CONTEXT.md) |
| filing | where a collection sits on the Collections screen; the Add sheet sets a clone's first place (CONTEXT.md) |
| learner / partner | the phone owner who collects words / a person who opens a shared link (CONTEXT.md) |
| learning session | one run of Learn → Exercises; a scan or a snackbar that arrives during one waits (CONTEXT.md) |
| page revision (rev) | the Worker's counter of a shared page, raised by every write; the clone remembers the last one it read |
| change feed | the Worker's public answer "everything of this page after revision N"; without N it is the full read of the page |
| page base | what the clone stores of its original page: the page as it was when copied or last updated, and the page as last read; the three-way merge compares it with the clone's words. Not yet in CONTEXT.md, add with `/sdd:glossary` |
| pending scan | the page id a link or a scan handed to the app, waiting to be opened over the current screen. Not yet in CONTEXT.md, add with `/sdd:glossary` |
