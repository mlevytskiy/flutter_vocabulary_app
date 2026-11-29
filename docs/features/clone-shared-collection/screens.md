---
status: draft            # draft | approved
feature_size: "M"
tool: "code"
updated_at: "2026-11-29"
---

# Screens — clone-shared-collection

> The canonical **screen manifest** — every screen in every state — produced by `screens` (between
> `api` and `tasks`) and read by `tasks` (each `ui` task cites SCR ids + states), `implement`
> (builds the screen to the declared states) and `review` (the built screen must match this).
> Downstream stages reference **only this manifest** — never the raw Figma / `.pen` file.

## Source

- **Tool:** code. `docs/design-system.md` does not exist, so the default `code` mode is used. This is not a fallback from a missing MCP.
- **File:** inline wireframes below.
- **Component inventory (noted gap):** with no design-system canon, the inventory used here is what the repo already has:
  - **App:** the widgets in `lib/` (`AppDrawer` item `ListTile`, `showLinkOpeningDialog` (`lib/features/words/widgets/link_opening_dialog.dart`), `showNameDialog` with `NameDialogMode.newFolder` (`lib/features/collections/name_dialog.dart`), the collection details sheet layout with its pinned `FilledButton` bar (`lib/features/collections/collection_details_sheet.dart`), the share options sheet (`_showShareOptions`, `lib/features/words_table/words_table_screen.dart`), `PhotoNotAvailable` (`lib/features/words/photo_panel/photo_preview.dart`)), the Flutter Material primitives (`Scaffold`/`AppBar`, `ListTile`, `CheckboxListTile`, `RadioListTile`, `AlertDialog`, `TextButton`, `FilledButton`, `SnackBar` with `SnackBarAction`, `LinearProgressIndicator` are already used in `lib/`; `MaterialBanner` and `SnackBar.showCloseIcon` are first used here), and the scanner view of the approved scanner package (`MobileScanner`, `docs/approved-changes.md` 2026-11-29).
  - **Shared page:** the existing blocks of `vocab-photo-api/src/session/page.ts` (`header.title`, `p.actions` with `.btn`, `.photo-button`, the `<dialog>` with `.dialog-bar` used by the photo dialog, `.toasts`, the table rows, the gone page).
- **Approval:** the looks below are covered by `docs/approved-changes.md` § "Clone shared collection (owner Maksym, 2026-11-29)". Each screen was confirmed by the owner on 2026-11-29 (all accepted as proposed).

## Screens

### SCR-01 — Shared page (web)

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (phone width) | page loaded at phone width (AC-02, AC-28) | `header.title` (no QR); `p.actions`: `.btn` Download for AnkiDroid, `.btn learn` Learn, `.photo-button`, **QR `.btn`**, **Open in the mobile app `.btn`** | wireframe A |
| default (wide screen) | page loaded on a wide screen (AC-01) | `header.title` + `NEW: qr-code` small in the header corner (tap → SCR-02); `p.actions` without QR or Open-in-app buttons | wireframe B |
| with new fields | page published or republished after this feature (AC-25) | under `h1`: description text; tags as small labels; under each word row: the example sentence, and for a film word its origin (film, season, episode, time). All read-only | wireframe A |
| old page | published before this feature, not expired (AC-03) | same QR (button / header) as a new page; no description, tags, sentences or origins | wireframe A without the marked lines |
| no-app hint | "Open in the mobile app" tapped on a phone without the app (AC-29) | `.toasts`: "Open in the mobile app needs the app installed"; nothing else on the page changes | wireframe C |
| error (gone) | page expired or removed (contract `GET /s/{id}` → existing gone HTML) | existing gone page, unchanged | N/A: unchanged existing page |
| loading / empty | — | N/A: the page is drawn on the server; a page always has its rows or is gone | — |

```text
A — phone width (new fields marked *)
+----------------------------------+
| Phrasal verbs        12 · 29 Dec |
| Words from the film night      * |  description
| [film] [B2]                    * |  tags
| [Download for AnkiDroid] [Learn] |
| [Photo] [QR] [Open in the mobile |
|  app]                            |
|----------------------------------|
| give up      | здатися           |
|   "Never give up on it."       * |  sentence
|   Friends · S2 E5 · 12:40      * |  origin
| look up      | шукати            |
+----------------------------------+

B — wide screen
+------------------------------------------------------+
| Phrasal verbs   12 words · until 29 Dec      [▓▓QR▓] |
| Words from the film night                            |
| [Download for AnkiDroid] [Learn] [Photos]            |
| ...table...                                          |
+------------------------------------------------------+

C — no app (toast at the bottom, page unchanged)
|            ...page...            |
|  +----------------------------+  |
|  | Open in the mobile app     |  |
|  | needs the app installed    |  |
|  +----------------------------+  |
```

