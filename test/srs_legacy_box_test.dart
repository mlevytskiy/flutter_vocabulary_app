import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_status.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_review.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_scheduler.dart';

/// A box saved before FSRS, as Isar reads it back: the FSRS whole numbers
/// are Isar's null long and the decimals NaN (fix 2026-11-27: the recall
/// card's interval caption crashed on jsonEncode(NaN), and such boxes were
/// never moved to FSRS because `reps` was not 0).
WordBox isarLegacy() => WordBox()
  ..rowId = 'r1'
  ..word = 'come across'
  ..box = 3
  ..dueAt = DateTime(2026, 11, 26)
  ..lastRating = 'medium'
  ..fsrsState = -9223372036854775808
  ..step = -9223372036854775808
  ..reps = -9223372036854775808
  ..lapses = -9223372036854775808
  ..stability = double.nan
  ..difficulty = double.nan;

void main() {
  final now = DateTime(2026, 11, 27, 18);

  test('an Isar-read box from before FSRS counts as legacy and is moved', () {
    final b = isarLegacy();
    expect(isLegacyBox(b), isTrue);
    final m = migrateBox(b);
    expect(m.fsrsState, SrsState.review.index);
    expect(m.stability, 4);
    expect(m.difficulty, 5);
    expect(m.reps, 1);
    expect(m.lapses, 0);
    expect(m.status, WordStatus.learned);
  });

  test('its JSON encodes (no NaN) and the interval captions build', () {
    final b = isarLegacy();
    expect(() => jsonEncode(b.toJson()), returnsNormally);
    for (final r in SelfRating.values) {
      expect(() => boxLabel(b, r, now), returnsNormally);
    }
    final review = reviewWordBox(b, SelfRating.medium, now);
    expect(review.box.stability.isFinite, isTrue);
    expect(review.log.before, isNotEmpty);
  });

  test('a box on FSRS keeps its values when repaired', () {
    final fsrs = reviewWordBox(null, SelfRating.medium, now).box;
    final r = fsrs.repaired();
    expect(r.stability, fsrs.stability);
    expect(r.difficulty, fsrs.difficulty);
    expect(r.reps, fsrs.reps);
    expect(r.step, fsrs.step);
    expect(isLegacyBox(fsrs), isFalse);
  });
}
