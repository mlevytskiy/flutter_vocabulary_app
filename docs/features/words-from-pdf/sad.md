---
status: Draft
owner: "Maksym (learner, app owner); decisions confirmed by an owner proxy (Opus 5.5), 2026-11-20"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-11-20"
feature_size: "M"
target_surfaces: [mobile-app, backend-service]  # decided in §4 (ADR-0001) — read (never re-derived) by api/sequences/tasks/plan-tests/review
---

# Software Architecture Document — words-from-pdf

## 1. Introduction and goals

**Intent.** Let the learner turn a PDF on the phone into a reviewed word list in a collection (spec §2). A fourth speed-dial item, "From PDF", opens the phone's file chooser; the app opens the chosen PDF on the phone, shows a settings dialog first (maximum, level, page range and the Rules — the full word-picking prompt, editable, ≤ 800 characters), then the highlight view, the PDF full screen, where the learner taps and drags highlights and taps Get words. The app sends only text — the chosen pages' text and the highlights with their sentences — to a new Worker route, which asks the photo import's AI model to translate the highlights and add up to the maximum more words from that text, and checks the reply before answering. The words open in the existing results dialog; Done adds them to the collection the import started in under a PDF source whose tile shows a picture of the first page. Reading scanned pages, password-protected files, editing the PDF and keeping the PDF in the app stay out (spec §3).

**Top-3 quality goals (full scenarios in §10):**

1. **The list obeys the learner** — every highlight, then only words from the chosen pages that are new to the collection, never over the maximum (AC-06, AC-08, AC-09, AC-12b, AC-14, AC-21, AC-26).
2. **A bounded AI cost surface despite a free-text field** — only the learner's app, bounded text and rules, a fixed model, a reply that can only be a checked word list, a per-address and per-day allowance (AC-14, AC-15, AC-16, spec §6.1).
3. **Nothing is lost, nothing is partial** — highlights stay between the settings dialog and the highlight view during one import and are never saved on the phone (owner, 2026-11-20); a result is the whole list or a plain message (AC-17, AC-18, AC-24).

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| learner | Opens a PDF, highlights, sets rules and the maximum, reviews and keeps words | No |
| partner | Sees PDF words on the shared page as ordinary words; never sees the PDF, its text or its file name (AC-15, AC-22) | No |
| Tech Lead (Maksym) | SAD approval | Yes |
| Security Lead (Maksym) | Review of the new AI route taking free text (spec §6.1 "Security review: Required") | Yes |

## 2. Constraints

- **Repo rules (CLAUDE.md):** typed routes only, services from `lib/core/providers.dart`, screen data in `@riverpod` notifiers, no visual change outside an approval in `docs/approved-changes.md`, a new colour as an `AppDecor` slot set in every theme, code moved by cut-and-paste.
- **Packages (rule 5):** exactly one new package, `pdfrx`, approved by the owner on 2026-11-20 and pinned at 2.11.0 (ADR-0002), recorded in `docs/approved-changes.md` Rule 5 with this design. No OCR, no other PDF library. The PDF file is picked with the existing `file_selector`.
- **Models (rule 5):** `SourceKind.pdf` (approved by the owner, appended last because `SourceKind` is stored by its ordinal) and `SourceType.pdf` for the rows' origin (stored by name). No other new model.
- **Toolchain:** Flutter 3.47.8 / Dart 3.13 (toolchain-upgrade). pdfrx 3.x needs Flutter 3.50, so the 2.x line is used.
- **Worker:** Cloudflare Worker `vocab-photo-api`, secret-gated routes, D1 for counters, Node test runner (`npm test`).
- **Secrets:** `lib/config/vocab_api_config.dart` as today.

## 3. Context and scope

