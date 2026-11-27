import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/models/word_status.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/session_size.dart';
import 'package:flutter_vocabulary_app/features/learn/session/leitner.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_config.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_review.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_scheduler.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_status.dart';

/// fsrs-statuses (owner 2026-11-27): sessions, the 04:00 learning day, the
/// pure status rules, the mastered promotion, the fully-learned overrides,
/// the queue and the move from Leitner boxes.

const config = SrsConfig();
const again = SelfRating.dontRemember, hard = SelfRating.hard, good = SelfRating.medium, easy = SelfRating.easy;
final t0 = DateTime.utc(2026, 1, 1, 10);

ReviewEvent at(SelfRating r, Duration d) => ReviewEvent(r, t0.add(d));
CardState card({SrsState state = SrsState.review, double stability = 10, DateTime? masteredAt}) =>
    CardState(state: state, stability: stability, difficulty: 5, due: t0, lastReview: t0, reps: 3, masteredAt: masteredAt);
const h = Duration(hours: 1), m = Duration(minutes: 1), d = Duration(days: 1);

/// [b] reviewed with every rating of [ratings] at [times] (no fuzzing).
WordBox run(List<(SelfRating, DateTime)> answers, {WordBox? start}) {
  final s = SrsScheduler(fuzzing: false);
  var b = start;
  for (final (r, t) in answers) {
    b = reviewWordBox(b, r, t, scheduler: s).box;
  }
  return b!;
}

