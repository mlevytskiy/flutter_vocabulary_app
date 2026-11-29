---
status: Accepted
owner: "Maksym (owner, Tech Lead)"
reviewers: ["Tech Lead"]
updated_at: "2026-11-29"
feature_size: "M"
ticket: "clone-shared-collection"
---

# 0005 — Open page links with Flutter's built-in deep linking

- **Status:** Accepted
- **Date:** 2026-11-29
- **Deciders:** Maksym (owner) with Claude during the design pass

## Context

The same QR code must open the app from the phone's camera on Android and iPhone, in debug and release builds, and open the page in the browser for someone without the app (AC-04, AC-05). Where the phone opens the browser anyway, the page offers "Open in the app". The app has no deep-link setup and no links package; new packages need approval.

## Decision drivers

- Spec AC-04, AC-05; spec §6.1: the app accepts only links of its own shared pages.
- CLAUDE.md rule 5: no new packages without asking.
- go_router 17 receives deep links from Flutter's own deep linking (on by default since Flutter 3.27).

## Considered options

1. **Flutter's built-in deep linking** — Android App Links (`VIEW` intent filter with `autoVerify` on `https://vocab-photo-api.vocabphotoapi.workers.dev/s/*`) and iOS Universal Links (`applinks:` entitlement), verified by `/.well-known/assetlinks.json` and `/.well-known/apple-app-site-association` served by the Worker; plus the app's own scheme `vocabapp://open/s/<id>` for "Open in the app" (on Android through an `intent://` link with a browser fallback). go_router gets the location `/s/<id>`.
2. **The `app_links` package** — the same platform setup, with a stream of links outside the router.
3. **Only the custom scheme** — no verification files, but the QR code would have to hold `vocabapp://` and could not open the page in a browser for someone without the app, which AC-05 needs.

## Decision outcome

**Chosen:** option 1. It needs no package, the router already receives the links, and the https link in the QR code works with and without the app. The custom scheme is added only as the page's "Open in the app" button.

## Consequences

**Positive**
- No new package; one link format in the QR code for everyone.
- The router redirect turns `/s/<id>` into a pending scan, the same path as the in-app scanner.

**Negative**
- Verification depends on every signing key's fingerprint and on a paid Apple team; a missing one silently opens the browser (§11).
- The links are tied to the Worker's `workers.dev` host.

**Neutral**
- `app_links` can still be added later if links must be read outside the router.

## Links

- Spec: [[../spec.md]]
- SAD: [[../sad.md]] §4
- Related ADR: [[0007-run-one-app-wide-page-watcher-with-a-global-snackbar-host]]
