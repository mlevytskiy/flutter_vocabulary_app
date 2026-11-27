import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/models/review_log.dart';
import '../../../core/models/word_box.dart';
import '../../../core/models/word_status.dart';
import '../session/self_check.dart' show SelfRating;
import 'srs_config.dart';
import 'srs_scheduler.dart';
import 'srs_status.dart';

/// A word's review as the app runs it (fsrs-statuses spec §4–§5): FSRS moves
/// the card, the answer joins the history, the status is worked out again,
/// the fully-learned overrides clamp the due date and a mastered promotion is
/// checked. Pure: the caller writes the box and the log in one transaction.

/// The scheduler every review uses. Tests may swap in a seeded one.
@visibleForTesting
SrsScheduler srsScheduler = SrsScheduler();

final _preview = SrsScheduler.preview();

/// Days between reviews for an old Leitner box 1–5: 1, 2, 4, 8, 16.
int _leitnerDays(int box) => 1 << (box.clamp(1, 5) - 1);

/// A box written before FSRS: it has no reviews counted.
bool isLegacyBox(WordBox b) {
  // A box saved before FSRS reads Isar's null markers for the FSRS numbers
  // (min long, NaN), not 0: repair them first (fix 2026-11-27).
  final r = b.repaired();
  return r.reps == 0 && r.historyAt.isEmpty;
}

/// The FSRS rating an old box's last rating stands for: Medium → good, Easy
/// → easy, I don't remember → again, Hard → hard; none → good from box 2,
/// hard in box 1.
int legacyRating(WordBox b) => switch (b.lastRating) {
      'medium' => 3,
      'easy' => 4,
      'dontRemember' => 1,
      'hard' => 2,
      _ => b.box >= 2 ? 3 : 2,
    };

/// [b] moved from a Leitner box to an FSRS card (spec §9 of fsrs-statuses):
/// review state, stability the box's interval in days, difficulty 5, due at
/// 04:00 of its old due day, last review that many days before, and one
/// history entry with [legacyRating]. A box already on FSRS is returned as
/// it is. Never changes [b].
WordBox migrateBox(WordBox b, [SrsConfig config = const SrsConfig()]) {
  if (!isLegacyBox(b)) return b;
  final days = _leitnerDays(b.box);
  final d = b.dueAt.toLocal();
  final due = DateTime(d.year, d.month, d.day, config.dayStartHour);
  final last = DateTime(d.year, d.month, d.day - days, 12).toUtc();
  final out = b.repaired()
    ..fsrsState = SrsState.review.index
    ..step = -1
    ..stability = days.toDouble()
    ..difficulty = 5
    ..reps = 1
    ..lapses = 0
    ..dueAt = due.toUtc()
    ..lastReviewAt = last
    ..historyAt = [last]
    ..historyRatings = [legacyRating(b)];
  out.status = computeStatus(cardOf(out), eventsOf(out), config);
  return out;
}

/// The FSRS card of [b] (null: a new card due now).
CardState cardOf(WordBox? b, [DateTime? now]) {
  if (b == null) return CardState(due: (now ?? DateTime.now()).toUtc());
  b = b.repaired();
  return CardState(
    state: SrsState.values[b.fsrsState.clamp(0, 3)],
    step: b.step < 0 ? null : b.step,
    stability: b.stability > 0 ? b.stability : null,
    difficulty: b.difficulty > 0 ? b.difficulty : null,
    due: b.dueAt.toUtc(),
    lastReview: b.lastReviewAt?.toUtc(),
    reps: b.reps,
    lapses: b.lapses,
    masteredAt: b.masteredAt,
  );
}

/// The review history of [b], oldest first.
List<ReviewEvent> eventsOf(WordBox? b) => b == null
    ? const []
    : [
        for (var i = 0; i < b.historyAt.length && i < b.historyRatings.length; i++)
          ReviewEvent(selfRatingOf(b.historyRatings[i]), b.historyAt[i].toUtc()),
      ];

/// The status of [b]: new for no box; an old box is moved first.
WordStatus statusOf(WordBox? b) => b == null ? WordStatus.newWord : migrateBox(b).status;

/// Whether [b] is mastered (out of every review queue).
bool isMastered(WordBox? b) => b != null && b.masteredAt != null;

/// Whether [b] is due at [now] (spec §6): never for a new word (no box) or a
/// mastered one; a review-state word by the end of the learning day; a word
/// in its learning or relearning steps once its due time passed.
bool isDueBox(WordBox? b, DateTime now, [SrsConfig config = const SrsConfig()]) {
  if (b == null) return false;
  final m = migrateBox(b, config);
  if (m.masteredAt != null) return false;
  if (m.fsrsState == SrsState.review.index) {
    return m.dueAt.isBefore(learningDayEnd(now, config));
  }
  return !m.dueAt.isAfter(now);
}

