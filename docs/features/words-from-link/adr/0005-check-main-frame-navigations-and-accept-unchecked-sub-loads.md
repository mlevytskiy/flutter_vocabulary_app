---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0005 — Check main-frame navigations and accept unchecked sub-loads

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Clarify K3 asked to block the hidden page's sub-loads (images, scripts, frames) to non-public addresses. webview_flutter's NavigationDelegate sees main-frame navigations (and redirects) but not sub-resource loads; blocking them needs native code per platform.

## Considered options

1. **Check navigations only** — every main-frame navigation and redirect is checked; sub-loads go through as in any browser. The injected script reads only the top document's DOM, and the same-origin rule keeps other origins' answers (a LAN page in a frame) out of it, so nothing from a local address can reach the extracted text.
2. **Native request interception** (iOS WKURLSchemeHandler cannot intercept http(s) at all; Android shouldInterceptRequest can) — a Kotlin bridge plus an iOS gap, kept in step with webview_flutter's own implementation; too large for v1 and still incomplete on iOS.

## Decision outcome

**Chosen:** option 1, confirmed by the owner proxy (design D6, 2026-11-20) as a deviation from clarify K3. Every main-frame navigation is checked by name and by resolved address (ADR-0002); one to a non-public address is cancelled and ends the open with the AC-05 message. Only the main-frame document's text is read; sub-frames' text is never read. The risk is recorded for a later native task if ever needed.

## Consequences

+ No native code.
− A page can still make the phone request local addresses, as any browser would; and a local service that answers with permissive cross-origin headers could be fetched by the page's own script and written into its text, which the reader would then read. Accepted for v1: it needs a hostile page and such a local service; the learner sees the text before Get words.
