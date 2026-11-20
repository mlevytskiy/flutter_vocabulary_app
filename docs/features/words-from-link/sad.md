---
status: Draft
owner: "Maksym (learner, app owner); decisions confirmed by an owner proxy (Opus 5.5), 2026-11-20"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-11-20"
feature_size: "M"
target_surfaces: [mobile-app]  # ADR-0001: the Worker is reused unchanged
---

# Software Architecture Document — words-from-link

## 1. Introduction and goals

**Intent.** From one pasted link, reach the existing PDF import (Google files, PDFs on the web) or a new text highlight view for any other page, with every link either working or ending in a plain message before the AI allowance is used, and with the link staying on the phone (spec §2).

**Quality goals:** (1) safe fetching — only public addresses, checked hop by hop, capped downloads (AC-05, AC-07); (2) the right strategy from what the address sends (AC-02, AC-03, AC-17); (3) readable, honest text — visible main text only, walls recognised (AC-08, AC-09).

| Role | Interest | Sign-off |
|---|---|---|
| learner | pastes links, highlights, keeps words | No |
| partner | sees words only (AC-12) | No |
| Tech Lead / Security Lead (Maksym) | SAD + fetching safety review | Yes |

## 2. Constraints

CLAUDE.md rules (typed routes, providers, notifier state, approved looks only, no new packages: `http`, `webview_flutter`, `url_launcher`, `pdfrx` are already approved); `SourceKind.link` / `SourceType.link` appended (owner proxy approval, to be recorded in `docs/approved-changes.md`); Flutter 3.47.8; the Worker unchanged (ADR-0001).

## 3. Context and scope

```mermaid
C4Context
    title words-from-link — context
    Person(learner, "learner")
    System(app, "Vocabulary app", "Flutter app on the phone")
    System_Ext(web, "Web sites and Google", "Pages, PDFs, Google exports")
    System(worker, "vocab-photo-api", "POST /pdf/words, unchanged")
    System_Ext(ai, "Anthropic API")
    Rel(learner, app, "Pastes a link, highlights")
    Rel(app, web, "Downloads or loads the link, on the phone")
    Rel(app, worker, "Chosen text, highlights, Rules")
    Rel(worker, ai, "One model call")
```

The app fetches the link itself from the web or Google; only the chosen text goes to the Worker, which calls the AI as for a PDF.

## 4. Solution strategy

- Target surface: `mobile-app` only (ADR-0001). UI: dialogs over the Words screen, no route.
- Probe first with a checked `http` download (ADR-0002); Google links rewritten to export addresses (ADR-0003); a PDF continues in `runPdfImport` from its settings dialog; HTML is loaded in a hidden WebView and read by an injected script (ADR-0004); main-frame navigations checked, sub-loads accepted (ADR-0005).
- Link sources keyed by cleaned address in `url` (ADR-0006); settings shared with PDF (ADR-0007).

## 5. Building block view

```mermaid
C4Container
    title words-from-link — containers
    Person(learner, "learner")
    System_Boundary(phone, "Phone") {
        Container(app, "Vocabulary app", "Flutter", "link dialog, fetcher, page reader, text view, PDF import")
        ContainerDb(isar, "Collections", "Isar", "web-page and PDF sources")
    }
    System_Ext(web, "Web / Google")
    System_Ext(worker, "vocab-photo-api", "unchanged")
    Rel(learner, app, "Uses")
    Rel(app, web, "HTTP probe, hidden WebView")
    Rel(app, isar, "Adds rows and the source")
    Rel(app, worker, "Text + highlights")
```

| Block | Responsibility |
|---|---|
| `core/link/link_rules.dart` | pure: public-address check, Google rewrite, cleaned address, wall words, paragraph rules |
| `core/link/link_fetcher.dart` | `http` probe with hand-followed redirects checked by name and resolved address, 50 MB stream cap, timeouts, PDF sniffing, Google sign-in detection; result: pdf(bytes, name, keepUrl) / page(finalUrl) / failure(kind) |
| `core/link/link_page_script.dart`, `link_page_reader.dart` | hidden WebView + injected script → `{title, paragraphs}`; navigation checks; 30 s + 3 s quiet |
| `features/words/link_import_flow.dart` | `runLinkImport`: link dialog → Opening link… → PDF import (from bytes) or page settings → text view → shared progress/results/Done |
| `features/words/widgets/link_dialog.dart`, `link_opening_dialog.dart`, `link_text_view.dart` | SCR-02, SCR-03, SCR-05 |
| `pdf_settings_dialog.dart` (changed) | a web-page mode: title, paragraph range instead of pages (ADR-0007) |
| `pdf_import_flow.dart` (changed) | entry from already-downloaded bytes + a source link (url = cleaned address) |
| `words_notifier.dart` (changed) | upsert by `url` for link sources (PDF and web page) |
| `session_source.dart`, `word_origin.dart`, source tile, panel, Notes, badges, publish (changed) | `SourceKind.link` / `SourceType.link`; Notes: web page → `launchUrl`; link PDF → download again → plain viewer |
| `words_speed_dial.dart`, `app_decor.dart` + themes (changed) | "From web link", `Icons.link`, `AppDecor.dialLink` |

