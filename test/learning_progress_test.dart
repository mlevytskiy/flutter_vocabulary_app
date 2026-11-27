import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_status.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_level.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/collections/collection_icon.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/session_size.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_now_screen.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_progress.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_providers.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_screens.dart';
import 'package:flutter_vocabulary_app/features/learn/session/leitner.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check_card.dart';

/// learning-progress (owner 2026-11-26): the know / very-well rules, the
/// folder sums, the review counts, "Learning now", the progress pages and the
/// tile line.

final _now = DateTime(2026, 11, 26, 10);

WordBox _box(String rowId, int box, {String rating = '', int dueInDays = 3}) => WordBox()
  ..rowId = rowId
  ..word = 'w$rowId'
  ..box = box
  ..lastRating = rating
  ..dueAt = DateTime(2026, 11, 26 + dueInDays);

/// A box on FSRS with [status] cached (fsrs-statuses).
WordBox _fsrs(String rowId, WordStatus status, {int dueInDays = 3}) => WordBox()
  ..rowId = rowId
  ..word = 'w$rowId'
  ..reps = 3
  ..fsrsState = 2
  ..historyAt = [_now.toUtc()]
  ..historyRatings = [4]
  ..status = status
  ..dueAt = DateTime(2026, 11, 26 + dueInDays);

WordCollection _collection(String id, int words, List<WordBox> boxes, {String? folderId, String? name}) =>
    WordCollection.create()
      ..collectionId = id
      ..name = name ?? id
      ..folderId = folderId
      ..words = [for (var i = 0; i < words; i++) WordPair(word: 'w$id$i', translation: 't$i', rowId: '$id$i')]
      ..boxes = boxes;

CollectionFolder _folder(String id, {String? parent}) => CollectionFolder()
  ..folderId = id
  ..name = 'Folder $id'
  ..parentId = parent;

class _Current extends WordsNotifier {
  _Current(this.collection);
  final WordCollection collection;

  @override
  Future<WordCollection> build() async => collection;
}

