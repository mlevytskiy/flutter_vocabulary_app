---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0002 — Probe every link with a checked HTTP download first

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

The strategy must follow what the address sends, not its look (AC-03); every redirect must be checked for unsafe addresses (AC-05); downloads stop at 50 MB (AC-07).

## Considered options

1. **`http` client with redirects followed by hand** — each hop's address checked, the body streamed and cut at 50 MB, the first bytes sniffed (`%PDF-`) and the content type read; HTML → strategy C.
2. **Load everything in the WebView first** — simpler, but a WebView cannot cap a download or report a PDF's bytes.

## Decision outcome

**Chosen:** option 1 in `core/link/link_fetcher.dart` (pure parts in `link_rules.dart`): max 10 redirects; every hop checked by its name and by the addresses its name resolves to (InternetAddress.lookup; any non-public result refuses it — DNS rebinding between the check and the request remains possible and is accepted); 60 s for a download; 30 s for the whole page open, probe and WebView together; a Google sign-in or "request access" page (redirect to accounts.google.com or ServiceLogin) → not-shared message (AC-06). A PDF result carries its bytes, a name and the address to keep (ADR-0006); an HTML answer is then loaded in the hidden WebView by its final address (ADR-0004).

## Consequences

+ Exact limits and checks, testable with a local server.
− A page is requested twice (probe, then WebView); acceptable.
