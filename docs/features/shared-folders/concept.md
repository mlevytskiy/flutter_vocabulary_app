# Shared folders — concept (brainstorm, not specced)

Status: idea, 2026-11-29. Nothing here is approved or built. Next step if the owner likes it:
`/sdd:interview shared-folders` → `specify`.

## The idea in one sentence

A folder in Collections that two or more people keep together, a learner with a teacher or two friends:
whatever one of them adds or fixes shows up on the other phones, and each person still learns at their own pace.

## Who it is for

| Who | What they want | What they must not get |
|---|---|---|
| Teacher (tutor, school) | Put this week's words in front of 1–30 students and see which words are hard for them | Students' personal collections; a grading system to maintain |
| Student | Get the teacher's words without typing; ask "what does this mean?" on a word | Their own mistakes made public to classmates |
| Two friends | Collect words together from the same film or book, both add | Fights over who deleted what |

## What we already have to build on

- **Shared page** (`/s/<id>` on the Worker): a collection published with an `editToken`, with row ids (T02)
  and a change feed (T03).
- **Clone + watcher** (clone-shared-collection): a copy that remembers its original page, a 10-second watcher,
  a diff of base/page/mine, the "2 added · 1 changed" snackbar and the Update list.
- **QR scan + app links**: a way to hand someone a link in a classroom.
- **No accounts.** Every right is a secret token held on the phone, the same as `editToken` today.

A shared folder is therefore *a folder whose collections are shared pages*, plus a member list and a token per member.

## Two modes (pick one or both at creation)

1. **Class (teacher → students)**
   - The owner edits; members get every collection as a live clone (what the clone feature does today, but for a
     whole folder, and new collections arrive by themselves).
   - Members can **suggest** a word or a fix; the teacher approves it in an inbox.
   - Optional, per member, off by default: **share my progress with the teacher**, meaning per-word FSRS status only, never
     answers or timing.
2. **Together (friends, co-editors)**
   - Everyone can add, edit and delete words and collections.
   - Every row says who added it ("added by Max"). Deleting someone else's word moves it to the folder's bin for 7 days.
   - Conflicts reuse the three-way diff: two edits of the same row at once → the later one wins, the earlier
     one is kept in the row's history ("Max changed *to put off* → *to postpone*. Undo").

Progress (FSRS boxes, statuses, reminders) **always stays per phone**. Only words, sentences, pictures, tags and
descriptions are shared.

## Roles and tokens

| Role | Can | Token |
|---|---|---|
| Owner | everything, invite, remove members, delete folder | `ownerToken` |
| Editor | add / edit / delete words and collections | `memberToken` with `edit` |
| Learner | read, suggest, optionally share progress | `memberToken` with `learn` |

- **Invite** = a link + QR with an invite code (expires in 7 days, reusable, can be revoked). Scanning it uses the
  existing scanner; the link shape becomes `/f/<folderId>?invite=<code>`.
- Joining asks for a **display name** (stored on the phone, sent with the member token). No email, no password.
- Lost phone = lost membership; the owner can re-invite. (Later: "move to a new phone" by QR.)

## Screens (first sketch)

1. **Collections** — a shared folder shows overlapping member avatars, "3 members · Olena is the teacher", and a
   "5 new" chip when something arrived since the last visit.
2. **Shared folder page** — header with name, members, role chip; collections inside with "added by";
   a small activity strip ("Olena added 12 words to Phrasal verbs · 2 h ago"); Invite button.
3. **Invite sheet** — QR + Copy link, choose "Can edit" / "Can learn", expiry; for Class mode a note that
   learners decide themselves whether to share progress.
4. **Join sheet** (after scanning) — folder name, owner, what will be shared, "Your name", "Share my progress with
   Olena" (unchecked), Join.
5. **Teacher: how the class is doing** — per collection: words most students mark hard, who has not opened it this
   week; tap a word to see "4 of 6 students find it hard".
6. **Suggestions inbox** (Class mode) — "Max suggests: *bring about*, cause to happen" with Add / Edit / Decline.

## Server shape (Cloudflare Worker + D1), rough

- `shared_folders (id, name, mode, owner_token_hash, created_at)`
- `folder_members (folder_id, member_id, token_hash, role, display_name, shares_progress, joined_at, removed_at)`
- `folder_pages (folder_id, page_id, order, added_by)` — the collections are the existing shared pages
- `folder_events (folder_id, seq, kind, actor, page_id, row_id, at)` — one feed for the whole folder, so one poll
  per folder instead of one per collection
- `member_progress (folder_id, member_id, page_id, row_id, status, updated_at)` — only when shared
- `suggestions (folder_id, id, member_id, page_id, row_json, state)`

The app side: the page watcher grows into a **folder watcher** (one `/f/<id>/changes?since=` call); a folder gets
`sharedFolderId`, `memberToken`, `role` (new domain fields → owner approval, rule 5).

## Open questions for the owner

1. Start with **Class only**, **Together only**, or both? (Class is closer to what clone already does.)
2. Should a learner be able to **leave and keep** the words as an ordinary folder? (Proposed: yes, like a clone
   whose original is gone.)
3. Progress sharing: per-word status only, or also "minutes learned this week"?
4. Size limits: max members (30?), max collections per folder (50?).
5. Is a teacher view on the **web page** (laptop in class) more important than in the app?
6. Moderation: can a learner's suggestion contain a picture?
7. Pricing / AI allowance: does the owner's AI allowance pay for AI words added to a shared folder?

## Risks

- **Identity without accounts**: a stolen invite link lets anyone in, so invites must expire and members must
  be removable.
- **Children's data**: progress sharing must be opt-in by the learner and visible ("Olena can see your progress").
- **Sync cost**: polling every 10 s × 30 students × N folders, so use one folder feed with `since=` and back off when
  the app is in the background.
- **Merge pain in Together mode**: keep edits row-level, never whole-collection overwrites.

## Smallest first step (if we go)

Class mode, owner-only edits: "Share folder" → every collection in it is published, members join by QR and get
live clones of the whole folder (new collections arrive automatically). No progress sharing, no suggestions yet.
This reuses about 80% of clone-shared-collection.
