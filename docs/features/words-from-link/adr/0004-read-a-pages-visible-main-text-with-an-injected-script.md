---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0004 — Read a page's visible main text with an injected script

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Many pages build their text with scripts (AC-04); hidden text and menus must not count (AC-09); paragraphs must follow the page's blocks (clarify K8).

## Considered options

1. **Hidden WebView + a small injected script** (as the Quizlet import's `quizlet_page_script.dart`) — after load and up to 3 s of quiet, it picks `article`/`main` or the element with the most paragraph text, walks its block elements (p, li, blockquote, h2–h6; drops figcaption, pre/code, nav, footer, aside, [hidden], aria-hidden, display:none/visibility:hidden, zero-size), and returns `{title, paragraphs[]}` as JSON.
2. **Parse the HTML in Dart** — no scripts run, so many pages come back empty.

## Decision outcome

**Chosen:** option 1 in `link_page_script.dart` + `link_page_reader.dart`; JavaScript on, a fresh WebView per import, pop-ups and new windows refused, downloads refused, file access off. Cookies are NOT cleared (owner proxy D5): webview_flutter's clearCookies() empties the app's whole shared cookie store and would wipe the Quizlet import's; known limit — a site's cookies may persist between imports. One overall 30 s budget covers the page open (probe + load + up to 3 s of quiet). Dart then applies the paragraph rules (headings own paragraphs; < 3-word non-heading lines join the next), wall detection (< 500 chars + English wall words, AC-08), the 150 000 range (AC-10).

## Consequences

+ Real-world pages read well; rules testable in Dart on saved script outputs.
− Heuristic; checked on 10 saved pages (spec §6).