void main() {
  group('sessions', () {
    test('answers under 60 min apart share a session; 60 min or more start a new one', () {
      final s = groupSessions([at(good, Duration.zero), at(good, m * 59), at(good, m * 118), at(good, m * 178)]);
      expect(s.map((x) => x.length), [3, 1]);
    });
    test('the events are sorted first', () {
      final s = groupSessions([at(good, h * 2), at(again, Duration.zero)]);
      expect(s.length, 2);
      expect(s.first.single.rating, again);
    });
    test('a clean session has only Medium and Easy', () {
      expect(isClean([at(good, Duration.zero), at(easy, m)]), isTrue);
      expect(isClean([at(good, Duration.zero), at(hard, m)]), isFalse);
    });
  });

  group('learning day', () {
    test('starts at 04:00 local time', () {
      expect(learningDayStart(DateTime(2026, 3, 10, 4)), DateTime(2026, 3, 10, 4));
      expect(learningDayStart(DateTime(2026, 3, 10, 23, 59)), DateTime(2026, 3, 10, 4));
    });
    test('before 04:00 still belongs to the day before', () {
      expect(learningDayStart(DateTime(2026, 3, 10, 3, 59)), DateTime(2026, 3, 9, 4));
      expect(learningDayEnd(DateTime(2026, 3, 10, 3, 59)), DateTime(2026, 3, 10, 4));
    });
    test('a review-state word due later today is due now; one due after 04:00 tomorrow is not', () {
      final now = DateTime(2026, 3, 10, 9);
      final b = WordBox()
        ..reps = 1
        ..historyAt = [now.toUtc()]
        ..historyRatings = [3]
        ..fsrsState = SrsState.review.index
        ..dueAt = DateTime(2026, 3, 10, 20).toUtc();
      expect(isDue(b, now), isTrue);
      b.dueAt = DateTime(2026, 3, 11, 4).toUtc();
      expect(isDue(b, now), isFalse);
      expect(isDue(b, DateTime(2026, 3, 11, 4)), isTrue);
    });
    test('a word in its learning steps is due only once its time passed', () {
      final now = DateTime(2026, 3, 10, 9);
      final b = WordBox()
        ..reps = 1
        ..historyAt = [now.toUtc()]
        ..historyRatings = [1]
        ..fsrsState = SrsState.learning.index
        ..dueAt = now.add(m * 10).toUtc();
      expect(isDue(b, now), isFalse);
      expect(isDue(b, now.add(m * 10)), isTrue);
    });
  });

  group('computeStatus', () {
    test('no reviews → new word', () {
      expect(computeStatus(CardState(due: t0), const []), WordStatus.newWord);
    });
    test('first session: I don\'t remember, I don\'t remember, Medium → learned', () {
      expect(
          computeStatus(card(state: SrsState.learning),
              [at(again, Duration.zero), at(again, m), at(good, m * 11)]),
          WordStatus.learned);
    });
    test('first session ending on Hard → still new', () {
      expect(computeStatus(card(state: SrsState.learning), [at(good, Duration.zero), at(hard, m)]), WordStatus.newWord);
    });
    test('2+ sessions, last answer Hard → not learned', () {
      expect(computeStatus(card(), [at(good, Duration.zero), at(hard, d)]), WordStatus.notLearned);
    });
    test('2+ sessions, relearning → not learned even after Medium', () {
      expect(computeStatus(card(state: SrsState.relearning), [at(good, Duration.zero), at(good, d)]),
          WordStatus.notLearned);
    });
    test('2+ sessions, two I don\'t remember in the last 5 → not learned', () {
      expect(
          computeStatus(card(), [at(again, Duration.zero), at(good, d), at(again, d * 2), at(good, d * 2 + m)]),
          WordStatus.notLearned);
    });
    test('3 sessions (gaps ≥ 1 h), last two clean → fully learned', () {
      expect(computeStatus(card(), [at(hard, Duration.zero), at(good, h), at(easy, h * 2)]), WordStatus.fullyLearned);
    });
    test('3 reviews within 30 minutes (one session) → not fully learned', () {
      expect(computeStatus(card(), [at(good, Duration.zero), at(good, m * 15), at(good, m * 30)]), WordStatus.learned);
    });
    test('masteredAt set → mastered, whatever the history', () {
      expect(computeStatus(card(masteredAt: t0), [at(again, Duration.zero)]), WordStatus.mastered);
    });
  });

  group('reviews', () {
    test('fully learned, then I don\'t remember → not learned; Medium in the same session → learned', () {
      final start = DateTime.utc(2026, 1, 1, 10);
      var b = run([(good, start), (good, start.add(d * 2)), (good, start.add(d * 6))]);
      expect(b.status, WordStatus.fullyLearned);
      final t = start.add(d * 20);
      b = run([(again, t)], start: b);
      expect(b.status, WordStatus.notLearned);
      b = run([(good, t.add(m * 10))], start: b);
      expect(b.status, WordStatus.learned);
    });
    test('the first time fully learned: fullyLearnedAt set, due clamped to 3–7 days', () {
      final start = DateTime.utc(2026, 1, 1, 10);
      // Tight sessions keep FSRS's own interval short: clamped up to 3 days.
      final b = run([(good, start), (good, start.add(h)), (good, start.add(h * 2))]);
      expect(b.status, WordStatus.fullyLearned);
      expect(b.fullyLearnedAt, start.add(h * 2));
      final gap = b.dueAt.difference(start.add(h * 2));
      expect(gap, greaterThanOrEqualTo(d * 3));
      expect(gap, lessThanOrEqualTo(d * 7));
      // Long gaps make FSRS's interval long: clamped down to 7 days.
      final late = start.add(d * 60);
      final c = run([(easy, start), (easy, start.add(d * 20)), (easy, late)]);
      expect(c.status, WordStatus.fullyLearned);
      expect(c.dueAt.difference(late), d * 7);
    });
    test('while fully learned, never due sooner than 3 days', () {
      final start = DateTime.utc(2026, 1, 1, 10);
      var b = run([(good, start), (good, start.add(h)), (good, start.add(h * 2))]);
      final t = start.add(h * 2 + m * 61);
      b = run([(hard, t)], start: b);
      // Hard breaks the clean run: no longer fully learned, no floor.
      expect(b.status, isNot(WordStatus.fullyLearned));
      final c = run([(good, start), (good, start.add(h)), (good, start.add(h * 2)), (good, start.add(h * 3))]);
      expect(c.status, WordStatus.fullyLearned);
      expect(c.dueAt.difference(start.add(h * 3)), greaterThanOrEqualTo(d * 3));
    });
    test('a review appends to the history and writes a log with the box before', () {
      final r = reviewWordBox(null, good, t0, scheduler: SrsScheduler(fuzzing: false));
      expect(r.box.historyRatings, [3]);
      expect(r.box.reps, 1);
      expect(r.log.rating, 3);
      expect(r.log.before, '');
      expect(r.log.stateBefore, SrsState.newCard.index);
      expect(r.log.reviewedAt, t0);
    });
  });

  group('mastered', () {
    // 5 clean sessions, the last 30 days after the one before.
    List<ReviewEvent> history({Duration lastGap = const Duration(days: 30), SelfRating third = good}) => [
          at(good, Duration.zero),
          at(good, d * 3),
          at(third, d * 10),
          at(good, d * 20),
          at(good, d * 20 + lastGap),
        ];
    final strong = card(stability: 150);
    test('all conditions met → mastered', () {
      expect(shouldMaster(WordStatus.fullyLearned, strong, history()), isTrue);
    });
    test('not fully learned → not mastered', () {
      expect(shouldMaster(WordStatus.learned, strong, history()), isFalse);
    });
    test('fewer than 5 sessions → not mastered', () {
      expect(shouldMaster(WordStatus.fullyLearned, strong, history().sublist(1)), isFalse);
    });
    test('one of the last 3 sessions not clean → not mastered', () {
      expect(shouldMaster(WordStatus.fullyLearned, strong, history(third: hard)), isFalse);
    });
    test('last session under 21 days after the one before → not mastered', () {
      expect(shouldMaster(WordStatus.fullyLearned, strong, history(lastGap: d * 20)), isFalse);
    });
    test('stability under 120 days → not mastered', () {
      expect(shouldMaster(WordStatus.fullyLearned, card(stability: 119), history()), isFalse);
    });
    test('a review meeting every condition sets masteredAt and the status', () {
      final events = history().sublist(0, 4);
      final b = WordBox()
        ..rowId = 'r'
        ..word = 'w'
        ..reps = 4
        ..fsrsState = SrsState.review.index
        ..stability = 200
        ..difficulty = 3
        ..lastReviewAt = events.last.at
        ..dueAt = events.last.at.add(d * 100)
        ..status = WordStatus.fullyLearned
        ..fullyLearnedAt = events[2].at
        ..historyAt = [for (final e in events) e.at]
        ..historyRatings = [for (final e in events) fsrsRatingOf(e.rating)];
      final now = events.last.at.add(d * 30);
      final r = reviewWordBox(b, easy, now, scheduler: SrsScheduler(fuzzing: false));
      expect(r.box.status, WordStatus.mastered);
      expect(r.box.masteredAt, now);
      expect(statusOf(r.box), WordStatus.mastered);
    });
    test('a mastered word is never due and never in the queue', () {
      final w = WordPair(word: 'cat', translation: 'кіт')..rowId = 'm';
      final box = WordBox()
        ..rowId = 'm'
        ..word = 'cat'
        ..reps = 5
        ..historyAt = [t0]
        ..historyRatings = [4]
        ..fsrsState = SrsState.review.index
        ..dueAt = t0
        ..masteredAt = t0
        ..status = WordStatus.mastered;
      expect(isDue(box, t0.add(d * 400)), isFalse);
      expect(pickSessionWords([w], [box], 6, t0.add(d * 400), Random(1)), isEmpty);
    });
  });

  group('queue', () {
    WordPair w(String id) => WordPair(word: id, translation: id)..rowId = id;
    WordBox box(String id, DateTime due) => WordBox()
      ..rowId = id
      ..word = id
      ..reps = 1
      ..historyAt = [t0]
      ..historyRatings = [3]
      ..fsrsState = SrsState.review.index
      ..dueAt = due;
    test('due words first, then at most newLeft new words, then the rest', () {
      final words = [w('a'), w('b'), w('n1'), w('n2'), w('n3'), w('l')];
      final now = t0.add(d * 10);
      final boxes = [box('a', t0.add(d * 2)), box('b', t0.add(d)), box('l', t0.add(d * 30))];
      final picked = pickSessionWords(words, boxes, 4, now, Random(3), newLeft: 1);
      expect(picked.map((x) => x.rowId).toSet(), {'a', 'b', 'l', ...picked.where((x) => x.rowId.startsWith('n')).map((x) => x.rowId)});
      expect(picked.where((x) => x.rowId.startsWith('n')).length, 1);
      expect(pickSessionWords(words, boxes, 2, now, Random(3)).map((x) => x.rowId).toSet(), {'a', 'b'});
    });
    test('no new words left → none taken', () {
      final picked = pickSessionWords([w('n1'), w('n2')], const [], 6, t0, Random(1), newLeft: 0);
      expect(picked, isEmpty);
    });
  });

  group('move from Leitner boxes', () {
    WordBox legacy(int box, String rating) => WordBox()
      ..rowId = 'r'
      ..word = 'w'
      ..box = box
      ..dueAt = DateTime(2026, 3, 12)
      ..lastRating = rating;
    test('review state, stability = old interval, difficulty 5, due at 04:00 of the old day', () {
      final b = migrateBox(legacy(3, 'medium'));
      expect(b.fsrsState, SrsState.review.index);
      expect(b.stability, 4);
      expect(b.difficulty, 5);
      expect(b.dueAt.toLocal(), DateTime(2026, 3, 12, 4));
      expect(b.historyRatings, [3]);
    });
    test('Medium or Easy start as learned; I don\'t remember or Hard as new', () {
      expect(statusOf(legacy(2, 'easy')), WordStatus.learned);
      expect(statusOf(legacy(2, 'medium')), WordStatus.learned);
      expect(statusOf(legacy(1, 'dontRemember')), WordStatus.newWord);
      expect(statusOf(legacy(1, 'hard')), WordStatus.newWord);
      expect(statusOf(legacy(2, '')), WordStatus.learned);
    });
    test('a box already on FSRS is left alone', () {
      final b = migrateBox(legacy(3, 'medium'));
      expect(identical(migrateBox(b), b), isTrue);
    });
  });

  group('captions', () {
    test('a new word shows the learning steps and FSRS intervals', () {
      final now = DateTime.utc(2026, 1, 1, 10);
      expect(intervalLabel(null, again, now), '1 min');
      expect(intervalLabel(null, hard, now), '5 min');
      expect(intervalLabel(null, good, now), '10 min');
      expect(intervalLabel(null, easy, now), endsWith(' d'));
    });
    test('formatInterval', () {
      expect(formatInterval(const Duration(seconds: 20)), '1 min');
      expect(formatInterval(m * 10), '10 min');
      expect(formatInterval(h * 5), '5 h');
      expect(formatInterval(d * 4), '4 d');
      expect(formatInterval(d * 65), '2 mo');
      expect(formatInterval(d * 548), '1.5 y');
    });
  });
}
