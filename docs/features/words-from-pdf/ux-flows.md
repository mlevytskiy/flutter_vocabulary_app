---
status: approved
feature_size: "M"
updated_at: "2026-11-20"
---

# UX flows — words-from-pdf

> User flows for every UI-touching §4 user story of [spec.md](./spec.md). Flow altitude only — the
> layout is the owner's pick (variant B in reverse order): the settings dialog first, then the highlight view.

## Platform decisions

- **Posture:** mobile-first, portrait (the app is locked to portrait except the story zoom); `docs/design-system.md` is absent, so this follows the existing import flows.
- **Modality:** like the subtitle and Quizlet imports, everything happens over the Words screen in dialogs. The highlight view fills the screen because a page must be readable to highlight in it. There are no new routes.
- **Messages:** a problem with the file shows as a message on the Words screen, the way the subtitle import's do. A problem found at Get words, or one the service reports, closes the progress dialog and shows the message on the Words screen. The import's highlights are gone.
- **Source views:** the photo panel and the Notes page are the existing ones; a PDF source is one more tile kind in them.

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Words screen with the + speed dial | the existing collection screen; "From PDF" item; shows import messages | app | SCR-02, SCR-06 |
| SCR-02 | Phone file chooser | the system's picker, limited to PDFs where the phone allows | SCR-01 "From PDF" | SCR-03, or SCR-01 (cancelled / file refused) |
| SCR-03 | Settings dialog | maximum, level, page range, Rules (full prompt, ≤ 800, Reset to default), privacy note; Next | SCR-02 file accepted, SCR-07 Back | SCR-07 (Next), SCR-01 (close) |
| SCR-07 | Highlight view | the PDF full screen; tap/drag highlights; counter "N highlighted · up to M words"; message line; Get words; Back | SCR-03 Next | SCR-04 (Get words), SCR-03 (Back) |
| SCR-04 | Progress dialog | words being picked; cancel | SCR-03 Get words | SCR-05, SCR-01 (failure / cancel) |
| SCR-05 | Results dialog | the existing import results dialog: highlights first, then AI words; remove; "already in the collection" mark; model/time/cost line; Done | SCR-04 list arrived | SCR-01 |
| SCR-06 | Photo panel and Notes page | the existing source views; the PDF tile with its badge, "N words", first-page picture; rename | SCR-01 | SCR-01 |

## Flows

### Flow: US-01 — Get words from a PDF (with US-06 failures)

```mermaid
flowchart TD
    A[SCR-01 Words screen] -->|+ then From PDF| B[SCR-02 file chooser]
    B -->|cancelled| A
    B -->|file chosen| C{file usable?}
    C -->|over 50 MB, not a PDF, damaged, locked, no text| M1[SCR-01 message names the reason]
    C -->|yes| D[SCR-03 settings dialog]
    D -->|close| A
    D -->|Next| H[SCR-07 highlight view]
    H -->|Back| D
    H -->|Get words| E[SCR-04 progress dialog]
    E -->|list arrives| F[SCR-05 results dialog]
    E -->|no English text, refused by allowance, no connection, 120 s, incomplete| M2[SCR-01 message, highlights kept]
    E -->|cancel or back| A
    F -->|Done| G[SCR-01 words added to the collection the import started in]
    F -->|close or nothing kept| A
```

From the Words screen the learner opens the + button and picks "From PDF", which opens the phone's file chooser. Cancelling there returns to the Words screen. A chosen file that is too large, isn't a PDF, is damaged, is password-protected or has no text never opens the settings dialog: the Words screen shows a message naming the reason, and for a scanned PDF it points to Get words from photo. A usable file opens the settings dialog; closing it returns to the Words screen. Next opens the highlight view, whose Back returns to the settings dialog with nothing lost; Get words there opens the progress dialog. If the list arrives, the results dialog opens, and Done adds the kept words to the collection the import started in. Otherwise the learner is back on the Words screen with a message: no English text on these pages, too many imports, no connection, no answer within 120 s, or an incomplete list. Cancel or back in the progress dialog returns to the Words screen with nothing added. In every case without Done the collection is unchanged, and once the import ends its highlights are gone.

### Flow: US-02 — Mark the words I want

```mermaid
flowchart TD
    A[SCR-07 highlight view] -->|tap a plain word| B[word highlighted, counter +1]
    A -->|tap a highlighted word or inside a phrase| C[whole entry removed, counter -1]
    A -->|long-press drag on one page| D{more than 6 words?}
    D -->|no| E[phrase highlighted, covered highlights replaced]
    D -->|yes| F[first 6 words highlighted, note: up to 6 words]
    A -->|same text highlighted again| G[still one entry, counts once]
    A -->|tap a word right next to a highlight, same line| H{phrase up to 6 words?}
    H -->|yes| I[joined into one phrase]
    H -->|no| J[new one-word entry, note: up to 6 words]
    B --> A
    C --> A
    E --> A
    F --> A
    G --> A
    I --> A
    J --> A
```

In the highlight view a tap on a plain word highlights it and raises the counter. A tap on a highlighted word, or inside a highlighted phrase, removes the whole entry. A long-press drag on one page highlights a phrase and replaces any highlights it covers. A drag over more than 6 words keeps the first 6 and shows a short note. Highlighting text that is already an entry somewhere else keeps one entry. A tap on a word that stands right next to a highlight on the same line, with only spaces between, joins it into one phrase (either side, or both sides at once) while the phrase stays within 6 words; a 7th word starts a new entry and shows the 6-word note; a comma, a full stop or a line break between keeps the words apart (owner, 2026-11-20). Broken-line words and joined letters show as clean words in the counter's list.