### SCR-02 — Large QR view (web)

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (open) | tap on the QR button or the header QR (AC-01, AC-02) | `<dialog>` as the photo dialog, `.dialog-bar` with the close button; `NEW: qr-code` large; closes on close, Escape or a tap outside | wireframe below |
| loading / empty / error | — | N/A: the QR is inline SVG already in the page (ADR-0006), nothing is fetched | — |

```text
+----------------------------------+
|                              [x] |
|      +--------------------+      |
|      | ▓▓  ▓ ▓▓▓  ▓▓ ▓ ▓▓ |      |
|      | ▓ ▓▓  ▓  ▓ ▓▓  ▓ ▓ |      |
|      | ▓▓ ▓▓▓  ▓  ▓▓▓▓  ▓ |      |
|      +--------------------+      |
|    Scan with the phone camera    |
+----------------------------------+
 tap outside / Escape = close
```

### SCR-03 — Phone camera app (outside the app)

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | the learner points the phone's camera at the QR (AC-04, AC-05) | N/A: the phone's own camera app; nothing is drawn by this feature. It leads to SCR-06 (app installed and link verified) or SCR-01 in the browser | — |
| loading / empty / error | — | N/A: the phone's own camera app, outside this feature | — |

### SCR-04 — Main menu

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | drawer open (AC-06) | `AppDrawer` item `ListTile`: icon `qr_code_scanner`, "Scan QR code", next to Collections, Words, App settings, Learning progress; tap → SCR-05 | wireframe below |
| loading / empty / error | — | N/A: a static menu item | — |

```text
| Меню                     |
| [grid]  Collections      |
| [list]  Words            |
| [qr]    Scan QR code     |  new
| [gear]  App settings     |
| [chart] Learning progress|
```

### SCR-05 — QR scanner page

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (camera) | camera allowed (AC-06) | `Scaffold` + `AppBar` "Scan QR code" with back; `MobileScanner` view; hint text "Point the camera at a shared page's QR code" | wireframe A |
| no permission | camera refused (AC-07) | no camera view; `Icon` `no_photography_outlined`, text "Scanning needs the camera. Allow it in the phone's settings.", `FilledButton` "Open settings"; coming back with permission → default | wireframe B |
| error (not ours) | a code that is not a shared page link of this app (AC-08) | camera stays; `MaterialBanner` over the view: "This QR code is not a shared word list"; nothing is added or opened; the next scan clears it | wireframe C |
| success (scanned) | a shared page link (AC-06) | the page closes → SCR-06 | — |
| loading | camera starting | the `MobileScanner` view's own blank start | — |
| empty | — | N/A: the camera view has no list | — |

```text
A — camera              B — no permission        C — not ours
+------------------+    +------------------+     +------------------+
|< Scan QR code    |    |< Scan QR code    |     |< Scan QR code    |
| +--------------+ |    |                  |     | This QR code is  |
| |              | |    |   [no camera]    |     | not a shared     |
| |    [ □ ]     | |    | Scanning needs   |     | word list        |
| |              | |    | the camera. Allow|     | +--------------+ |
| +--------------+ |    | it in the phone's|     | |    [ □ ]     | |
| Point the camera |    | settings.        |     | +--------------+ |
| at a shared      |    | [Open settings]  |     | Point the camera |
| page's QR code   |    |                  |     | ...              |
+------------------+    +------------------+     +------------------+
```

### SCR-06 — Opening shared list…

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| loading | a pending scan, page being read (F2, F3) | `showLinkOpeningDialog` look: title "Opening shared list…", indeterminate `LinearProgressIndicator`, `TextButton` Cancel; the barrier does not close it | wireframe A |
| error (gone) | contract `GET /s/{id}/changes` → `404 gone` (AC-12, F3 "page gone") | `AlertDialog` "This word list is gone", `TextButton` Close; nothing added | wireframe B |
| error (offline) | no answer, or any other failure (AC-12, F3 "no internet or any other failure") | `AlertDialog` "Can't reach the shared page — check the internet", `TextButton` Close, `TextButton` Try again (→ loading) | wireframe C |
| held | a learning session is running (F2, SCR-14) | nothing shown; the dialog opens after the learner leaves the session | — |
| success | page read | closes → SCR-07 (already have it) or SCR-08 | — |
| empty | — | N/A: a page that was read always leads to SCR-07 or SCR-08 | — |