/// [before] (null: a new word) reviewed with [rating] at [now] (spec §4,
/// §5). Returns the new box (rowId, word and side copied from [before]; the
/// caller sets them for a new word) and its log (collectionId and rowId left
/// for the caller). Never changes [before].
({WordBox box, ReviewLog log}) reviewWordBox(
  WordBox? before,
  SelfRating rating,
  DateTime now, {
  SrsScheduler? scheduler,
  SrsConfig config = const SrsConfig(),
  int durationMs = 0,
}) {
  final nowUtc = now.toUtc();
  final start = before == null ? null : migrateBox(before, config);
  final card = cardOf(start, nowUtc);
  final result = (scheduler ?? srsScheduler).review(card, rating, nowUtc);
  final events = [...eventsOf(start), ReviewEvent(rating, nowUtc)];
  var next = result.card;
  var status = computeStatus(next, events, config);
  var fullyAt = start?.fullyLearnedAt;
  var masteredAt = start?.masteredAt;
  if (status == WordStatus.fullyLearned) {
    if (shouldMaster(status, next, events, config)) {
      masteredAt = nowUtc;
      status = WordStatus.mastered;
    } else {
      final interval = next.due.difference(nowUtc);
      final min = config.fullyLearnedMinInterval;
      if (fullyAt == null) {
        fullyAt = nowUtc;
        final max = config.fullyLearnedFirstMaxInterval;
        final clamped = interval < min ? min : (interval > max ? max : interval);
        next = next.copyWith(due: nowUtc.add(clamped));
      } else if (interval < min) {
        next = next.copyWith(due: nowUtc.add(min));
      }
    }
  }
  final box = (start?.copy() ?? WordBox())
    ..fsrsState = next.state.index
    ..step = next.step ?? -1
    ..stability = next.stability ?? 0
    ..difficulty = next.difficulty ?? 0
    ..reps = next.reps
    ..lapses = next.lapses
    ..lastReviewAt = nowUtc
    ..dueAt = next.due
    ..status = status
    ..fullyLearnedAt = fullyAt
    ..masteredAt = masteredAt
    ..historyAt = [for (final e in events) e.at]
    ..historyRatings = [for (final e in events) fsrsRatingOf(e.rating)]
    ..lastRating = rating.name;
  final log = ReviewLog()
    ..word = box.word
    ..rowId = box.rowId
    ..rating = fsrsRatingOf(rating)
    ..reviewedAt = nowUtc
    ..durationMs = durationMs
    ..before = before == null ? '' : jsonEncode(before.toJson())
    ..stateBefore = card.state.index
    ..scheduledDays = next.due.difference(nowUtc).inMinutes / Duration.minutesPerDay
    ..elapsedDays = result.elapsedDays;
  return (box: box, log: log);
}

/// The imported log of an old box moved to FSRS (its one history entry).
ReviewLog importedLog(WordBox legacy, WordBox moved) => ReviewLog()
  ..rowId = moved.rowId
  ..word = moved.word
  ..rating = moved.historyRatings.first
  ..reviewedAt = moved.historyAt.first
  ..before = jsonEncode(legacy.toJson())
  ..stateBefore = 0
  ..scheduledDays = moved.dueAt.difference(moved.historyAt.first).inMinutes / Duration.minutesPerDay
  ..imported = true;

/// The caption under a rating button: how long until the word comes back if
/// [rating] is pressed now, "1 min", "10 min", "3 h", "4 d", "2 mo", "1.5 y".
String intervalLabel(WordBox? b, SelfRating rating, DateTime now) {
  final due = reviewWordBox(b, rating, now, scheduler: _preview).box.dueAt;
  return formatInterval(due.difference(now.toUtc()));
}

/// [d] as a short interval: minutes under an hour, hours under a day, days
/// under a month, months under a year, then years.
String formatInterval(Duration d) {
  final minutes = d.inMinutes < 1 ? 1 : d.inMinutes;
  if (minutes < 60) return '$minutes min';
  if (d.inHours < 24) return '${d.inHours} h';
  final days = (d.inMinutes / Duration.minutesPerDay).round();
  if (days < 30) return '$days d';
  if (days < 365) return '${(days / 30).round()} mo';
  final years = days / 365;
  return years >= 10 ? '${years.round()} y' : '${years.toStringAsFixed(1).replaceAll('.0', '')} y';
}
