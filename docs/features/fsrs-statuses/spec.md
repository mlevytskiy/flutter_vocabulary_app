---
status: built
owner: Maksym
updated_at: "2026-11-27"
---

# FSRS spaced repetition and word statuses — spec

Owner decisions of 2026-11-27 (chat): use the `fsrs` package (2.0.1, pinned) behind our own
wrapper; stay on Isar (no drift); extend `WordBox` instead of a separate card table; FSRS
**replaces** the Leitner boxes everywhere; the new statuses replace learning-progress's
"know / know very well" rules; English strings like the rest of the app.

## 1. Scheduler

`lib/features/learn/srs/srs_scheduler.dart` (`SrsScheduler`) is the only file that imports
`package:fsrs`. `review(CardState, SelfRating, nowUtc)` and `previewDueDates(...)`.
`SrsConfig` (`srs_config.dart`) holds every number: retention 0.90, learning steps 1 min /
10 min, relearning 10 min, max interval 36500 days, fuzzing on, 04:00 day start, the status
thresholds (60 min session gap, 3 / 2 / 5 / 3 sessions, 21 days, 120 days stability), the
fully-learned overrides (3–7 days) and 15 new words per learning day. All stored times are UTC.

Buttons → ratings: I don't remember = again, Hard = hard, Medium = good, Easy = easy. Easy right
after a mistake still counts as Medium (self-check-cards AC-06, kept).

## 2. Data

- `WordBox` (embedded in `WordCollection.boxes`, one per word of a collection) gets the FSRS card
  (`fsrsState`, `step`, `stability`, `difficulty`, `reps`, `lapses`, `lastReviewAt`, `dueAt`),
  `status`, `fullyLearnedAt`, `masteredAt`, and the review history `historyAt` /
  `historyRatings`. The history mirrors the logs so `rateBox` stays pure and in-memory screens
  get the right status at once.
- `ReviewLog` (new Isar collection): one row per answer — collectionId, rowId, word key, rating
  1–4, reviewedAt (UTC), durationMs (0: not measured yet), the box before as JSON, the FSRS state
  before, scheduledDays, elapsedDays, `imported`. Written in the same transaction as the box by
  `CollectionStore.updateWithLogs`.
- Undo: `CollectionStore.undoLastReview(collectionId, rowId)` restores the box from the newest
  log's snapshot (no box when the word was new) and deletes that log. No UI yet.
- Study again: `CollectionStore.resetProgress(collectionId, rowId)` drops the box (the word is
  new again; its logs stay).

## 3. Statuses

`computeStatus(CardState, List<ReviewEvent>, SrsConfig)` (`srs_status.dart`), pure, rules
top-down as in the task: Mastered (masteredAt set) → Fully learned (≥ 3 sessions, last 2 clean)
→ Not learned (≥ 2 sessions and last answer negative, or relearning, or ≥ 2 I don't remember in
the last 5 answers) → Learned (last answer Medium/Easy) → New. `shouldMaster` checks the
promotion after every review (fully learned, ≥ 5 sessions, last 3 clean, last session ≥ 21 days
after the one before, stability ≥ 120 days). Order per review (`reviewWordBox`): FSRS → append
history → status → mastered check → overrides → one write with the log.

Overrides: the first time fully learned, `fullyLearnedAt = now` and the due date is clamped to
3–7 days; while fully learned, never sooner than 3 days. Mastered words are never due and are
left out of every queue (the flow's cards and exercises, the older sessions, the review words
from other collections).

## 4. Queue

Session words (`pickSessionWords` in `flow/session_size.dart`): due words, soonest due first; then
new words, at most `15 − new words already started this learning day` (counted from the logs
over all collections, imported logs excluded); then the rest, soonest due first.

## 5. Moving the old boxes

At `CollectionStore.open`, once, every box without FSRS data (`reps == 0`, no history) becomes a
review-state card: stability = its old interval (1/2/4/8/16 days), difficulty 5, due 04:00 of its
old due day, one history entry and one imported `ReviewLog` from `lastRating` (Medium → good,
Easy → easy, I don't remember → again, Hard → hard; none → good from box 2, hard in box 1). So a
word last rated Medium or Easy starts as Learned. The same move also runs on read
(`migrateBox`), so a box from an old JSON file works too.

## 6. Look (approved, see docs/approved-changes.md)

Interval captions under the four buttons instead of "Box N"; status names in the session
results ("Learned → Fully learned"); progress pages unchanged in look, new rules behind them.

## 7. Assumptions

1. **Due by learning day.** A review-state word is due once its due date is before the end of
   the current learning day (next 04:00); a word in its learning/relearning steps (minutes) only
   once its due time has passed. (The task said `due <= now`; with day-long intervals that
   would hide a word due at 18:00 from a 09:00 session. Same idea as Anki.)
2. **Sessions in the app.** In a Learn session a word is rated once per card, and the recall
   cards' "I don't remember brings it back 3 cards later" stays as the in-session learning step.
3. **Old exercises and talk.** A clean word is reviewed as Medium, a hinted one as Hard, a missed
   one as I don't remember — also when it was never self-checked (it used to keep its box).
4. **Preview captions** use FSRS without fuzzing, so the real interval can differ by a day or so.
5. **The `box` and `lastUpDay` fields** stay in the model only to move old boxes; nothing writes
   them any more.
6. A word's review logs stay when its collection is erased (harmless; a later cleanup).

## 8. Open

- **Study again** has no UI entry: the Words screen word popup has no action row to put it in
  without a new layout. `resetProgress` is ready for it.
- **Undo** has no UI: the flow's pager does not re-rate a card looked at again.
- **Home screen counts** of due and new words: there is no home screen; the progress page
  already shows "N are waiting for a review today". A new-words count needs a place.
- **Status breakdown** on the progress page (optional in the task) not built.
- `durationMs` is written as 0; the cards do not time the answer yet.
