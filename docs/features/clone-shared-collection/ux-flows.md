---
status: approved
feature_size: "M"
updated_at: "2026-11-29"
---

# UX flows — clone-shared-collection

> Flows for [spec.md](./spec.md). They show how people move between screens. Each screen's states and parts are described in `screens`.

## Platform decisions

- **Posture:** mobile-first everywhere (owner, 2026-11-29). The app is portrait. The shared page is drawn for phone width first: the QR button sits in the actions row. The wide-screen header QR (variant D) is the secondary case and opens the same large QR view.
- **One way in after a scan:** the camera path and the scanner path both end in the same "Opening shared list…" step, and from there in the same branches: gone, offline, already have it, or the add sheet.
- **Modality:** the scanner is a full page reached from the main menu. "Opening…", "Already in your collections" and the Add sheet open over the screen that was showing, like the other imports. The Update list is a full page because it can be long.
- **The change snackbar** shows over whatever screen is open. During a learning session it waits until the learner leaves it, and so does a scan that arrives then.
- **Design input (not decided here):** how the camera's link opens the app in every build, how "Open in the mobile app" on the page reaches the app, and how the 10-second check pauses with the app's foreground state.

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Shared page | Words table. At phone width a QR button in the actions row; on a wide screen a small QR in the header. At phone width an "Open in the mobile app" button next to the QR button (without the app: a hint that it needs the app). Read-only description, tags, example sentences and word origins | link, QR scan without the app, SCR-11 link | SCR-02, app (SCR-06) |
| SCR-02 | Large QR view | The page's QR code, big enough to scan across a table; close | SCR-01 QR button / header QR | SCR-01 |
| SCR-03 | Phone camera app (outside the app) | Reads the QR code and offers to open its link | the learner's camera | app (SCR-06) or SCR-01 in the browser |
| SCR-04 | Main menu | "Scan QR code" item, beside Collections, Words, App settings and Learning progress | any app screen | SCR-05 |
| SCR-05 | QR scanner page | Camera view. States: no camera permission (explain and open settings), "This QR code is not a shared word list" | SCR-04 | SCR-06, SCR-04/back |
| SCR-06 | Opening shared list… | Progress while the page is read; "This word list is gone"; offline with Try again | SCR-03 link, SCR-05 scan, SCR-01 "Open in the mobile app" | SCR-07, SCR-08, back |
| SCR-07 | Already in your collections | "Already in your collections" or "This is your own collection": Open it, Add another copy | SCR-06 | SCR-09, SCR-08 |
| SCR-08 | Add to my collections sheet | Name, word count, folder choice (root by default), New folder (name needed), Add | SCR-06, SCR-07 Add another copy | SCR-09 |
| SCR-09 | Words screen (main screen) | Shows the current collection; a cloned collection's words after Add or Open it | SCR-08 Add, SCR-07 Open it, app start | SCR-10, SCR-12, SCR-13 |
| SCR-10 | Collection details sheet | Existing details. For a cloned collection: "Copied from a shared page", the page link (or "page is gone") | SCR-09 / Collections screen | SCR-01 in the browser, back |
| SCR-11 | Change snackbar | "N added · N changed · N deleted (details changed)" with Update; dismiss means "remind me later"; also the one-time "original page is gone, your copy stays" | any app screen while the clone is current | SCR-12, stays on screen |
| SCR-12 | Changes from the shared page (Update list) | One line per change with a checkbox (conflict lines start unchecked), Take changes | SCR-11 Update | SCR-09 |
| SCR-13 | Share sheet | Existing share sheet; now also warns that the description and example sentences become public | SCR-09 share | SCR-01 (published), back |
| SCR-14 | Learning session | Existing. A scan or a snackbar that arrives here waits | Learn | the screen before, then the waiting SCR-06 / SCR-11 |

## Flows

### Flow: US-01 — See the QR on the page

```mermaid
flowchart TD
    A[SCR-01 Shared page opens] --> B{Screen width}
    B -->|phone width| C[SCR-01 QR button in the actions row]
    B -->|wide screen| D[SCR-01 small QR in the header corner]
    C -->|tap QR button| E[SCR-02 Large QR view]
    D -->|tap small QR| E
    E -->|close, Escape or tap outside| A
    A --> F{Published before this feature?}
    F -->|yes or no, same QR| B
```

A partner opens the shared page. At phone width the actions row has a QR button, and tapping it opens the large QR view. On a wide screen a small QR sits in the header corner, and tapping it opens the same large view. The large view closes with its close button, Escape or a tap outside, back to the page. A page published before this feature shows the QR the same way, with no republish (AC-03).

### Flow: US-02 — Scan with the phone camera

