# API sync report — clone-shared-collection (2026-11-29)

Contract: [`openapi.yaml`](openapi.yaml), a **delta** over the Worker's existing routes, following the precedent of `collections-screen` and `words-from-subtitles`. Derived from `data-model.md` (+ staged `migrations/01_add_page_details`), `sad.md` §6 F1–F8 and `spec.md` §4/§5. Inputs found: spec ✓, sad ✓ (`target_surfaces: [mobile-app, backend-service, web-frontend]` → OpenAPI for `backend-service`; the app and the page consume it), data-model ✓. No async flows (the 10 s check is a client timer), so there is no `events.md`.

## Field origins

| Operation.field | Origin | Confidence |
|---|---|---|
| createSession.entries[].rowId | data-model `rows.id` ← `WordPair.rowId`; ADR-0002; ID_PATTERN `src/session/types.ts` | high |
| createSession.entries[].context / contextForm / contextTranslation | data-model `rows.context` / `context_form` / `context_translation` ← `WordContext.text` / `form` / `translation` | high (limit 500 = MAX_FIELD_CHARS, see D2) |
| createSession.entries[].origin {film, season, episode, time} | data-model `rows.origin_json` ← `WordOrigin.movieName` / `season` / `episode` / `time` | high (season/episode bounds: contract choice, medium) |
| createSession.description | data-model `sessions.description` ← `WordCollection.description`, `maxDescriptionLength = 500` | high |
| createSession.tags {origin, topic} | data-model `sessions.tags_json` ← `originTags` / `topicTags`, `tag_rules.dart` (10 per kind, 30 chars) | high |
| appendDialogues.entries[] (same EntryDetails) | sad §6 F8 "append", critic finding on `appendToSession` | high |
| readPageChanges.since (optional) | ADR-0003 "feed without a cursor"; existing SINCE_RE | high |
| readPageChanges → FullPage.* | data-model `sessions` + `rows` (live only) + existing `sources` / dialogues shapes; sad §6 F3, F4, F6 | high |
| readPageChanges → Changes / Reload | existing `src/session/changes.ts`, unchanged | high |
| showSessionPage (QR, fields, Open in the mobile app) | spec AC-01–03, AC-25, AC-28, AC-29; ADR-0006; approved-changes | high |
| androidAssetLinks / appleAppSiteAssociation | ADR-0005; sad §7 (`wrangler.jsonc` vars); app ids sad §2 | high |
| WorkerError.code `description_invalid`, `tags_invalid` | new codes, following `title_invalid` (types.ts) | medium (added by implement) |

## Drift checklist

1. **Endpoint ↔ model:** every new field maps to a staged column or an existing one (`rows.id`); nothing is invented. ✓
2. **Error code ↔ repo:** `gone`, `bad_request` and `title_invalid` exist. `description_invalid` and `tags_invalid` are new, in the same style as `title_invalid`; implement adds them. ✓ (flagged)
3. **Validation ↔ constraint:** the limits come from the app's own rules (description 500; tags 10 × 30) and the Worker's `MAX_FIELD_CHARS` (500), `MAX_ENTRIES` (500) and ID_PATTERN. ✓
4. **OpenAPI ↔ sequence:** F3 gone/offline → 404 `gone` (other failures are client-side); F6 nothing new / partner edits / republished / gone → `Changes` / `Reload` / 404; F4, F6 full read → `FullPage`; F8 first publish / republish / append → `createSession` / `appendDialogues`; F1 → `showSessionPage`; F2 camera → the verification files. ✓

**Back-feed (coverage):**
- **ACs shown by an operation:** AC-01–03, AC-25, AC-28, AC-29 → showSessionPage; AC-04, AC-05 → the verification files + showSessionPage; AC-09, AC-12, AC-13, AC-24 → readPageChanges (full read, gone); AC-15 → createSession without publishedId; AC-17, AC-18, AC-21, AC-22, AC-23 → readPageChanges (delta, reload, gone); AC-26 → app share sheet + createSession; AC-27 → existing picture routes listed in FullSource.
- **App-only ACs (no contract):** AC-06, AC-07, AC-08, AC-10, AC-11, AC-14, AC-16, AC-19, AC-20.
- **Every operation** maps to a §4 user story (US-01, 02, 04, 05, 07, 09).
- **Every §6 alt branch** has a response, or is client-side (offline, camera refused, blank folder).
- **Sequence gaps:** none.

## Findings and resolutions

| # | Finding | Resolution |
|---|---|---|
| D1 | The template asks for BearerAuth and a `{code, message, details}` envelope; the Worker uses `x-app-secret`, public pages and `{error, code?}` | Follow the repo (Deviation, as in collections-screen): no bearer, no envelope change |
| D2 | A new per-row field over 500 characters, or a malformed origin: refuse the publish or drop the field? No input decides | Owner 2026-11-29: **drop the field (store NULL)**, never refuse; description/tags keep refusing (`*_invalid`), as the app checks them before sending |
| D3 | 500 entries with sentences, form, sentence translation and origin at their limits exceed `MAX_SESSION_JSON_BYTES` (256 KB) and would 413 | Owner 2026-11-29: **raise the limit to 1 MB** (`src/session/types.ts`); applies to publish and append. Implement changes the constant and adds a test |
| D4 | A missing `since` is a 400 today; ADR-0003 makes it the full read | Accepted. A malformed `since` stays a 400, and the page script always sends one |

## Deviations

- Wire conventions follow the Worker, not the template (D1). Paths stay unversioned.
- Delta contract: unchanged parts of the bodies are summarized as `type: object`, and `src/session/handlers.ts` stays the full reference.

**Lint:** `spectral` is not wired in this repo. The YAML parses (Ruby Psych) and every `$ref` resolves. Suggested: `npx @stoplight/spectral-cli lint docs/features/clone-shared-collection/contracts/openapi.yaml`.