```mermaid
C4Context
    title words-from-pdf — system context
    Person(learner, "learner", "Collects words on the phone")
    Person(partner, "partner", "Opens a shared link")
    System(app, "Vocabulary app", "Flutter app on the learner's phone")
    System(worker, "vocab-photo-api", "Cloudflare Worker: AI word picking, shared pages")
    System_Ext(anthropic, "Anthropic API", "Claude model that picks and translates words")
    System_Ext(files, "Phone files", "PDFs on the phone, reached through the system file chooser")
    Rel(learner, app, "Highlights, sets rules, reviews words")
    Rel(app, files, "Reads the chosen PDF")
    Rel(app, worker, "Sends page text, highlights, rules; gets a word list")
    Rel(worker, anthropic, "One model call per import")
    Rel(partner, worker, "Opens the shared page: words only")
```

The learner works only in the app. The app reads the PDF from the phone's files and sends text, never the file, to the Worker; the Worker makes one model call to Anthropic and answers with a word list. The partner reaches only the shared page, which shows the words like any other and has no PDF import. Out of scope: the shared page itself (unchanged), text recognition, any other AI provider.

## 4. Solution strategy

- **Target surfaces: `mobile-app` + `backend-service`** (ADR-0001) — the dialog, highlighting and text reading on the phone; the bounded, checked word picking on the Worker, like subtitles.
- **UI architecture (mobile-app):** the existing Flutter app; no new route — the settings dialog is an `AlertDialog` like the subtitle import dialog and the highlight view a full-screen `showDialog` (ux-flows Platform decisions). Layout variant chosen on the screens board (spec §8).
- **Reading the PDF on the phone with pdfrx 2.11.0, pinned** (ADR-0002): open, check password/text layer, render pages in its viewer, read structured text with character boxes.
- **Own highlight gestures on top of the viewer** (ADR-0003): tap and long-press-drag are hit-tested against each page's character boxes and drawn in a page overlay; pdfrx's own text selection stays off.
- **Text, not the file, goes to the Worker** (ADR-0004): the app extracts and cleans the chosen pages' text (hyphen breaks, ligatures), enforces 50 pages / 150 000 characters, and sends it with the highlights and their sentences.
- **A new route `/pdf/words` with a checked reply** (ADR-0005): the learner's Rules (the editable picking prompt, ≤ 800 characters) go into a fenced block inside a fixed frame that adds the level, the maximum, the answer format and the highlight rule; the Worker parses a strict word list, keeps every highlight, drops AI words not found (or found in another form) in the text or already in the collection, trims to the maximum, and answers all or nothing.
- **Allowance in D1 like subtitles, counted apart** (ADR-0006).
- **The PDF source and its picture** (ADR-0007): `SourceKind.pdf`, a first-page JPEG kept by `SourcePhotoStore`, never published.
- **Prefs on the phone** (ADR-0008, superseded in part 2026-11-20): the PDF prefs in `shared_preferences`; highlights only in memory for the current import.

## 5. Building block view

```mermaid
C4Container
    title words-from-pdf — containers
    Person(learner, "learner")
    System_Boundary(phone, "Learner's phone") {
        Container(app, "Vocabulary app", "Flutter", "Words screen, settings dialog, highlight view, results dialog, sources")
        ContainerDb(prefs, "Preferences", "shared_preferences", "PDF prefs")
        ContainerDb(isar, "Collections", "Isar", "Collections with PDF sources and rows")
        ContainerDb(pics, "Source pictures", "files", "source_photos/ JPEGs incl. PDF first pages")
    }
    System_Boundary(cf, "Cloudflare") {
        Container(worker, "vocab-photo-api", "Worker, TypeScript", "PDF word route, prompt, reply check")
        ContainerDb(d1, "D1", "SQLite", "PDF import allowance counters")
    }
    System_Ext(anthropic, "Anthropic API")
    Rel(learner, app, "Uses")
    Rel(app, prefs, "Reads/writes")
    Rel(app, isar, "Adds rows and the PDF source")
    Rel(app, pics, "Keeps the first-page picture")
    Rel(app, worker, "Page text, highlights, rules")
    Rel(worker, d1, "Takes one import unit")
    Rel(worker, anthropic, "One model call")
```

On the phone the app reads and writes the PDF prefs and highlights in preferences, adds rows and the PDF source to the collection store, and keeps the first-page picture in the source pictures folder. On Cloudflare the Worker takes one unit from the D1 allowance, then calls Anthropic once.