```mermaid
flowchart TD
    A[SCR-03 Camera app reads the QR] -->|open the link| B{App installed?}
    B -->|no| C[SCR-01 Shared page in the browser, as today]
    B -->|yes| D{Phone opens the app?}
    D -->|yes| E[SCR-06 Opening shared list]
    D -->|no, opens the browser| F[SCR-01 Shared page with Open in the mobile app]
    F -->|tap Open in the mobile app| E
    H[SCR-01 Shared page in a phone browser] -->|tap Open in the mobile app next to QR| I{App installed?}
    I -->|yes| E
    I -->|no| J[SCR-01 stays, hint: needs the app installed]
    E --> G[Open-page branches, see flow US-04 and US-08]
```

The learner points the phone's camera at the QR code and opens the link. Without the app the shared page opens in the browser, as today (AC-05). With the app, on Android or iPhone, debug or release, the app opens straight to "Opening shared list…". If the phone opens the browser anyway, the page offers "Open in the mobile app", which leads to the same step (AC-04). A person who opens the page in the phone's browser can also tap "Open in the mobile app" next to the QR button: with the app it leads to the same step (AC-28); without it the page stays and says the button needs the app (AC-29). From there the shared branches of flow US-04 and US-08 follow.

### Flow: US-03 — Scan from inside the app

```mermaid
flowchart TD
    A[SCR-04 Main menu] -->|Scan QR code| B{Camera allowed?}
    B -->|no| C[SCR-05 Scanner: needs the camera, Open settings]
    C -->|allowed in settings, come back| D[SCR-05 Scanner camera view]
    C -->|back| A
    B -->|yes| D
    D -->|scans a code| E{A shared word list of this app?}
    E -->|no| F[SCR-05 Scanner: not a shared word list, stays open]
    F --> D
    E -->|yes| G[SCR-06 Opening shared list]
    G --> H[Open-page branches, see flow US-04 and US-08]
```

The learner opens the main menu and picks "Scan QR code". If the app may not use the camera, the scanner shows no picture, explains why it needs the camera and offers the phone's settings. Coming back after allowing it shows the camera (AC-07). A code that is not a shared word list of this app shows "This QR code is not a shared word list", and the scanner stays open for another try (AC-08). A shared page's code closes the scanner and goes to "Opening shared list…" (AC-06).

### Flow: US-04 and US-08 — Open the scanned page and add it

```mermaid
flowchart TD
    A[SCR-06 Opening shared list] --> W{Learning session running?}
    W -->|yes| X[SCR-14 waits until the learner leaves]
    X --> B
    W -->|no| B{Page answer}
    B -->|gone| C[SCR-06 This word list is gone]
    C -->|close| Z[back where the learner was]
    B -->|no internet| D[SCR-06 Cannot reach the page, Try again]
    D -->|Try again| A
    D -->|close| Z
    B -->|read| E{Already have it?}
    E -->|a clone of this page or own published collection, not in the bin| F[SCR-07 Already in your collections]
    F -->|Open it| H[SCR-09 Words screen, that collection current]
    F -->|Add another copy| G
    E -->|no| G[SCR-08 Add sheet: name, word count, folder root]
    G -->|pick a folder| G
    G -->|New folder, blank name| N[SCR-08 folder needs a name, previous choice kept]
    N --> G
    G -->|New folder with a name| G
    G -->|Add| I[SCR-09 Words screen, cloned collection current]
    I --> J[checks of the original page start, see flow US-07]
```

After a scan, "Opening shared list…" reads the page. A scan that arrives during a learning session waits until the learner leaves it. A gone page says "This word list is gone" and adds nothing. Without internet the step offers Try again (AC-12). If the learner already has a clone of this page, or published it from their own collection (outside the recycle bin), "Already in your collections" or "This is your own collection" offers Open it, which makes the most recently opened copy current, or Add another copy (AC-24). Otherwise the Add sheet shows the name (or "Vocabulary"), the word count and the folder choice set to the root (AC-09). The learner may pick a folder or make a new one in the root. A blank new-folder name is refused, and the earlier choice is kept (AC-10, AC-11). Add files the cloned collection, with everything the page has and no learning progress (AC-13, AC-14), makes it current and shows its words. Checking the original page starts from here.

### Flow: US-06 — Keep the link to the original page

```mermaid
flowchart TD
    A[SCR-09 Words screen, cloned collection] -->|open details| B[SCR-10 Collection details]
    B --> C{Original page still online?}
    C -->|yes| D[SCR-10 Copied from a shared page, link]
    D -->|tap the link| E[SCR-01 Original page in the browser]
    C -->|gone| F[SCR-10 Copied from a shared page, page is gone]
    A -->|share the clone| G[SCR-13 Share sheet]
    G -->|publish| H[SCR-01 a new shared page of the clone, original untouched]
```

The learner opens the cloned collection's details, from the Words screen or the Collections screen. They show "Copied from a shared page" with the page's link, and tapping it opens the original page in the browser (AC-16). Once the page is gone, the details say so (AC-22). Publishing the clone from the share sheet makes its own new shared page and never touches the original (AC-15).

### Flow: US-07 — Take the page's changes when I choose

