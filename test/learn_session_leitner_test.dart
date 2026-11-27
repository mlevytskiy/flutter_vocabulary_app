import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/features/learn/session/leitner.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';

/// learn-redesign T3: the pure Leitner rules (AC-12, AC-13, AC-15, AC-22).
void main() {
  final now = DateTime(2026, 10, 23, 15, 30);
  final today = DateTime(2026, 10, 23);

  WordPair row(String id, String word) => WordPair(word: word, rowId: id);

  WordBox box(String id, String word, int n,
          {DateTime? dueAt, String lastUpDay = ''}) =>
      WordBox()
        ..rowId = id
        ..word = word
        ..box = n
        ..dueAt = dueAt ?? today
        ..lastUpDay = lastUpDay;

  group('boxKey / boxOf', () {
    test('boxKey trims and lower-cases', () {
      expect(boxKey('  Apple '), 'apple');
    });

    test('boxOf matches by row id and normalised word', () {
      final b = box('r1', 'apple', 3);
      expect(boxOf([b], row('r1', ' Apple')), same(b));
    });

    test('boxOf returns null for another row or a changed word', () {
      final b = box('r1', 'apple', 3);
      expect(boxOf([b], row('r2', 'apple')), isNull);
      expect(boxOf([b], row('r1', 'pear')), isNull);
    });
  });

  group('isDue', () {
    test('a new word (no box) is not due', () {
      expect(isDue(null, now), isFalse);
    });

    test('an old box is due by the learning day of its due date', () {
      expect(isDue(box('r', 'a', 1, dueAt: DateTime(2026, 10, 23)), now), isTrue);
      expect(isDue(box('r', 'a', 1, dueAt: DateTime(2026, 10, 20)), now), isTrue);
      expect(isDue(box('r', 'a', 1, dueAt: DateTime(2026, 10, 24)), now), isFalse);
    });
  });

  group('applySession on FSRS (AC-13, fsrs-statuses)', () {
    test('a new clean word is reviewed as Medium, known well, with a log', () {
      final r = row('r1', 'apple');
      final result = applySession(const [], {r: WordOutcome.clean}, now);
      final b = result.boxes.single;
      expect(b.rowId, 'r1');
      expect(b.word, 'apple');
      expect(b.historyRatings, [3]);
      expect(result.moves.single.state, WordState.knownWell);
      expect(result.moves.single.before, isNull);
      expect(result.logs.single.rating, 3);
      expect(result.logs.single.rowId, 'r1');
    });

    test('a miss without a rating counts as I don\'t remember, a hint as Hard', () {
      final a = row('a', 'apple'), b = row('b', 'pear');
      final result = applySession(const [], {a: WordOutcome.missed, b: WordOutcome.hinted}, now);
      final byRow = {for (final x in result.boxes) x.rowId: x.historyRatings.single};
      expect(byRow, {'a': 1, 'b': 2});
      expect(result.moves.map((m) => m.state), everyElement(WordState.isNew));
    });

    test('a rated flagged word is reviewed by its rating; Easy after a mistake counts as Medium', () {
      final a = row('a', 'apple'), b = row('b', 'pear');
      final result = applySession(const [], {a: WordOutcome.missed, b: WordOutcome.hinted}, now, ratings: {
        a: (rating: SelfRating.easy, side: 'en'),
        b: (rating: SelfRating.easy, side: 'uk'),
      });
      final byRow = {for (final x in result.boxes) x.rowId: x};
      expect(byRow['a']!.historyRatings, [3]);
      expect(byRow['a']!.lastCheckSide, 'en');
      expect(byRow['b']!.historyRatings, [4]);
      expect(result.moves.firstWhere((m) => m.rowId == 'a').rating, SelfRating.easy);
    });

    test('an unused word keeps its box and writes no log (AC-22)', () {
      final kept = box('r1', 'apple', 3, dueAt: DateTime(2026, 10, 25));
      final result = applySession([kept], {row('r1', 'apple'): WordOutcome.unused}, now);
      expect(result.boxes.single.box, 3);
      expect(result.boxes.single.dueAt, DateTime(2026, 10, 25));
      expect(result.logs, isEmpty);
      expect(result.moves.single.state, WordState.unused);
    });

    test('an edited English word starts again as new (AC-15)', () {
      final r = row('r1', 'pear');
      final result = applySession([box('r1', 'apple', 4)], {r: WordOutcome.clean}, now);
      expect(result.boxes.single.word, 'pear');
      expect(result.boxes.single.historyRatings, [3]);
      expect(result.moves.single.before, isNull);
    });

    test('boxes of rows that are gone are pruned (AC-15)', () {
      final result = applySession(
        [box('r1', 'apple', 2), box('gone', 'pear', 3)],
        {row('r1', 'apple'): WordOutcome.clean},
        now,
        liveRowIds: {'r1'},
      );
      expect(result.boxes.map((b) => b.rowId), ['r1']);
    });

    test('boxes not in the session are kept as they are', () {
      final other = box('r2', 'pear', 3, dueAt: DateTime(2026, 11, 1));
      final result = applySession([other], {row('r1', 'apple'): WordOutcome.clean}, now);
      final kept = result.boxes.firstWhere((b) => b.rowId == 'r2');
      expect(kept.box, 3);
      expect(kept.dueAt, DateTime(2026, 11, 1));
    });

    test('an old box moves to FSRS before its review; inputs are not mutated', () {
      final original = box('r1', 'apple', 2)..lastRating = 'medium';
      final r = row('r1', 'apple');
      final result = applySession([original], {r: WordOutcome.clean}, now);
      expect(original.reps, 0);
      expect(original.box, 2);
      final b = result.boxes.single;
      expect(b.reps, 2, reason: 'one imported review plus this one');
      expect(b.historyRatings, [3, 3]);
      expect(result.moves.single.before!.box, 2);
    });
  });

  group('nextReviewText (AC-12)', () {
    test('today, tomorrow, in N days', () {
      expect(nextReviewText(DateTime(2026, 10, 23), now), 'today');
      expect(nextReviewText(DateTime(2026, 10, 20), now), 'today');
      expect(nextReviewText(DateTime(2026, 10, 24), now), 'tomorrow');
      expect(nextReviewText(DateTime(2026, 10, 27), now), 'in 4 days');
      expect(nextReviewText(DateTime(2026, 11, 8), now), 'in 16 days');
    });
  });
}
