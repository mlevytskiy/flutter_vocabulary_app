---
id: T19
title: "Build the Update list and Take changes"
layer: "ui"
deps: ["T07", "T12"]
acs: ["AC-19", "AC-20"]
files_hint: ["lib/features/clone/clone_changes_screen.dart", "lib/features/clone/clone_changes_notifier.dart", "lib/router/routes.dart", "lib/core/services/collection_store.dart", "test/clone_changes_screen_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T19 — Build the Update list and Take changes

## Why

The learner picks which changes to take, and progress is kept ([sad §6 F7](../sad.md), [screens SCR-12](../screens.md)).

## What

`CloneChangesRoute(collectionId)` is a full page. A `@riverpod` notifier builds the lines with `clone_merge`. The page shows sections Added / Changed / Deleted / Collection details as `CheckboxListTile`s; conflict lines start unchecked with their reason. Take changes (pinned `FilledButton`) writes `apply` through one `update`, declines the unchecked lines and returns to the Words screen. An empty list shows "No changes waiting". If the clone was erased meanwhile, the write is dropped and logged and the page goes back to Collections. Back keeps the changes waiting.

**Screens:** SCR-12 (default, conflict lines, applying, success, empty, clone erased, back) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `lib/features/clone/clone_changes_screen.dart`, `lib/features/clone/clone_changes_notifier.dart`, `lib/router/routes.dart`, `lib/core/services/collection_store.dart`, `test/clone_changes_screen_test.dart`

## Definition of Done

- [ ] Widget test: lines are grouped with old → new values; conflict lines start unchecked with their reason
- [ ] Store test: Take changes applies only checked lines, keeps the boxes (word text rewritten), and a declined line is not listed again until the page changes it
- [ ] Widget test: the empty state, and the erased-clone path landing on Collections
- [ ] SCR-12 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

- Take changes does one `store.update` for words, boxes and the stored base. The name, description and tags go in a second `store.setDetails` call, because `update` restores them by design; so the details are not in the same write.
- The route is a top-level `/clone-changes/:collectionId` (pushed over the menu screens, like the progress pages). T18's snackbar action still has to point at it.
- A word line's title is `word · field`, with `old → new` as the second line; a collection line shows `Name / Description / Tags changed`. Conflict reasons follow screens.md; the no-base case reads "Cannot tell what changed — yours: … · page: …" (my wording).
- Test files: `test/clone_changes_screen_test.dart`. No Worker files changed.
