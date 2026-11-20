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
2. **Native request interception** (WKURLSchemeHandler / shouldInterceptRequest) — a native bridge per platform, outside "no new package" in spirit and large for v1.

## Decision outcome

**Chosen:** option 1, recorded as a deviation from clarify K3 for the owner (proxy) to confirm in design. Main-frame navigations to non-public addresses are cancelled and end the open with the AC-05 message.

## Consequences

+ No native code; the reading result can't contain local-network content.
− A page can still make the phone request local addresses, as a browser would.