```text
A — loading               B — gone                  C — offline
+--------------------+    +--------------------+    +--------------------+
| Opening shared     |    | This word list is  |    | Can't reach the    |
| list…              |    | gone               |    | shared page —      |
| ▓▓▓▓▓░░░░░░░░░░░░  |    |                    |    | check the internet |
|           [Cancel] |    |            [Close] |    | [Close] [Try again]|
+--------------------+    +--------------------+    +--------------------+
```

### SCR-07 — Already in your collections

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (clone) | a clone of this page exists outside the bin (AC-24) | modal bottom sheet in `SafeArea` like the share options sheet: title "Already in your collections", the copy's name · N words; `ListTile` `folder_open` "Open it" (makes the most recently opened copy current → SCR-09); `ListTile` `add` "Add another copy" (→ SCR-08) | wireframe below |
| default (own) | the learner published this page from their own collection, not in the bin (AC-24) | same sheet, title "This is your own collection" | wireframe below |
| loading / error | — | N/A: the page was read in SCR-06; the match is a local lookup | — |
| empty | — | N/A: the sheet only opens when a match exists | — |

```text
+----------------------------------+
| Already in your collections      |   own: "This is your own collection"
| Phrasal verbs · 12 words         |
|----------------------------------|
| [folder_open] Open it            |
| [add]         Add another copy   |
+----------------------------------+
```

### SCR-08 — Add to my collections sheet

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | page read, no match, or Add another copy (AC-09) | modal bottom sheet in the collection details sheet's layout: header "Add to my collections"; the page's name (or "Vocabulary" when the title is `null`); "N words"; `ListTile` `folder` "Folder", subtitle "Collections (top level)", `chevron_right`; `ListTile` `create_new_folder` "New folder"; pinned `FilledButton` "Add" bar | wireframe A |
| folder picked | tap Folder → a folder list (AC-10) | `RadioListTile` per folder, the top level first and selected by default; the pick shows as the Folder subtitle | wireframe B |
| new folder | tap New folder, a name entered (AC-10) | `showNameDialog(NameDialogMode.newFolder)`; the name shows as the Folder subtitle, marked "new"; the folder is made in the top level on Add | wireframe A with "Films (new)" |
| validation (blank name) | New folder with a blank name (AC-11) | `NameDialog`'s own error text (`nameProblemMessage`), the folder is not made; Cancel keeps the earlier choice and Add stays possible | — (existing NameDialog) |
| adding | Add tapped | `FilledButton` disabled while the clone is created | — |
| success | stored | the sheet closes → SCR-09 with the clone current | — |
| error | — | N/A: Add is a local transaction; the page was already read (F3, F4); missing pictures are handled on SCR-09 (AC-27) | — |
| empty | — | N/A: a page with no word rows still opens the sheet with "0 words" | — |

```text
A — default                         B — folder list
+----------------------------------+  +----------------------------------+
| Add to my collections            |  | Folder                           |
| Phrasal verbs                    |  | (•) Collections (top level)      |
| 12 words                         |  | ( ) Films                        |
|----------------------------------|  | ( ) Work                         |
| [folder] Folder                  |  +----------------------------------+
|          Collections (top level)>|
| [create_new_folder] New folder   |
|----------------------------------|
| [              Add             ] |
+----------------------------------+
```

### SCR-09 — Words screen (main screen)

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | after Add or Open it, the clone is current (AC-09, AC-24) | existing Words screen, no new visuals | N/A: existing screen |
| missing picture | a photo or scene picture has not arrived (AC-27) | existing `PhotoNotAvailable` in its place until a check fetches it | N/A: existing widget |
| updated | after Take changes (F7) | existing Words screen with the clone's updated words | N/A: existing screen |
| loading / empty / error | — | N/A: existing states of the Words screen, unchanged | — |

### SCR-10 — Collection details sheet

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (clone) | details of a cloned collection (AC-16) | existing sheet; one more `ListTile` under "Learning progress": `link` icon, "Copied from a shared page", subtitle the page link, trailing `open_in_new`; tap opens the original page in the browser | wireframe below |
| gone | the page is marked gone (AC-22) | same `ListTile` with `link_off`, subtitle "The page is gone", not tappable | wireframe below |
| not a clone | any other collection | no row; the sheet is unchanged | — |
| loading / empty / error | — | N/A: the row reads stored fields of the collection | — |

```text
| [insights] Learning progress       > |
| [link] Copied from a shared page     |
|        vocab…/s/ab12cd   [open_in_new]|

gone:
| [link_off] Copied from a shared page |
|            The page is gone          |
```

