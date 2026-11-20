---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0006 — Keep link sources by cleaned address

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

A web page needs its own source kind (approved by the owner proxy: `SourceKind.link`, `SourceType.link`, appended); sources from links join by address, not name (AC-13); a link PDF keeps its web link to be downloaded again (AC-14).

## Considered options

1. **`url` = the cleaned final address (or the Google file id form), match on it** — no new field.
2. **A new address field** — not needed; `url` is unused for these sources.

## Decision outcome

**Chosen:** option 1. `cleanLinkAddress` (pure): lower-case host, drop `www.`, http=https, drop fragment, utm_*/fbclid/gclid/ref and a trailing slash; a Google file is kept as its cleaned export address, so one id is one source. Web-page tiles: link badge, no picture, tap → `launchUrl` external; link-PDF tiles: first-page picture as today, tap → download again (50 MB / 60 s, not kept) → plain viewer. Neither kind is published, uploaded or exported beyond its words (AC-12).

## Consequences

+ No model field; predictable matching.
− A site's mobile and desktop pages stay separate sources (owner proxy K2).
