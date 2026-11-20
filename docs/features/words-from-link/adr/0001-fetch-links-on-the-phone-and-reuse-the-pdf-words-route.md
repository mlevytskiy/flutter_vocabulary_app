---
status: Accepted
owner: "Maksym (Tech Lead)"
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-link/spec.md"
---

# 0001 — Fetch links on the phone and reuse the PDF words route

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

A link may be the key to a private document (spec §6.1). Cloud addresses are often blocked by sites, and the Worker already has POST /pdf/words taking text, highlights and Rules (words-from-pdf ADR-0004/0005).

## Considered options

1. **Phone fetches, Worker unchanged** — only the chosen text reaches the Worker.
2. **Worker fetches the link** — one place for the logic, but the link and the document pass through the service, cloud IPs get blocked, and the Worker could be pointed at internal addresses.

## Decision outcome

**Chosen:** option 1. `target_surfaces: [mobile-app]`; no Worker change, no deploy for this feature. Link imports share the PDF allowance (spec AC-15).

## Consequences

+ Private links stay on the phone; no new attack surface on the service.
− Fetching logic and its tests live in the app.
