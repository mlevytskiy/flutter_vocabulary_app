import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/session_size.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/recall_queue.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';

/// learn-session (owner 2026-11-26): collection sizes, words per session,
/// which words, and the recall queue.
void main() {
  test('sizes: 12 small, 13–25 middle, 26–59 big, 60+ extra big', () {
    expect(collectionSize(4), CollectionSize.small);
    expect(collectionSize(12), CollectionSize.small);
    expect(collectionSize(13), CollectionSize.middle);
    expect(collectionSize(25), CollectionSize.middle);
    expect(collectionSize(26), CollectionSize.big);
    expect(collectionSize(59), CollectionSize.big);
    expect(collectionSize(60), CollectionSize.extraBig);
    expect([for (final s in CollectionSize.values) s.defaultShare], [100, 60, 40, 25]);
  });

  test('words per session: all of a small one; else a multiple of 3, 6–30', () {
    expect(sessionWordCount(12, 10), 12);
    expect(sessionWordCount(20, 60), 12);
    expect(sessionWordCount(38, 40), 15);
    expect(sessionWordCount(140, 25), 30);
    expect(sessionWordCount(13, 10), 6, reason: 'at least 6');
    expect(sessionWordCount(25, 100), 24);
    expect(sessionWordCount(60, 100), 30, reason: 'at most 30');
    for (var n = 13; n < 200; n++) {
      for (var p = minShare; p <= maxShare; p += shareStep) {
        final w = sessionWordCount(n, p);
        expect(w % 3, 0);
        expect(w, inInclusiveRange(6, 30));
      }
    }
    expect(sentenceCards(15), 5);
    expect(sentenceCards(8), 3);
  });

  WordBox box(String id, String word, int n, DateTime due) => WordBox()
    ..rowId = id
    ..word = word
    ..box = n
    ..dueAt = due;

  test('which words: due (lowest box, longest overdue), then new, then soonest due', () {
    final now = DateTime(2026, 11, 26, 10);
    final words = [for (var i = 0; i < 8; i++) WordPair(word: 'w$i', translation: 't', rowId: 'r$i')];
    final boxes = [
      box('r0', 'w0', 3, DateTime(2026, 11, 20)), // due, box 3
      box('r1', 'w1', 1, DateTime(2026, 11, 25)), // due, box 1
      box('r2', 'w2', 1, DateTime(2026, 11, 22)), // due, box 1, longer overdue
      box('r3', 'w3', 2, DateTime(2026, 12, 1)), // later
      box('r4', 'w4', 2, DateTime(2026, 11, 28)), // later, sooner
      // r5, r6, r7 new
    ];
    final picked = pickSessionWords(words, boxes, 3, now, Random(1));
    expect(picked.map((w) => w.rowId).toSet(), {'r2', 'r1', 'r0'});
    final six = pickSessionWords(words, boxes, 6, now, Random(1)).map((w) => w.rowId).toSet();
    expect(six, containsAll(['r0', 'r1', 'r2', 'r5', 'r6', 'r7']));
    final seven = pickSessionWords(words, boxes, 7, now, Random(1)).map((w) => w.rowId).toSet();
    expect(seven.contains('r4'), isTrue);
    expect(seven.contains('r3'), isFalse);
    // Shuffled: not always the same order.
    final orders = {for (var s = 0; s < 10; s++) pickSessionWords(words, boxes, 8, now, Random(s)).map((w) => w.rowId).join()};
    expect(orders.length, greaterThan(1));
  });

  test('recall queue: forgotten back 3 cards later, hard once at the end, first rating counts', () {
    final q = RecallQueue(['a', 'b', 'c', 'd', 'e'], Random(3));
    final order = <String>[];
    final first = <String>[];
    var guard = 0;
    while (q.current != null && guard++ < 50) {
      final id = q.current!;
      order.add(id);
      if (q.isFirst) first.add(id);
      final seen = order.where((x) => x == id).length;
      q.rate(id == order.first && seen == 1
          ? SelfRating.dontRemember
          : id == order[1] && seen < 3
              ? SelfRating.hard
              : SelfRating.easy);
    }
    final a = order.first, b = order[1];
    expect(first.toSet().length, 5);
    expect(first.length, 5);
    expect(order.indexOf(a, 1), 4, reason: 'three cards later');
    expect(order.where((x) => x == b).length, 2, reason: 'Hard comes back once');
    expect(order.last, b);
    expect(q.done, order.length);
    expect(q.total, q.done);
  });

  test('a forgotten last card comes straight back', () {
    final q = RecallQueue(['a'], Random(1));
    q.rate(SelfRating.dontRemember);
    expect(q.current, 'a');
    expect(q.isFirst, isFalse);
    q.rate(SelfRating.medium);
    expect(q.current, isNull);
  });
}