```mermaid
flowchart TD
    A{Clone current and app in the foreground?} -->|no| P[no checks]
    P -->|app back to the foreground or clone made current| A
    A -->|yes| B[check the original page, about every 10 s]
    B --> C{Result}
    C -->|failed, not gone| R[no message, check again, longer wait after a refusal]
    R --> B
    C -->|gone| G[SCR-11 original page is gone, your copy stays, once]
    G --> S[checks stop for good, SCR-10 shows page is gone]
    C -->|no new change| M[fetch missing pictures, if any]
    M --> B
    C -->|new changes| L{Learning session running?}
    L -->|yes| LW[SCR-14 waits until the learner leaves]
    LW --> N
    L -->|no| N[SCR-11 Change snackbar with Update]
    N -->|dismiss| K[changes keep waiting, snackbar back on the next new change]
    K --> B
    N -->|Update| U[SCR-12 Update list, conflict lines unchecked]
    U -->|Take changes| T[checked lines applied, unchecked declined, progress kept]
    T --> V[SCR-09 Words screen with the clone updated]
    V --> B
```

While the cloned collection is current and the app is open, the app checks the original page about every 10 seconds. It checks right away when the app comes back to the foreground or the clone becomes current. There are no checks in the background, while another collection is current, or while the clone is in the recycle bin (AC-17). A failed check that is not "gone" shows nothing and just tries again, waiting longer after a refusal for too many checks (AC-21). A gone page gives one message that the copy stays, and checks stop for good (AC-22). A check with no new change still fetches pictures that never arrived (AC-27). New changes show the snackbar, after a running learning session ends, with the counts and Update (AC-18). Dismissing it keeps the changes waiting until the page changes again (AC-23). Update opens the list: one line per change with a checkbox. A line where the learner's own edit, deletion or study meets the page's change starts unchecked (AC-19, AC-20). Take changes applies the checked lines, keeps each word's progress and declines the rest, then shows the updated words.

### Flow: US-09 — Publish the whole collection

```mermaid
flowchart TD
    A[SCR-09 Words screen] -->|Share link| B[SCR-13 Share sheet, name, description and sentences are public]
    B -->|publish or republish| C[SCR-01 Shared page]
    C --> D[description under the title, tags, example sentence under each word, film origin, read-only]
    B -->|close| A
```

The learner opens the share sheet. It now says that the name, the description and the example sentences become public with the link (AC-26). Publishing or republishing opens the shared page with the description under the title, the tags, each word's example sentence under the word and a film word's origin, all read-only (AC-25). A page published before this feature shows none of them until it is republished.

### Not drawn

- **US-05 (get everything the page shows)** describes what gets copied, not how anyone moves between screens. Its outcomes are the end of flow US-04 and US-08 (AC-13, AC-14) and the picture fetch in flow US-07 (AC-27).

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | Flow US-01 → wide screen → SCR-02 | secondary case under the mobile-first posture |
| AC-02 | Flow US-01 → phone width → QR button → SCR-02 | |
| AC-03 | Flow US-01 → published before this feature | |
| AC-04 | Flow US-02 → app installed → SCR-06, browser fallback Open in the mobile app | |
| AC-05 | Flow US-02 → not installed → SCR-01 | |
| AC-06 | Flow US-03 → shared list → SCR-06 | |
| AC-07 | Flow US-03 → camera not allowed | |
| AC-08 | Flow US-03 → not a shared word list | |
| AC-09 | Flow US-04 and US-08 → SCR-08 → Add → SCR-09 | |
| AC-10 | Flow US-04 and US-08 → pick folder / New folder | |
| AC-11 | Flow US-04 and US-08 → blank folder name | |
| AC-12 | Flow US-04 and US-08 → gone / no internet | |
| AC-13 | Flow US-04 and US-08 → Add | content, not movement |
| AC-14 | Flow US-04 and US-08 → Add | content, not movement |
| AC-15 | Flow US-06 → share the clone → new page | |
| AC-16 | Flow US-06 → details link → browser | |
| AC-17 | Flow US-07 → foreground and current | |
| AC-18 | Flow US-07 → new changes → SCR-11 | |
| AC-19 | Flow US-07 → SCR-12 → Take changes | |
| AC-20 | Flow US-07 → conflict lines unchecked | |
| AC-21 | Flow US-07 → failed, not gone | |
| AC-22 | Flow US-07 → gone; Flow US-06 → page is gone | |
| AC-23 | Flow US-07 → dismiss | |
| AC-24 | Flow US-04 and US-08 → SCR-07 | |
| AC-25 | Flow US-09 → SCR-01 | |
| AC-26 | Flow US-09 → SCR-13 | |
| AC-28 | Flow US-02 → Open in the mobile app → SCR-06 | owner addition after design, 2026-11-29 |
| AC-29 | Flow US-02 → Open in the mobile app without the app → hint on SCR-01 | |
| AC-27 | Flow US-07 → fetch missing pictures | |
