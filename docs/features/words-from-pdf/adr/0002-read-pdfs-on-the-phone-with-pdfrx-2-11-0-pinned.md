---
status: Accepted
owner: "Maksym (Tech Lead)"
reviewers: ["Maksym (Tech Lead)", "Maksym (Security Lead)"]
updated_at: "2026-11-20"
feature_size: "M"
ticket: "docs/features/words-from-pdf/spec.md"
---

# 0002 — Read PDFs on the phone with pdfrx 2.11.0 pinned

- **Status:** Accepted
- **Date:** 2026-11-20
- **Deciders:** Maksym (owner) through an owner proxy, with Claude during the design walk

## Context

Nothing in pubspec.yaml can show a PDF or read its text (`pdf` only writes PDFs). The owner approved one package, pdfrx, on 2026-11-20. pdfrx 3.x needs Flutter 3.50 / Dart 3.14; the repo is on Flutter 3.47.8 / Dart 3.13. 2.11.0 (21 days old) is the newest 2.x older than two weeks with Dart 3.13.

## Decision drivers

- Rule 5: one approved package, pinned.
- Works on the current toolchain.
- Needs: open from bytes, password detection, page rendering in a viewer, structured text with character boxes, page overlays.

## Considered options

1. **pdfrx 2.11.0 pinned** — PDFium on every platform, MIT, viewer + text APIs.
2. **pdfrx 3.1.0** — newest, but needs a toolchain upgrade first.
3. **syncfusion_flutter_pdfviewer** — rejected by the owner (licence, several packages).

## Decision outcome

**Chosen:** option 1, `pdfrx: 2.11.0` without a caret, recorded in `docs/approved-changes.md` Rule 5. All pdfrx calls go through `core/pdf/pdf_document_reader.dart` and the dialog's viewer widget, so a later upgrade to 3.x touches two files.

## Consequences

**Positive**
- No toolchain change; one dependency.

**Negative**
- Stays behind 3.x until the next toolchain upgrade.
- PDFium adds a few MB to the app.

## Links

- Spec: [[../spec.md]] §1 decisions
- SAD: [[../sad.md]] §2, §4, §7, §11
