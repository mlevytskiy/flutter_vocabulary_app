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

1. **`url` = an openable address, key computed from it** — no new field.
2. **Store the cleaned address itself as `url`** — one value for both jobs, but a cleaned address can fail to open (www-only hosts, `#/` routes) and AC-14 must open the link.

## Decision outcome

**Chosen:** `url` keeps an address that opens — the final address after redirects for pages and plain PDFs, the canonical `https://docs.google.com/<kind>/d/<id>` (or `https://drive.google.com/file/d/<id>`) for Google files, never a signed one-time download host — and the matching key is computed from it, never stored: `linkSourceKey(url)` = `google:<id>` for any Google file (so a Docs link and a Drive link of one id are one source), else `cleanLinkAddress(url)`: lower-case host, drop `www.`, http=https, drop fragment, utm_*/fbclid/gclid/ref and a trailing slash; a Google file is kept as its cleaned export address, so one id is one source. Web-page tiles: link badge, no picture, tap → `launchUrl` external; link-PDF tiles: first-page picture as today, tap → download again (50 MB / 60 s, not kept) → plain viewer. A PDF picked as a file joins only PDF sources without an http(s) url, by name (PDF-AC-07); a link import never joins a file PDF's source and never overwrites its url. Neither kind is published, uploaded or exported beyond its words (AC-12).

## Consequences

+ No model field; predictable matching.
− A site's mobile and desktop pages stay separate sources (owner proxy K2).