## 6. Runtime view

```mermaid
sequenceDiagram
    actor L as learner
    participant A as App
    participant N as Web or Google
    participant V as Hidden WebView
    participant W as Worker
    L->>A: + From web link, paste, Next
    A->>A: public address? Google rewrite
    A->>N: probe download, redirects checked
    alt PDF bytes
        A-->>L: PDF import settings dialog, then the PDF flow
    else HTML page
        A->>V: load final address
        V-->>A: title and visible paragraphs
        alt wall or no text
            A-->>L: message on the Words screen
        else text
            A-->>L: web page settings, text view
            L->>A: highlights, Get words
            A->>W: chosen text, highlights, Rules
            W-->>A: checked word list
            A-->>L: results, Done adds under the web-page source
        end
    else private, too large, too slow, unsafe
        A-->>L: message on the Words screen
    end
```

## 7. Deployment view

App only; no Worker deploy, no migration. Android: `INTERNET` already declared; iOS: no ATS change (https expected; plain http pages may fail to load under ATS and then show the load-failure message — owner proxy Q3).

## 8. Crosscutting concepts

- **Safety:** `isPublicWebAddress` on the pasted link, every probe redirect and every WebView main-frame navigation; sub-loads accepted (ADR-0005). The WebView: fresh per import, cookies not cleared (they are shared with the Quizlet import; ADR-0004), no pop-ups/new windows, downloads refused, file access off. Names are checked by their resolved addresses too (ADR-0002).
- **Limits:** 50 MB stream cap, 60 s download, 30 s for a whole page open (incl. up to 3 s quiet), 10 redirects, 150 000 characters per import (paragraph range).
- **Messages:** `LinkImportMessages` (AC-05, AC-06, AC-07, AC-08, AC-14, AC-17), then the PDF import's own.
- **Privacy:** the link and page text stay in the source on the phone; never published, uploaded or exported (AC-12).
- **Late results / allowance / highlights:** exactly as words-from-pdf.

## 9. Architecture decisions

| ADR | Title | Status |
|---|---|---|
| [0001](./adr/0001-fetch-links-on-the-phone-and-reuse-the-pdf-words-route.md) | Fetch links on the phone and reuse the PDF words route | Accepted |
| [0002](./adr/0002-probe-every-link-with-a-checked-http-download-first.md) | Probe every link with a checked HTTP download first | Accepted |
| [0003](./adr/0003-rewrite-google-links-to-their-export-addresses.md) | Rewrite Google links to their export addresses | Accepted |
| [0004](./adr/0004-read-a-pages-visible-main-text-with-an-injected-script.md) | Read a page's visible main text with an injected script | Accepted |
| [0005](./adr/0005-check-main-frame-navigations-and-accept-unchecked-sub-loads.md) | Check main-frame navigations and accept unchecked sub-loads | Accepted |
| [0006](./adr/0006-keep-link-sources-by-cleaned-address.md) | Keep link sources by cleaned address | Accepted |
| [0007](./adr/0007-share-the-pdf-import-settings-for-link-imports.md) | Share the PDF import settings for link imports | Accepted |

## 10. Quality requirements

| ID | Scenario | How verified |
|---|---|---|
| QG-1 | "0 non-public addresses opened, including after redirects" (spec §6) — for the pasted link, probe hops and main-frame navigations, by name and resolved address; sub-loads excepted (ADR-0005) | unit tests on `isPublicWebAddress` + fetcher tests with a local redirecting server |
| QG-2 | "stops at 50 MB; a 50 MB + 1 byte file gets the AC-07 message" | fetcher test with a local server |
| QG-3 | "30 s page, 60 s download" — 30 s is the whole page open, probe and WebView together | fetcher/reader tests with a slow server (injectable clock/timeouts) |
| QG-4 | "≥ 90% of the article's paragraphs, ≤ 5% menu/footer text" on 10 saved pages | Dart rules on saved script outputs + device check of the script |
| QG-5 | "settings dialog ≤ 10 s on Wi-Fi" ("Opening a shared Google Slides deck of 30 slides", "device pass, 3 decks"); "text view ≤ 8 s on Wi-Fi" ("Opening an article", "device pass, 5 news/blog pages") | device pass |

## 11. Risks and technical debt

| Risk | Severity | Mitigation / owner |
|---|---|---|
| Sub-loads to local addresses are not blocked (ADR-0005); a CORS-permissive local service could be read by a hostile page's script into its text | Medium | needs a hostile page and such a service; the learner sees the text before Get words; native interception later if needed — Security Lead |
| DNS rebinding between the address check and the request | Low | accepted (ADR-0002) |
| Google changes export addresses | Low | clear message; rewrite rules in one file |
| Main-text heuristic misreads some sites | Medium | the learner sees the text before Get words; 10-page check |
| iOS ATS blocks plain-http pages | Low | load-failure message |

## 12. Glossary

[CONTEXT.md](../../../CONTEXT.md): learner, partner, collection, highlight, web-page source. Feature terms: **probe** — the checked first download of a link; **text view** — SCR-05.
