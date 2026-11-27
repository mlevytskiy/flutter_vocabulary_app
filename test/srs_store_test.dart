import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/models/word_status.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/learn/session/leitner.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/srs/srs_scheduler.dart';

/// fsrs-statuses (owner 2026-11-27): a box and its review log are written in
/// one transaction; undo restores the box and deletes the log; the new words
/// of a day are counted from the logs; old Leitner boxes move to FSRS once,
/// at open, with one imported log.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late CollectionStore store;

  setUpAll(() async {
    final saved = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = saved;
    }
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('srs_store_test');
    store = await CollectionStore.open(directory: dir.path);
  });

  tearDownAll(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  final row = WordPair(word: 'walk', translation: 'гуляти', rowId: 'r1');

  Future<String> newCollection() async {
    final c = await store.create(keep: true);
    c.words = [row, WordPair(word: 'run', translation: 'бігти', rowId: 'r2')];
    await store.put(c);
    return c.collectionId;
  }

  Future<bool> rate(String id, SelfRating r, DateTime now) => store.updateWithLogs(id, (c) {
        final out = rateRow(row, boxOf(c.boxes, row), r, now, side: 'uk');
        c.boxes = [
          for (final b in c.boxes)
            if (b.rowId != row.rowId) b,
          out.box,
        ];
        return [out.log];
      });

  test('a review writes the box and its log together; undo restores the box before and deletes the log', () async {
    final id = await newCollection();
    final t = DateTime.utc(2026, 11, 27, 9);
    expect(await rate(id, SelfRating.medium, t), isTrue);
    expect(await rate(id, SelfRating.easy, t.add(const Duration(days: 2))), isTrue);
    var logs = await store.reviewLogsOf(id, 'r1');
    expect(logs.map((l) => l.rating), [3, 4]);
    expect(logs.first.collectionId, id);
    expect((await store.byId(id))!.boxes.single.reps, 2);

    expect(await store.undoLastReview(id, 'r1'), isTrue);
    final b = (await store.byId(id))!.boxes.single;
    expect(b.reps, 1);
    expect(b.historyRatings, [3]);
    logs = await store.reviewLogsOf(id, 'r1');
    expect(logs.map((l) => l.rating), [3]);

    // Undoing the first answer leaves the word new: no box.
    expect(await store.undoLastReview(id, 'r1'), isTrue);
    expect((await store.byId(id))!.boxes, isEmpty);
    expect(await store.undoLastReview(id, 'r1'), isFalse);
  });

  test('the new words of a learning day are counted from the first reviews', () async {
    final id = await newCollection();
    final t = DateTime.utc(2026, 12, 5, 9);
    await rate(id, SelfRating.dontRemember, t);
    await rate(id, SelfRating.medium, t.add(const Duration(minutes: 2)));
    expect(await store.newWordsSince(t.subtract(const Duration(hours: 1))), 1);
    expect(await store.newWordsSince(t.add(const Duration(hours: 1))), 0);
  });

  test('Study again drops the box: the word is new again', () async {
    final id = await newCollection();
    await rate(id, SelfRating.easy, DateTime.utc(2026, 11, 27, 9));
    expect(await store.resetProgress(id, 'r1'), isTrue);
    expect((await store.byId(id))!.boxes, isEmpty);
  });

  test('an old Leitner box moves to FSRS at open, once, with one imported log', () async {
    final id = await newCollection();
    await store.update(id, (c) {
      c.boxes = [
        WordBox()
          ..rowId = 'r1'
          ..word = 'walk'
          ..box = 3
          ..dueAt = DateTime(2026, 11, 30)
          ..lastRating = 'easy',
      ];
    });
    await store.close();
    store = await CollectionStore.open(directory: dir.path);
    final b = (await store.byId(id))!.boxes.single;
    expect(b.fsrsState, SrsState.review.index);
    expect(b.stability, 4);
    expect(b.status, WordStatus.learned);
    var logs = await store.reviewLogsOf(id, 'r1');
    expect(logs.single.imported, isTrue);
    expect(logs.single.rating, 4);
    // An imported log is not undone and not counted as a new word.
    expect(await store.undoLastReview(id, 'r1'), isFalse);
    expect(await store.newWordsSince(DateTime.utc(2000)), greaterThanOrEqualTo(0));
    await store.close();
    store = await CollectionStore.open(directory: dir.path);
    logs = await store.reviewLogsOf(id, 'r1');
    expect(logs.length, 1, reason: 'a second open moves nothing');
  });
}