void main() {
  group('rules', () {
    test('known: last rating Medium or Easy; a box from before the field counts from box 2', () {
      expect(isKnown(null), isFalse);
      expect(isKnown(_box('a', 1, rating: 'medium')), isTrue);
      expect(isKnown(_box('a', 1, rating: 'easy')), isTrue);
      expect(isKnown(_box('a', 4, rating: 'hard')), isFalse);
      expect(isKnown(_box('a', 3, rating: 'dontRemember')), isFalse);
      expect(isKnown(_box('a', 1)), isFalse);
      expect(isKnown(_box('a', 2)), isTrue);
    });

    test('known: Learned, Fully learned or Mastered; very well: Fully learned or Mastered (fsrs-statuses)', () {
      expect(isKnown(_fsrs('a', WordStatus.newWord)), isFalse);
      expect(isKnown(_fsrs('a', WordStatus.notLearned)), isFalse);
      expect(isKnown(_fsrs('a', WordStatus.learned)), isTrue);
      expect(isKnownWell(_fsrs('a', WordStatus.learned)), isFalse);
      expect(isKnownWell(_fsrs('a', WordStatus.fullyLearned)), isTrue);
      expect(isKnownWell(_fsrs('a', WordStatus.mastered)), isTrue);
      expect(isKnownWell(_box('a', 5, rating: 'easy')), isFalse, reason: 'an old box starts as Learned at most');
    });

    test('rateBox and applySession keep the last rating', () {
      final row = WordPair(word: 'cat', translation: 'кіт', rowId: 'r1');
      expect(rateBox(row, null, SelfRating.hard, _now, side: 'uk').lastRating, 'hard');
      final before = WordBox()
        ..rowId = 'r1'
        ..word = 'cat'
        ..box = 3
        ..dueAt = _now;
      final clean = applySession([before], {row: WordOutcome.clean}, _now);
      expect(clean.boxes.single.lastRating, 'medium');
      final missed = applySession([before], {row: WordOutcome.missed}, _now);
      expect(missed.boxes.single.lastRating, 'dontRemember');
      expect(before.lastRating, '', reason: 'the input is not changed');
      final hinted = applySession([before], {row: WordOutcome.hinted}, _now);
      expect(hinted.boxes.single.lastRating, 'hard');
    });

    test('the field round-trips through JSON and copy', () {
      final b = _box('a', 2, rating: 'easy');
      expect(WordBox.fromJson(b.toJson()).lastRating, 'easy');
      expect(b.copy().lastRating, 'easy');
      expect(WordBox.fromJson(const {}).lastRating, '');
    });

    test('a collection counts known, very well and due today among its words to learn', () {
      final c = _collection('c', 5, [
        _fsrs('c0', WordStatus.fullyLearned),
        _box('c1', 1, rating: 'medium', dueInDays: 0),
        _box('c2', 1, rating: 'dontRemember', dueInDays: -1),
        _box('c3', 3),
      ]);
      for (final b in c.boxes) {
        b.word = c.words.firstWhere((w) => w.rowId == b.rowId).word.toLowerCase();
      }
      final p = collectionProgress(c, _now);
      expect(p, const Progress(total: 5, known: 3, knownWell: 1, dueToday: 2, started: true));
      expect(p.share, 3 / 5);
      expect(collectionProgress(_collection('n', 3, const []), _now).started, isFalse);
    });

    test('a folder sums its collections and every subfolder below it', () {
      final folders = [_folder('a'), _folder('b', parent: 'a'), _folder('z')];
      WordCollection known(String id, String? folder) {
        final c = _collection(id, 2, [], folderId: folder);
        c.boxes = [
          WordBox()
            ..rowId = '${id}0'
            ..word = 'w${id}0'
            ..box = 2
            ..lastRating = 'easy'
            ..dueAt = DateTime(2026, 12, 1),
        ];
        return c;
      }

      final cs = [known('x', 'a'), known('y', 'b'), known('q', 'z'), known('t', null)];
      final a = folderProgress('a', cs, folders, _now);
      expect(a.total, 4);
      expect(a.known, 2);
      expect(folderProgress(null, cs, folders, _now).total, 8);
      expect(folderIdsUnder('a', folders), {'a', 'b'});
    });

    test('review words per session: small 2 or 3, middle 4, big 5, extra big 6', () {
      final seen = {for (var i = 0; i < 40; i++) reviewWordCount(CollectionSize.small, Random(i))};
      expect(seen, {2, 3});
      expect(reviewWordCount(CollectionSize.middle, Random(1)), 4);
      expect(reviewWordCount(CollectionSize.big, Random(1)), 5);
      expect(reviewWordCount(CollectionSize.extraBig, Random(1)), 6);
    });
  });

  group('Learning now', () {
    test('Learn adds a collection checked; unchecking keeps it listed; both are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(learningNowProvider.notifier);
      await n.markStarted('c1');
      await n.markStarted('c2');
      expect(n.isIn('c1'), isTrue);
      await n.setIncluded('c1', false);
      expect(n.isIn('c1'), isFalse);
      await n.markStarted('c1');
      expect(n.isIn('c1'), isFalse, reason: 'pressing Learn again does not re-check it');
      await n.setIncluded('c3', true);
      expect(n.isIn('c3'), isTrue, reason: 'checking a collection never learned puts it in learning');
      await n.setIncluded('c3', false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(LearningNowNotifier.startedKey)!.toSet(), {'c1', 'c2', 'c3'});
      expect(prefs.getStringList(LearningNowNotifier.offKey)!.toSet(), {'c1', 'c3'});

      final again = ProviderContainer();
      addTearDown(again.dispose);
      await again.read(learningNowProvider.notifier).loaded;
      expect(again.read(learningNowProvider).started, {'c1', 'c2', 'c3'});
      expect(again.read(learningNowProvider).off, {'c1', 'c3'});
    });

    test('"Show learning progress" is off by default and saved', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(showLearningProgressProvider), isFalse);
      await c.read(showLearningProgressProvider.notifier).set(true);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ShowLearningProgressNotifier.key), isTrue);
    });
  });

  group('screens', () {
    Widget app(Widget child, ({List<WordCollection> collections, List<CollectionFolder> folders}) data,
            ) =>
        ProviderScope(
          overrides: [
            learningDataProvider.overrideWith((ref) => Stream.value(data)),
            progressClockProvider.overrideWithValue(() => _now),
          ],
          child: MaterialApp(home: child),
        );

    testWidgets('the two sentences, the bar and the due line; the second and third hide at 0', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: ProgressSummary(progress: Progress(total: 38, known: 13, knownWell: 4, dueToday: 7, started: true)),
        ),
      ));
      expect(find.text('You know 13 of 38 words.', findRichText: true), findsOneWidget);
      expect(find.text('And 4 of these 13 I know you know very well.', findRichText: true), findsOneWidget);
      expect(find.text('7 are waiting for a review today.'), findsOneWidget);
      expect(find.byType(TileProgressLine), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: ProgressSummary(progress: Progress(total: 5, known: 1, started: true), inFolder: true),
        ),
      ));
      expect(find.text('You know 1 of 5 words in this folder.', findRichText: true), findsOneWidget);
      expect(find.byKey(ProgressSummary.wellKey), findsNothing);
      expect(find.byKey(ProgressSummary.dueKey), findsNothing);
    });

    testWidgets('a collection page shows its name, sentences and Learn', (tester) async {
      final c = _collection('c1', 4, [_fsrs('c10', WordStatus.fullyLearned)..word = 'wc10'], name: 'Office small talk');
      await tester.pumpWidget(app(const CollectionProgressScreen(collectionId: 'c1'), (collections: [c], folders: [])));
      await tester.pump();
      expect(find.text('Office small talk'), findsOneWidget);
      expect(find.text('You know 1 of 4 words.', findRichText: true), findsOneWidget);
      expect(find.text('And 1 of these 1 I know you know very well.', findRichText: true), findsOneWidget);
      expect(find.byKey(CollectionProgressScreen.learnKey), findsOneWidget);
    });

    testWidgets('a folder page lists its subfolders and collections, never started ones greyed', (tester) async {
      final started = _collection('c1', 3, [_box('c10', 1, rating: 'medium', dueInDays: 0)..word = 'wc10'],
          folderId: 'a', name: 'Meetings');
      final fresh = _collection('c2', 2, const [], folderId: 'b', name: 'Interviews');
      await tester.pumpWidget(app(
        const FolderProgressScreen(folderId: 'a'),
        (collections: [started, fresh], folders: [_folder('a'), _folder('b', parent: 'a')]),
      ));
      await tester.pump();
      expect(find.text('Folder a'), findsOneWidget);
      expect(find.text('You know 1 of 5 words in this folder.', findRichText: true), findsOneWidget);
      expect(find.text('Meetings'), findsOneWidget);
      expect(find.text('1 today'), findsWidgets);
      expect(find.text('Folder b'), findsOneWidget);
      expect(find.text('not started'), findsOneWidget);
    });

    Future<ProviderContainer> learningNow(WidgetTester tester, Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final c1 = _collection('c1', 4, [_box('c11', 2, rating: 'easy')], name: 'Travel phrases');
      final c2 = _collection('c2', 3, const [], name: 'Never learned');
      final c3 = _collection('c3', 2, const [], folderId: 'f');
      final c4 = _collection('c4', 2, const [], folderId: 'g');
      final f = _folder('f');
      final g = _folder('g', parent: 'f');
      final container = ProviderContainer(overrides: [
        learningDataProvider.overrideWith((ref) => Stream.value((collections: [c1, c2, c3, c4], folders: [f, g]))),
        collectionLevelProvider(null).overrideWith((ref) => Stream.value([
              LevelItem.folder(f),
              LevelItem.collection(c1),
              LevelItem.collection(c2),
            ])),
        collectionLevelProvider('f').overrideWith((ref) => Stream.value([
              LevelItem.folder(g),
              LevelItem.collection(c3),
            ])),
        wordsProvider.overrideWith(() => _Current(c1)),
        progressClockProvider.overrideWithValue(() => _now),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LearningNowScreen()),
      ));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      return container;
    }

    bool? checked(WidgetTester tester, String id) =>
        tester.widget<Checkbox>(find.byKey(LearningNowScreen.checkboxKey(id))).value;

    testWidgets('Learning now: the current collection part, then every collection with a checkbox', (tester) async {
      final c = await learningNow(tester, {LearningNowNotifier.startedKey: ['c1']});
      expect(find.text('Current collection: Travel phrases'), findsOneWidget);
      expect(find.text(LearningNowScreen.allTitle), findsOneWidget);
      expect(find.text('Never learned'), findsOneWidget, reason: 'every collection shows, learned or not');
      expect(checked(tester, 'c1'), isTrue);
      expect(checked(tester, 'c2'), isFalse);
      await tester.tap(find.byKey(LearningNowScreen.checkboxKey('c2')));
      await tester.pump();
      expect(checked(tester, 'c2'), isTrue);
      expect(c.read(learningNowProvider.notifier).isIn('c2'), isTrue);
      await tester.tap(find.byKey(LearningNowScreen.checkboxKey('c1')));
      await tester.pump();
      expect(checked(tester, 'c1'), isFalse);
    });

    testWidgets('Learning now: a folder is checked only when everything below it is, and checks it all', (tester) async {
      final c = await learningNow(tester, {LearningNowNotifier.startedKey: ['c3']});
      expect(checked(tester, 'f'), isFalse, reason: 'c4 in subfolder g is not in learning');
      await tester.tap(find.byKey(LearningNowScreen.checkboxKey('f')));
      await tester.pump();
      expect(checked(tester, 'f'), isTrue);
      final n = c.read(learningNowProvider.notifier);
      expect(n.isIn('c3') && n.isIn('c4'), isTrue);
      // Into the folder: its subfolder and collection, checked.
      await tester.tap(find.text('Folder f'));
      await tester.pump();
      await tester.pump();
      expect(find.descendant(of: find.byKey(LearningNowScreen.folderKey), matching: find.text('Folder f')),
          findsOneWidget, reason: 'inside a folder the first part is the folder');
      expect(find.byKey(LearningNowScreen.currentKey), findsNothing);
      expect(checked(tester, 'g'), isTrue);
      expect(checked(tester, 'c3'), isTrue);
      await tester.tap(find.byKey(LearningNowScreen.checkboxKey('c3')));
      await tester.pump();
      expect(checked(tester, 'g'), isTrue);
      await tester.tap(find.byTooltip('Up'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Current collection: Travel phrases'), findsOneWidget);
      expect(checked(tester, 'f'), isFalse);
    });

    testWidgets('Learning progress: no toggle, progress always shown on the tiles', (tester) async {
      await learningNow(tester, const {});
      expect(find.text('Learning progress'), findsOneWidget);
      expect(find.byType(SegmentedButton<bool>), findsNothing);
      expect(find.byTooltip('Hide progress'), findsNothing);
      expect(find.byKey(CollectionIcon.progressKey), findsNWidgets(3));
    });

    testWidgets('a tile draws its progress line only when given one', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: CollectionIcon(kind: CollectionIconKind.collection, name: 'A', progress: 0.4)),
      ));
      expect(find.byKey(CollectionIcon.progressKey), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: CollectionIcon(kind: CollectionIconKind.collection, name: 'A')),
      ));
      expect(find.byKey(CollectionIcon.progressKey), findsNothing);
    });

    testWidgets('a review word\'s recall card says where it is from', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SelfCheckCard(
            row: WordPair(word: 'cat', translation: 'кіт', rowId: 'r'),
            box: null,
            side: 'uk',
            now: _now,
            fromCollection: 'Travel phrases',
            onRated: (_) {},
          ),
        ),
      ));
      expect(find.text('from Travel phrases'), findsOneWidget);
    });
  });
}