### SCR-11 — Change snackbar

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (changes) | a check finds a change line not told about yet (AC-18, AC-23) | `SnackBar` on the app's root `ScaffoldMessenger`, over any screen: "2 added · 1 changed · 1 deleted" (zero counts left out), "· details changed" when the name, description or tags changed ("Details changed" alone when only they did); `SnackBarAction` "Update" (→ SCR-12); `showCloseIcon`; no time-out | wireframe A |
| dismissed | close icon or swipe (AC-23) | hidden; the changes keep waiting; it comes back only with a new change line | — |
| gone | a check answers gone (AC-22) | `SnackBar` once: "The original page is gone. Your copy stays.", close icon, no action | wireframe B |
| held | a learning session is running (AC-18, SCR-14) | nothing shown; it shows after the learner leaves the session | — |
| error | a check fails for any other reason (AC-21) | N/A: no message by design (AC-21) | — |
| empty | no new change (AC-23) | N/A: no snackbar | — |

```text
A — changes
+----------------------------------------+
| 2 added · 1 changed · 1 deleted ·      |
| details changed        [UPDATE]   [x]  |
+----------------------------------------+

B — gone (once)
+----------------------------------------+
| The original page is gone. Your copy   |
| stays.                            [x]  |
+----------------------------------------+
```

### SCR-12 — Changes from the shared page (Update list)

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | Update tapped (AC-19) | full page (typed route): `Scaffold` + `AppBar` "Changes from the shared page" with back; section headers Added / Changed / Deleted / Collection details; one `CheckboxListTile` per line: added = word — translation; changed = word · field, old → new; deleted = the word struck through; collection details = "Name / Description / Tags changed" with old → new; pinned `FilledButton` "Take changes" bar as on the details sheet | wireframe below |
| conflict lines | the learner edited, deleted or studied the word and the page changed or deleted it (AC-20) | the same `CheckboxListTile`, unchecked, with a second line: "You edited it — yours: … · page: …", "You edited it, the page deleted it", "You studied it, the page deleted it", "You deleted it — bring it back?" | wireframe below |
| applying | Take changes tapped | `FilledButton` disabled while the update is stored | — |
| success | stored (F7) | closes → SCR-09 with the updated clone; unchecked lines are declined | — |
| empty | the page changed back before Update, so no line is left (F6 updates the page as last read; F7 precondition) | text "No changes waiting"; Take changes disabled | — |
| error (clone erased) | the clone was erased meanwhile (F7 "clone was erased") | the write is dropped and logged; back to the Collections screen | — |
| back | back without Take changes | the changes keep waiting (same as dismissing SCR-11) | — |
| validation | — | N/A: any set of checked lines is valid; none checked declines them all | — |

```text
+----------------------------------+
|< Changes from the shared page    |
| ADDED                            |
| [x] carry on — продовжувати      |
| CHANGED                          |
| [x] give up · translation        |
|     здаватися → кидати           |
| [ ] look up · definition         |
|     You edited it — yours: …     |
|     · page: …                    |
| DELETED                          |
| [ ] p̶u̶t̶ ̶o̶f̶f̶                       |
|     You studied it, the page     |
|     deleted it                   |
| COLLECTION DETAILS               |
| [x] Description changed          |
|----------------------------------|
| [          Take changes        ] |
+----------------------------------+
```

### SCR-13 — Share sheet

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | Share opened (AC-26) | existing share options sheet; only the text of the public-name `ListTile` (`label_outline`, `publicNameWarning` in `lib/features/words_table/safe_file_name.dart`) changes to say the name, the description and the example sentences become public with the link | wireframe below |
| clone | sharing a cloned collection (AC-15) | same sheet; Share link makes a new page | N/A: no visual difference |
| error | publish fails | existing "Could not publish the link" snackbar, unchanged | N/A: existing |
| loading / empty | — | N/A: existing states (publishing spinner, "No words to share"), unchanged | — |

```text
| [file]  Share file                   |
| [link]  Share link                   |
| [label] The collection's name,       |
|         "Phrasal verbs", its         |
|         description and the example  |
|         sentences are visible to     |
|         anyone with the link.        |
```

### SCR-14 — Learning session

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | a scan or a snackbar arrives during a session (F2, F6) | N/A: existing screen, nothing drawn; the waiting SCR-06 or SCR-11 shows after the learner leaves | — |
| loading / empty / error | — | N/A: existing session states, unchanged | — |

## New components

| Component | Why no existing primitive fits | Registered in design-system |
|---|---|---|
| `qr-code` (shared page) | The page has no QR block. It is inline SVG drawn on the server (ADR-0006), small in the header on a wide screen and large in the SCR-02 dialog | pending (no `docs/design-system.md` yet) |
