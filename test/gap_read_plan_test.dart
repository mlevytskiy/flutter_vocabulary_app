import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_read_plan.dart';

/// gap-read (owner 2026-11-25): the plan of the gap card and the read cards.
void main() {
  const shared = "The new law will undermine workers' rights and reduce their wages.";
  const own = 'She felt a deep sense of accomplishment after the race.';
  final targets = <GapTarget>[
    (rowId: 'r1', word: 'undermine', sentence: shared, form: null),
    (rowId: 'r2', word: 'reduce', sentence: 'Try to reduce the noise.', form: null),
    (rowId: 'r3', word: 'accomplishment', sentence: own, form: null),
  ];
  const others = ['hesitate', 'abundant', 'reluctant', 'table', 'Reduce'];

  test('a sentence holding two words gets two gaps; the second word\'s own sentence is dropped', () {
    final plan = buildGapReadPlan(targets, others, Random(1));
    expect(plan.sentences.map((s) => s.full), [shared, own]);
    expect([for (final g in plan.sentences.first.gaps) (g.id, g.rowId, g.answer)], [
      (0, 'r1', 'undermine'),
      (1, 'r2', 'reduce'),
    ]);
    expect(plan.sentences.last.gaps.single.answer, 'accomplishment');
    final first = plan.sentences.first.pieces;
    expect((first.first as TextPiece).text, 'The new law will ');
    expect((first.last as TextPiece).text, ' their wages.');
  });

  test('the bank holds every answer once and three words that fit no gap', () {
    final plan = buildGapReadPlan(targets, others, Random(2));
    expect(plan.bank.length, 6);
    expect(plan.bank, containsAll(['undermine', 'reduce', 'accomplishment']));
    // "Reduce" equals an answer: never a word that fits no gap.
    expect(plan.bank.where((w) => w.toLowerCase() == 'reduce').length, 1);
    final extra = plan.bank.toSet().difference({'undermine', 'reduce', 'accomplishment'});
    expect(extra.length, 3);
    expect(['hesitate', 'abundant', 'reluctant', 'table'], containsAll(extra));
  });

  test('fewer other words: fewer extra chips', () {
    final plan = buildGapReadPlan(targets, const ['table'], Random(3));
    expect(plan.bank.length, 4);
  });

  test('the gap hides the form the sentence uses', () {
    final plan = buildGapReadPlan(const [
      (rowId: 'r1', word: 'undermine', sentence: 'Gossip undermines trust at work.', form: null),
    ], const [], Random(4));
    expect(plan.gaps.single.answer, 'undermines');
    expect(plan.bank, ['undermines']);
  });

  test('a word its sentence does not hold is left out; at most three words', () {
    final plan = buildGapReadPlan([
      (rowId: 'x', word: 'missing', sentence: 'Nothing to see here.', form: null),
      ...targets,
      (rowId: 'r4', word: 'table', sentence: 'Put it on the table.', form: null),
    ], const [], Random(5));
    expect(plan.gaps.map((g) => g.rowId), ['r1', 'r2', 'r3']);
  });

  test('one read card per sentence, covered 35–60% from a random side, tilted 5–13° either way', () {
    final sides = <CoverSide>{};
    final leans = <bool>{};
    for (var seed = 0; seed < 40; seed++) {
      final plan = buildGapReadPlan(targets, others, Random(seed));
      expect(plan.reads.map((r) => r.sentence), [shared, own]);
      for (final r in plan.reads) {
        expect(r.share, inInclusiveRange(minCover, maxCover));
        sides.add(r.side);
        expect(r.tilt.abs(), inInclusiveRange(minTilt, maxTilt));
        leans.add(r.tilt > 0);
      }
    }
    expect(sides, CoverSide.values.toSet());
    expect(leans, {true, false}, reason: 'the squirrel stands below or sits above the card');
  });

  test('the read cards of one plan never repeat a side + pose or a cover band (owner 2026-11-25)', () {
    const band = (maxCover - minCover) / gapReadWords;
    final threeSentences = [
      (rowId: 'a', word: 'alpha', sentence: 'The alpha test starts today.', form: null),
      (rowId: 'b', word: 'beta', sentence: 'A beta version is ready.', form: null),
      (rowId: 'c', word: 'gamma', sentence: 'Gamma rays are dangerous.', form: null),
    ];
    final firstLooks = <(CoverSide, bool)>{};
    for (var seed = 0; seed < 60; seed++) {
      final reads = buildGapReadPlan(threeSentences, others, Random(seed)).reads;
      expect(reads.length, 3);
      final looks = {for (final r in reads) (r.side, r.tilt < 0)};
      expect(looks.length, 3, reason: 'seed $seed: a side + pose repeats');
      final bands = {for (final r in reads) ((r.share - minCover) / band).floor().clamp(0, gapReadWords - 1)};
      expect(bands.length, 3, reason: 'seed $seed: two covers in one band');
      firstLooks.add((reads.first.side, reads.first.tilt < 0));
    }
    expect(firstLooks.length, 4, reason: 'every look can come first');
  });

  test('sentenceWith picks the sentence that holds the word', () {
    expect(sentenceWith('We left early. The bus was  crowded today! Then rain.', 'crowded'),
        'The bus was crowded today!');
    expect(sentenceWith('No match.', 'crowded'), isNull);
    expect(sentenceWith('', 'crowded'), isNull);
  });
}
