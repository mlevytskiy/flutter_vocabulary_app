---
status: Accepted
updated_at: "2026-11-21"
---

# 0001 — Recognise tables in the link probe and read them as CSV

- **Status:** Accepted · **Date:** 2026-11-21 · **Deciders:** Maksym (owner) through an owner proxy

## Context
The owner wants tables handled apart from the PDF route (spec §1). words-from-link's probe already rewrites Google links and checks every hop.

## Considered options
1. **Teach the probe tables** — Sheets/published/Drive-Sheet links to their CSV export, `text/csv` downloads, Excel refused; a `LinkTable` result.
2. **A separate "From table" menu item** with its own fetcher — duplicates the safety checks and adds a 6th item.

## Decision outcome
**Chosen:** option 1. Table recognition runs before the PDF rewrite; Sheets → `export?format=csv` (with the link's `gid`), never `export/pdf`; the CSV download is capped at 5 MB. LINK-AC-02's Sheets case moves here.

## Consequences
+ One entry point, one set of safety checks. − words-from-link's spec gets an amendment note.
