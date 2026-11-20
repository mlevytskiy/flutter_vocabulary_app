---
status: draft
feature_size: "M"
updated_at: "2026-11-20"
---

# UX flows — words-from-link

> Flows for [spec.md](./spec.md). The PDF part reuses the words-from-pdf flows unchanged after "Opening link…".

## Platform decisions

- **Posture:** mobile-first, portrait, all dialogs over the Words screen, no new route (as the PDF and Quizlet imports).
- **Opening a link** shows one progress dialog, "Opening link…" with Cancel, whatever strategy runs underneath.
- **Messages** about the link show on the Words screen (SnackBar), as the other imports.

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Words screen + speed dial | "From web link" item after "From PDF"; messages | app | SCR-02 |
| SCR-02 | Link dialog | paste field (clipboard prefill), Next, Close | SCR-01 | SCR-03, SCR-01 |
| SCR-03 | Opening link… | progress + Cancel while the link is checked, downloaded or loaded | SCR-02 | PDF SCR-03, SCR-04, SCR-01 (message / cancel) |
| PDF SCR-03…05 | PDF import (words-from-pdf) | settings dialog → highlight view → progress → results | SCR-03 (a PDF) | SCR-01 |
| SCR-04 | Web page settings dialog | "Words from web page": level, maximum, paragraphs, shared Rules, note, Next | SCR-03 (a page) / SCR-05 Back | SCR-05, SCR-01 |
| SCR-05 | Text highlight view | the page's paragraphs full screen, highlights, bottom bar, Get words, Back | SCR-04 Next | PDF SCR-04 progress → SCR-05 results, SCR-04 |
| SCR-06 | Notes / photo panel tile | web-page tile (link badge, no picture) → browser; link-PDF tile → download + plain viewer | SCR-01 | browser / viewer |

## Flows

### Flow: US-01/US-02/US-04 — open a link

```mermaid
flowchart TD
    A[SCR-01 Words screen] -->|+ then From web link| B[SCR-02 link dialog]
    B -->|close| A
    B -->|Next| C{public http or https?}
    C -->|no| M1[SCR-01 message: link can't be opened]
    C -->|yes| D[SCR-03 Opening link]
    D -->|Cancel| A
    D -->|Google file| G{shared with anyone?}
    G -->|no| M2[SCR-01 message: not shared]
    G -->|Drive file of another type| M3[SCR-01 message: not a PDF or Google document]
    G -->|yes| P[PDF import settings dialog]
    D -->|download is a PDF| P
    D -->|over 50 MB, too slow, redirect to unsafe address| M4[SCR-01 message names the reason]
    D -->|web page| W{readable text?}
    W -->|wall or no text| M5[SCR-01 message: blocks reading / no text]
    W -->|yes| S[SCR-04 web page settings]
```

From the Words screen the learner opens + → "From web link"; the link dialog takes a pasted link (prefilled from the clipboard when it holds one). Text that is not a public web address is refused with a message. Otherwise "Opening link…" shows with Cancel. A Google Slides/Docs/Sheets/Drive link that is shared "Anyone with the link", or any link whose download is a PDF, continues in the PDF import's settings dialog. A private Google file, a Drive file of another type, a download over 50 MB, a link that is too slow or redirects to an unsafe address each end on the Words screen with their message. A web page whose visible main text is a wall or empty ends with "This page blocks reading…" or "No text to read on this page."; otherwise its settings dialog opens.

### Flow: US-03 — words from a web page

```mermaid
flowchart TD
    S[SCR-04 web page settings] -->|close| A[SCR-01]
    S -->|Next| V[SCR-05 text highlight view]
    V -->|Back| S
    V -->|tap word, adjacent taps, hold and drag in a paragraph| V
    V -->|Get words| R[PDF progress then results]
    R -->|Done| D[SCR-01 words added under the web-page source]
    R -->|close or fail| A
```

The settings dialog shows level, maximum, the paragraph range (opening at what fits 150 000 characters, with a note), the shared Rules and the privacy note. Next opens the text view: the page's paragraphs full screen, highlighted the PDF way with a paragraph in the place of a page. Back returns to the settings. Get words, the progress and results dialogs and Done are the PDF import's; Done adds the words under the web-page source (joined by address), and highlights are gone after the import.

### Flow: US-05 — the source afterwards

```mermaid
flowchart TD
    A[SCR-06 web-page tile] -->|tap| B[browser opens the link]
    C[SCR-06 link-PDF tile] -->|tap picture| D{download again}
    D -->|ok| E[plain PDF viewer]
    D -->|fails| F[message: link can't be opened any more]
    G[share or export] -->|words only| H[no link, text or name published]
```

A web-page tile has a link badge and no picture; a tap opens the link in the browser. A PDF that came from a link is downloaded again when its picture is tapped and opens in the plain viewer, or says it can't be opened any more. Sharing or exporting carries the words only.

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | US-01 → SCR-01 → SCR-02 | clipboard prefill is screen detail |
| AC-02, AC-03 | US-01 → PDF import settings | |
| AC-04 | US-03 | |
| AC-05 | US-01 → public http or https? / unsafe redirect | sub-loads: ADR-0005 |
| AC-06, AC-17 | US-01 → shared with anyone? | |
| AC-07 | US-01 → over 50 MB / too slow; US-03 paragraph range | |
| AC-08 | US-01 → wall or no text | |
| AC-09 | N/A: extraction rule, seen as SCR-05 content | |
| AC-10 | US-03 settings (paragraph range) | |
| AC-11 | US-01 → Cancel | |
| AC-12 | US-05 → share or export | |
| AC-13 | N/A: source matching rule at Done | |
| AC-14 | US-05 | |
| AC-15 | N/A: allowance on the service | |
| AC-16 | N/A: other imports unchanged | |