**App building blocks (new unless marked):**

| Block | Responsibility |
|---|---|
| `features/words/pdf_import_flow.dart` | `runPdfImport`: pick file → open/check → settings dialog → highlight view → progress → results → Done (mirrors `runSubtitleImport`) |
| `features/words/widgets/pdf_settings_dialog.dart` | SCR-03: maximum, level, pages, Rules with counter and Reset to default, note, Next |
| `features/words/widgets/pdf_highlight_view.dart` (+ parts) | SCR-07: full-screen viewer, highlight overlay, counter, message line, Back, Get words |
| `core/pdf/pdf_default_rules.dart` | the default Rules text (spec AC-10) |
| `core/pdf/pdf_document_reader.dart` | wraps pdfrx: open bytes, password/damaged/no-text checks, page count, structured text per page, first-page JPEG |
| `core/pdf/pdf_text_rules.dart` | pure: hyphen/ligature cleaning, word/phrase at a char index, 6-word trim, sentence around a place, page-range text and the 150 000 bound |
| `core/pdf/pdf_highlights.dart` | pure model of highlight entries (one entry per text, places, tap/drag rules AC-25) + JSON |
| `core/services/pdf_words_service.dart` | calls the Worker route; maps errors to messages |
| `core/providers.dart` (changed) | `pdfWordsServiceProvider`, `pdfImportPrefsProvider` |
| `core/models/session_source.dart`, `word_origin.dart` (changed) | `SourceKind.pdf`, `SourceType.pdf` |
| `words_notifier.dart` (changed) | `upsertPdfSource(name, picture)` like `upsertSubtitlesSource` for the current collection, and `addWordsTo(..., pdf: (name, picture))` for the collection the import started in when it is no longer current (AC-20), both reusing a PDF source of the same name (ADR-0007) |
| `widgets/words_speed_dial.dart`, `words_screen.dart` (changed) | the "From PDF" item and its callback |
| `widgets/vocab_result_dialog.dart` (changed) | `showPdfResultDialog`: highlights first, "already in the collection" mark |
| photo panel, Notes, collections badges, publish, origin rules (changed) | the `pdf` case in every `SourceKind` switch; `pdf` not in `publishedSourceKinds` |
| `core/theme` (changed) | `AppDecor.dialPdf` slot in every theme |

**Worker building blocks:** `src/pdf/routes.ts` (route, bounds, allowance, model call), `src/pdf/prompt.ts` (prompt + strict parse), `src/pdf/check.ts` (keep highlights, appears-in-text with simple form matching, collection dedupe, maximum), `src/pdf/allowance.ts`, migration `0011_pdf_import_allowance.sql`.

## 6. Runtime view

```mermaid
sequenceDiagram
    actor L as learner
    participant A as App
    participant W as Worker
    participant D as D1
    participant M as Anthropic
    L->>A: + then From PDF, choose file
    A->>A: open PDF, check size, password, text
    alt file unusable
        A-->>L: message on Words screen
    else usable
        A-->>L: settings dialog, then highlight view with saved prefs and highlights
        L->>A: highlight, set rules, maximum, pages; Get words
        A->>A: clean text, check bounds, save prefs
        A->>W: page text, highlights with sentences, rules, level, maximum, collection words
        W->>W: check secret and bounds
        W->>D: take one import unit
        alt refused
            W-->>A: too many imports
            A-->>L: message, highlights kept
        else taken
            W->>M: one prompt
            M-->>W: word list
            W->>W: parse, keep highlights, drop failing words, trim
            alt incomplete or timed out
                W-->>A: words not picked
                A-->>L: message, highlights kept
            else complete
                W-->>A: words with translation, definition, context
                A-->>L: results dialog
                L->>A: Done
                A->>A: add rows and PDF source to the start collection, clear highlights
            end
        end
    end
```

**Cancel during picking (AC-24, §8):**

