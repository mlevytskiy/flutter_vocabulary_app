import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_scheduler.dart';

/// learn-welcome T3: the pure self-check rules (AC-07, AC-08), on FSRS since
/// fsrs-statuses (owner 2026-11-27).
void main() {
  final now = DateTime(2026, 10, 30, 15, 30);
  final r = WordPair(word: ' Apple ', rowId: 'r1');

  WordBox box({String side = ''}) => WordBox()
    ..rowId = 'r1'
    ..word = 'apple'
    ..lastCheckSide = side;

  test('rateBox reviews the word with FSRS and sets id, key word and side', () {
    final b = rateBox(r, null, SelfRating.medium, now, side: 'en');
    expect(b.rowId, 'r1');
    expect(b.word, 'apple');
    expect(b.lastCheckSide, 'en');
    expect(b.lastRating, 'medium');
    expect(b.reps, 1);
    expect(b.fsrsState, SrsState.learning.index);
    expect(b.dueAt.difference(now.toUtc()), const Duration(minutes: 10));
  });

  test('Easy after a mistake counts as Medium', () {
    final mistake = rateBox(r, null, SelfRating.easy, now, side: 'uk', afterMistake: true);
    expect(mistake.lastRating, 'medium');
    expect(mistake.historyRatings, [3]);
    expect(rateBox(r, null, SelfRating.easy, now, side: 'uk').historyRatings, [4]);
  });

  test('rateBox never changes the box it is given', () {
    final before = rateBox(r, null, SelfRating.medium, now, side: 'uk');
    final copy = before.toJson();
    rateBox(r, before, SelfRating.dontRemember, now.add(const Duration(minutes: 20)), side: 'uk');
    expect(before.toJson(), copy);
  });

  test('nextSide', () {
    expect(nextSide(null), 'uk');
    expect(nextSide(box()), 'uk');
    expect(nextSide(box(side: 'en')), 'uk');
    expect(nextSide(box(side: 'uk')), 'en');
  });

  test('boxLabel shows the interval a button leads to', () {
    expect(boxLabel(null, SelfRating.dontRemember, now), '1 min');
    expect(boxLabel(null, SelfRating.medium, now), '10 min');
    expect(boxLabel(null, SelfRating.easy, now, afterMistake: true), '10 min');
  });
}
