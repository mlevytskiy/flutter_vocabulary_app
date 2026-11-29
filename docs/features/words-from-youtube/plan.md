---
status: Cancelled by the owner 2026-11-20 — not to be implemented
owner: "Maksym (learner, app owner)"
updated_at: "2026-11-20"
builds_on: "words-from-pdf (feature/words-from-pdf)"
---

# Plan — words from a YouTube video

## What the learner does

1. **+ → "From YouTube"**: a link dialog like the Quizlet one. It accepts every link form, short or long: `youtu.be/<id>`, `youtube.com/watch?v=<id>`, `/shorts/<id>`, `m.youtube.com`, and links with a `t=` time.
2. **Settings dialog**: the same as for PDF. My English level, Maximum and Rules (the same editable prompt, ≤ 800 characters). The page range becomes a **time range** ("all (0:00–14:32)" or "from–to"), for long videos.
3. **Transcript view**: full screen, like the PDF highlight view. The transcript is shown as **paragraphs**, never one wall of text. Each paragraph has its start time on the left ("02:15"). Highlighting works as in the PDF: tap a word to highlight it, tap again to remove it, long-press-drag for a phrase of up to 6 words. The bottom bar shows "N highlighted · up to M words" and Get words.
4. **Get words → progress → results → Done**: exactly as in the PDF import. Highlights are always kept, and the AI fills up to the maximum from the chosen time range.
5. **The video becomes a source**: a tile with the video's picture, title and "N words", and a YouTube badge. Each row gets the sentence as its context, plus the video title and the time.

## The hard part: getting the transcript

YouTube has **no official way** to read the captions of a video you don't own. Its Data API's captions.download works only for the video's owner, signed in with OAuth. Every unofficial way breaks from time to time. Since 2025–26, YouTube asks for a "PO token" for some videos, and server and cloud addresses are mostly blocked. Strictly, the Terms of Service forbid automated reading. For a one-owner app, the real risk is that it stops working, not anything legal.

| Option | How | New package? | Works from | Risk |
|---|---|---|---|---|
| **A. A WebView on the phone (recommended)** | Load the watch page in a WebView, as the Quizlet import already does (`webview_flutter`, ADR-0002 of import-from-quizlet). A short script inside the page reads the caption track list from the page and loads the English track with timings. The page's own player supplies any token, because it is a real browser on the phone's home IP. Fallback inside the page: open "Show transcript" and read it. | No | the phone | YouTube page changes; a spike must prove it on 10 videos |
| B. Plain HTTP from the phone | Dart `http` (already in the app) fetches the watch page, then the caption track with timings | No | the phone | Fails for videos that need the token (empty answer) |
| C. A paid transcript service, through the Worker | e.g. Supadata: free 100 transcripts a month, $5 a month for 300. Its key is kept in the Worker | No app package; one Worker secret | the Worker | Third-party cost and dependency; the owner's approval is needed |
| ✗ The Worker reads YouTube itself | — | — | — | Cloud addresses are blocked |
| ✗ Download the audio and transcribe it | — | — | — | Against the terms, breaks often, costly |

**Recommendation: A, with C as an optional fallback** when A gets nothing. The plan starts with a **spike**. It tests A on 10 real videos (manual English captions, auto-generated only, a Short, a 2-hour talk, one without English captions) on iPhone and Android. Only then is the spec written.

## Splitting into paragraphs

- **On the phone**, from the caption track's timed pieces:
  - Auto captions repeat words across overlapping lines, so the repeats are removed first.
  - A new paragraph starts at a **pause ≥ 1.5 s**, or at a sentence end followed by a pause ≥ 0.8 s.
  - A paragraph holds at most about 600 characters, splitting at the nearest sentence end. Each keeps its start time.
- **Auto-generated captions** have no punctuation or capitals. An optional Worker step asks the AI to add them, chunk by chunk, keeping every word in place so the timings still fit. This costs one more AI call per import. Owner decides: always, only for auto captions, or never.
- **No English captions** → "This video has no English subtitles." No translation and no transcription in v1.

## What is reused from words-from-pdf

| Part | Reuse |
|---|---|
| Settings dialog, Rules default, prefs | the PDF settings dialog with a time range in place of pages; its own remembered values |
| Highlights (`PdfHighlights`) | the same model: a page becomes a paragraph, character offsets work within it. Generalised by cut-and-paste into `TextHighlights`, or kept as is |
| Gestures | simpler than the PDF: the transcript is real text, so each word is tappable and drag uses text positions. No character boxes are needed |
| Worker check (`src/pdf/check.ts`) | the same reply check (highlights kept, words only from the text, no collection words, at most the maximum). A route `POST /youtube/words` with its own allowance, or one shared text route; owner decides |
| Results dialog, late results, source tile | `showPdfResultDialog` as is; a `SourceKind.youtube` source with the video picture (YouTube's thumbnail address) |

## Models and packages (owner approval needed)

- `SourceKind.youtube` (appended) and `SourceType.youtube` for the rows' origin, which also keep the video id and time.
- **No new package** with option A or B. Showing the video itself above the transcript would need a player package, which would be new. v1 has an "Open in YouTube" link at each paragraph's time instead.

## Rough task list (size M, ~13 tasks after the spike)

0. **Spike**: WebView transcript script on 10 videos, both phones (go/no-go for A)
1. Link rules (all URL forms → video id + start time), pure + tests
2. Transcript reader: the WebView page script plus the parser for timed pieces (json3/srv3), with tests on saved samples
3. Paragraph rules: de-duplication, pauses, 600-character cap, time range, the 150 000-character bound
4. Highlight model generalised to paragraphs
5. Worker: `POST /youtube/words` reusing the PDF check, with its own allowance and migration
6. Worker (optional): punctuation step for auto captions
7. `SourceKind.youtube` / `SourceType.youtube` across the app (tile, badge, publish rules)
8. App service + messages
9. Link dialog (Quizlet-style)
10. Settings dialog with a time range (reuse)
11. Transcript view: paragraphs with times, tap/drag highlights, bottom bar
12. Flow wiring and the speed-dial item "From YouTube"
13. Docs, device checks

## Questions for the owner before the spec

1. Transcript route: A only, A with paid fallback C, or C only?
2. Auto-generated captions: allowed? Add punctuation with AI (one more AI call each time)?
3. Show a time on every paragraph and an "Open in YouTube at this time" action — yes?
4. A long video: a time range like PDF pages (for example at most 60 minutes per import)?
5. A separate allowance for YouTube imports, or shared with PDF?
6. Should the speed dial keep growing (5 items), or should PDF and YouTube go under one "From a file or link" item?