```mermaid
sequenceDiagram
    actor L as learner
    participant A as App
    participant W as Worker
    L->>A: Get words
    A->>W: page text, highlights, rules
    L->>A: Cancel or back in the progress dialog
    A-->>L: Words screen, collection unchanged, highlights kept
    W-->>A: word list arrives later
    A->>A: reply ignored, allowance unit stays counted
```

**Late result (AC-20, §8):**

```mermaid
sequenceDiagram
    actor L as learner
    participant A as App
    participant N as WordsNotifier
    L->>A: Done in the results dialog
    A->>N: is the start collection still current?
    alt current
        N->>N: upsertPdfSource, add rows
    else another collection is current
        N->>N: addWordsTo start collection with the PDF source
    else start collection erased
        N-->>A: nothing written, logged
    end
    A->>A: clear the file's highlights when words were added
```

## 7. Deployment view

- **App:** a new pinned dependency `pdfrx: 2.11.0`; PDFium comes with it (native assets on Android, an XCFramework through CocoaPods/SwiftPM on iOS/macOS). Check the iOS deployment target (pdfrx needs iOS 13+/15+ by version) and the Android build after `flutter pub get`.
- **Worker:** the new route ships with the Worker; migration `0011` is applied to D1 before deploy. **Deploy the Worker before the app.**
- No new secret, binding or environment variable.

## 8. Crosscutting concepts

- **All-or-nothing results:** the Worker answers either a full checked list or an error code; the app never shows a partial list (AC-17).
- **Late results:** Done uses the collection the import started in through `addWordsTo` (collections-screen ADR-0006); an erased collection gets nothing (AC-20).
- **Text normalisation in one place:** `pdf_text_rules.dart` cleans hyphen breaks and ligatures for highlights and sent text alike (AC-05); the Worker uses the same lower-case, trimmed comparison as subtitles for "already in the collection" (AC-26); "another form" is checked through the exact form the model reports seeing in the text, with a suffix rule as fallback (ADR-0005, owner proxy E5).
- **Errors:** Worker error codes → fixed app messages in `PdfImportMessages`, as `SubtitleImportMessages`.
- **Privacy:** the PDF file is never copied into the app; only the first-page JPEG (≤ 300 KB) is kept; text is sent once and not stored or logged by the Worker (log lines carry counts only).
- **Theming:** one new `AppDecor.dialPdf` slot set in all five themes (`appThemes`).
- **Timeouts:** `PdfWordsService` gives up 120 s after Get words (AC-17); the Worker aborts the model call and answers by 110 s.
- **Cancel (AC-24):** cancel or back in the progress dialog abandons the request; a reply arriving later is ignored; the allowance unit stays counted (clarify C8); the import's highlights are gone.
- **In-collection highlights (AC-21, AC-09):** the app sends `collectionWords`; the Worker marks each highlight found there `inCollection: true`, leaves it out of the maximum, and the results dialog shows the mark and Done skips it. The app's Get-words gate counts only highlights not in the collection.
- **No English text (AC-13):** decided by the model on the Worker — the prompt asks for `{"no_english": true}` when the chosen pages hold no English running text; the Worker answers `no_english_text`, mapped to "No English text found on these pages". It uses an allowance unit like any Get words (clarify C8).

## 9. Architecture decisions

| ADR | Title | Status |
|---|---|---|
| [0001](./adr/0001-change-the-app-and-the-worker-as-two-surfaces.md) | Change the app and the Worker as two surfaces | Accepted |
| [0002](./adr/0002-read-pdfs-on-the-phone-with-pdfrx-2-11-0-pinned.md) | Read PDFs on the phone with pdfrx 2.11.0 pinned | Accepted |
| [0003](./adr/0003-hit-test-taps-and-drags-against-page-character-boxes.md) | Hit-test taps and drags against page character boxes | Accepted |
| [0004](./adr/0004-send-cleaned-page-text-not-the-pdf-file.md) | Send cleaned page text, not the PDF file | Accepted |
| [0005](./adr/0005-check-the-model-reply-on-the-worker-before-answering.md) | Check the model reply on the Worker before answering | Accepted |
| [0006](./adr/0006-count-pdf-imports-in-d1-apart-from-subtitles.md) | Count PDF imports in D1 apart from subtitles | Accepted |
| [0007](./adr/0007-keep-a-first-page-jpeg-as-the-pdf-source-picture.md) | Keep a first-page JPEG as the PDF source picture | Accepted |
| [0008](./adr/0008-keep-highlights-per-file-name-and-size-in-shared-preferences.md) | Keep highlights per file name and size in shared_preferences | Accepted (superseded in part 2026-11-20: highlights are no longer stored) |

