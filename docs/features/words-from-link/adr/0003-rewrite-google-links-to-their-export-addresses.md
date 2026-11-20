---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0003 — Rewrite Google links to their export addresses

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Google Slides/Docs/Sheets edit links show a web app, not a file; Google offers export-as-PDF addresses that work without sign-in for files shared with anyone (checked 2026-11-20). Drive file links need the download address and, for big files, one confirmation step (clarify K5).

## Considered options

1. **Pure rewrite rules** — `docs.google.com/{presentation|document|spreadsheets}/d/<id>/…` → `…/d/<id>/export/pdf` (Docs/Sheets `export?format=pdf`); `drive.google.com/file/d/<id>`, `open?id=`, `uc?id=` → `drive.google.com/uc?export=download&id=<id>`; a virus-scan page's confirm link followed once.
2. **Google Drive API** — needs sign-in and a Google project (non-goal).

## Decision outcome

**Chosen:** option 1 in `link_rules.dart`, unit-tested on real link shapes. A Drive download that is neither PDF nor known Google export → AC-17 message. The Google file id is the source's identity (AC-13).

## Consequences

+ Works for the owner's case with no package.
− Google may change the addresses; the failure shows as a clear message.