### Flow: US-03 — Tell the AI what I need

```mermaid
flowchart TD
    A[SCR-03 settings dialog opens] -->|first PDF import| B[maximum 20, level from subtitles, all pages, default Rules]
    A -->|later imports| C[last maximum, level and Rules]
    A -->|PDF over 50 pages| D[pages 1-50 with note]
    B --> E{values valid?}
    C --> E
    D --> E
    E -->|maximum outside 1-100, Rules empty or over 800, pages outside or over 50| F[Next off, says what is allowed]
    E -->|SCR-07: highlights over the maximum or text over 150 000| G[Get words off with the message]
    E -->|valid| H[Get words on]
    F -->|learner fixes the value| E
    G -->|raise maximum or remove highlights| E
    H -->|Next, highlight, Get words| I[SCR-04 progress dialog]
```

The settings dialog opens with maximum 20, the subtitle import's level, all pages and the default Rules the first time. After that it opens with the last maximum, level and Rules; Reset to default puts the default Rules back. A PDF of more than 50 pages opens at pages 1–50 with a note. If the chosen pages hold more than 150 000 characters, Get words in the highlight view stays off and asks to pick fewer pages. While a value is out of bounds, Next stays off and the dialog says what is allowed. In the highlight view, with more highlights than the maximum, Get words stays off and the message line says "Raise the maximum or remove highlights". Once every value is valid, Get words turns on.

### Flow: US-04 — Review before adding

```mermaid
flowchart TD
    A[SCR-05 results dialog] -->|remove some words| A
    A -->|Done with words kept| B{collection still there?}
    B -->|yes| C[SCR-01 kept words added under the PDF source]
    B -->|erased meanwhile| D[SCR-01 nothing added]
    A -->|close, or Done with none kept| E[SCR-01 unchanged]
```

The results dialog lists the highlights first, in PDF order, then the AI's words. Highlights already in the collection are marked, and the learner removes words they don't want. Done with words kept adds them to the collection the import started in, under its PDF source or under that file's existing source. If that collection was erased meanwhile, nothing is added. Closing the dialog, or Done with nothing kept, leaves the collection unchanged.

### Flow: US-05 — Don't lose my highlighting during an import

```mermaid
flowchart TD
    A[SCR-07 highlight view with highlights] -->|Back| S[SCR-03 settings dialog]
    S -->|Next| A2[SCR-07 with the same highlights]
    A -->|Back then close, Done, failed or cancelled import| B[SCR-01, highlights gone]
    B -->|From PDF, any file, the same one too| C[SCR-07 opens with no highlights]
```

Back from the highlight view to the settings dialog and Next again keep the highlights (owner, 2026-11-20). They live only for the current import: once it is closed, finished or failed they are gone, and nothing about them is saved on the phone, so the same file opens again with no highlights.

### Flow: US-07 — See where the words came from

```mermaid
flowchart TD
    A[SCR-01 after Done] -->|open photo panel or Notes| B[SCR-06 PDF tile: badge, N words, first-page picture]
    B -->|rename the source| C[SCR-06 new name kept]
    A -->|share or export| D[words as ordinary words, no PDF and no PDF text]
```

After Done, the photo panel and the Notes page show the PDF source as a tile with a PDF badge, "N words" and its first page as the picture. Renaming the source there is kept. Sharing or exporting the collection carries the words only.

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | Flow US-01 → SCR-01 → SCR-02 | "From PDF" after "From subtitles" |
| AC-02 | Flow US-03 → later imports | layout per screens board |
| AC-02b | Flow US-03 → first PDF import | |
| AC-03 | Flow US-02 → tap a plain word / tap a highlighted word | |
| AC-04 | Flow US-02 → long-press drag, more than 6 words | |
| AC-05 | Flow US-02 prose (clean words) | text rule, not a branch |
| AC-06 | Flow US-01 → SCR-04 → SCR-05 | |
| AC-07 | Flow US-04 → Done with words kept | |
| AC-08 | N/A: the service's picking rule; seen in SCR-05's content | |
| AC-09 | Flow US-03 → highlights over the maximum | |
| AC-10 | Flow US-03 → later imports (Rules kept) | Reset to default is screen detail |
| AC-11 | Flow US-03 → values valid? no | |
| AC-12 | Flow US-03 → PDF over 50 pages; text over 150 000 | |
| AC-12b | N/A: what is sent; seen in SCR-05's content | |
| AC-13 | Flow US-01 → file usable? no; SCR-04 no English text | |
| AC-14 | N/A: the service's reply rule; seen in SCR-05's content | |
| AC-15 | N/A: no screen — refused by the service for anyone outside the app | |
| AC-16 | Flow US-01 → SCR-04 refused by allowance | |
| AC-17 | Flow US-01 → SCR-04 no connection / 120 s / incomplete | |
| AC-18 | Flow US-05 | |
| AC-19 | Flow US-04 → close, or Done with none kept | |
| AC-20 | Flow US-04 → collection still there? | |
| AC-21 | Flow US-04 prose (already in the collection mark) | |
| AC-22 | Flow US-07 | |
| AC-23 | N/A: the other imports' flows are unchanged | |
| AC-24 | Flow US-01 → cancel or back; Flow US-05 | |
| AC-25 | Flow US-02 → same text again / tap inside a phrase / drag replaces / tap next to a highlight | |
| AC-26 | N/A: limit and matching rules; seen as Get words on/off and the SCR-05 mark | |