## 10. Quality requirements

| ID | Scenario | When / Then | How verified |
|---|---|---|---|
| QG-1 | List obeys the learner | When the model returns 30 words for maximum 20 with 5 highlights, 1 of them already in the collection, and some AI words not in the text / Then the answer holds the 5 highlights first (the in-collection one marked and not counted) and 16 AI words, none failing the text or collection check | Worker unit tests on `check.ts` |
| QG-1b | "0 partial lists shown" (spec §6) | When the reply is cut off, a highlight is missing or untranslated / Then words-not-picked, no list | Worker check tests + app flow test |
| QG-1c | "p95 ≤ 45 s" (spec §6, 50 pages, maximum 20) | 5 test PDFs on the phone | device pass |
| QG-1d | "Largest file accepted 50 MB" (spec §6) | When the file is 50 MB / 50 MB + 1 byte / Then the dialog opens / the AC-13 message names 50 MB | app unit test on the size check |
| QG-2 | "Maximum and highlights respected: 100% of imports" (spec §6) | When any import completes / Then list ≤ maximum and every highlight present | Worker check + app widget test |
| QG-3 | Allowance "≤ 10 PDF imports per 10 minutes per address; ≤ 20 per UTC day across all addresses" (spec §6) | When the 11th / 21st import arrives / Then refused before the model call | Worker allowance tests |
| QG-4 | Rules can't make a general AI | When rules ask for an essay / Then the reply parses only as a word list or the import fails as incomplete | Worker prompt/parse tests |
| QG-5 | Text bound "at most 50 pages and exactly 150 000 characters" (spec §6) | When the chosen pages hold 150 000 / 150 001 characters / Then Get words on / off; the Worker also refuses over-bound bodies | app unit test on `pdf_text_rules`, Worker bounds test |
| QG-6 | "the app gives up at 120 s and the service answers by 110 s" (spec §6) | When the model is slow / Then the Worker answers words-not-picked by 110 s | Worker timeout test with a stub; app service test: the request is abandoned at 120 s from Get words |
| QG-7 | "first page shown ≤ 2 s", "highlighted ≤ 100 ms after the tap" (spec §6) | 50-page 5 MB PDF on the owner's phone | device pass |
| QG-8 | "Kept tile picture ≤ 300 KB per PDF source" (spec §6) | When a source is kept / Then the JPEG ≤ 300 KB | app unit test |

## 11. Risks and technical debt

| Risk | Severity | Mitigation / owner |
|---|---|---|
| pdfrx's character boxes and viewer coordinates differ from what ADR-0003 assumes (unverified API details) | High | first task is a spike test on a sample PDF; fall back to pdfrx text selection for phrases — Tech Lead, before the dialog task |
| PDFium build on iOS/Android fails with the current toolchain | Medium | add the package first and build both platforms in task 1 — Tech Lead |
| "Another form" matching relies on the model's reported `seen` form, suffix rule as fallback | Low | an AI word dropped wrongly only shortens the list; logged as a count |
| Free-text rules remain an injection surface | Medium | ADR-0005 checks + allowance; Security Lead review before release |
| A highlight's sentence outside the range adds unbounded text | Low | each sentence capped at 300 characters, at most 100 highlights |

## 12. Glossary

Canonical terms in [CONTEXT.md](../../../CONTEXT.md): learner, partner, collection, current collection, highlight, translation, word row, origin tag. Feature terms: **settings dialog** — SCR-03; **highlight view** — the full-screen PDF of SCR-07; **chosen pages** — the page range the learner set; **AI word** — a word the model added beyond the highlights.
