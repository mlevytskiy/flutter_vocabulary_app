import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/models/word_status.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_level.dart';
import 'package:flutter_vocabulary_app/features/collections/collection_icon.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_now_screen.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_progress.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_providers.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_screens.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/words_table/widgets/words_data_table.dart';
import 'package:flutter_vocabulary_app/router/routes.dart';

/// Learning progress more + status table (owner 2026-11-27): the "more" pill
/// next to the top part's bar, and the words table with a Learning status
/// column on a collection's progress page.

final _now = DateTime(2026, 11, 27, 10);

WordBox _fsrs(String rowId, String word, WordStatus status) => WordBox()
  ..rowId = rowId
  ..word = word
  ..reps = 3
  ..fsrsState = 2
  ..historyAt = [_now.toUtc()]
  ..historyRatings = [4]
  ..status = status
  ..dueAt = DateTime(2026, 11, 30);

class _Current extends WordsNotifier {
  _Current(this.collection);
  final WordCollection collection;

  @override
  Future<WordCollection> build() async => collection;
}

void main() {
  final words = [
    WordPair(word: 'alpha', translation: 'альфа', rowId: 'r0'),
    WordPair(word: 'bravo', translation: 'браво', rowId: 'r1'),
    WordPair(word: 'charlie', translation: 'чарлі', rowId: 'r2'),
    WordPair(word: 'delta', translation: 'дельта', rowId: 'r3'),
    WordPair(word: 'echo', translation: 'ехо', rowId: 'r4'),
  ];
  final c1 = WordCollection.create()
    ..collectionId = 'c1'
    ..name = 'Travel phrases'
    ..words = words
    ..boxes = [
      _fsrs('r1', 'bravo', WordStatus.notLearned),
      _fsrs('r2', 'charlie', WordStatus.learned),
      _fsrs('r3', 'delta', WordStatus.fullyLearned),
      _fsrs('r4', 'echo', WordStatus.mastered),
    ];
  final c2 = WordCollection.create()
    ..collectionId = 'c2'
    ..name = 'Inside'
    ..folderId = 'f'
    ..words = [WordPair(word: 'fox', translation: 'лис', rowId: 'f0')];
  final folder = CollectionFolder()
    ..folderId = 'f'
    ..name = 'Folder f';

  Future<void> pumpLearningNow(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      learningDataProvider
          .overrideWith((ref) => Stream.value((collections: [c1, c2], folders: [folder]))),
      collectionLevelProvider(null).overrideWith(
          (ref) => Stream.value([LevelItem.folder(folder), LevelItem.collection(c1)])),
      collectionLevelProvider('f')
          .overrideWith((ref) => Stream.value([LevelItem.collection(c2)])),
      wordsProvider.overrideWith(() => _Current(c1)),
      progressClockProvider.overrideWithValue(() => _now),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (context, state) => const LearningNowScreen()),
      $collectionProgressRoute,
      $folderProgressRoute,
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
  }

  Future<void> back(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('"more" sits after the bar and opens the collection page; the bar still does',
      (tester) async {
    await pumpLearningNow(tester);
    final part = find.byKey(LearningNowScreen.currentKey);
    final more = find.descendant(of: part, matching: find.byKey(LearningNowScreen.moreKey));
    expect(more, findsOneWidget);
    expect(find.descendant(of: more, matching: find.text('more')), findsOneWidget);
    expect(find.descendant(of: more, matching: find.byIcon(Icons.chevron_right)), findsOneWidget);
    final bar = find.descendant(of: part, matching: find.byType(TileProgressLine));
    expect(tester.getRect(bar).right, lessThan(tester.getRect(more).left),
        reason: 'the bar ends before the pill');

    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.byType(CollectionProgressScreen), findsOneWidget);
    await back(tester);

    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(find.byType(CollectionProgressScreen), findsOneWidget);
  });

  testWidgets('inside a folder "more" opens the folder page; the bar still does', (tester) async {
    await pumpLearningNow(tester);
    await tester.tap(find.text('Folder f'));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    final part = find.byKey(LearningNowScreen.folderKey);
    await tester.tap(find.descendant(of: part, matching: find.byKey(LearningNowScreen.moreKey)));
    await tester.pumpAndSettle();
    expect(find.byType(FolderProgressScreen), findsOneWidget);
    expect(find.byType(WordsDataTable), findsNothing, reason: 'no table on a folder page');
    await back(tester);

    await tester.tap(find.descendant(of: part, matching: find.byType(TileProgressLine)));
    await tester.pumpAndSettle();
    expect(find.byType(FolderProgressScreen), findsOneWidget);
  });

  testWidgets('a collection page shows the words table with How good I know it after Word',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(
      overrides: [
        learningDataProvider
            .overrideWith((ref) => Stream.value((collections: [c1], folders: <CollectionFolder>[]))),
        progressClockProvider.overrideWithValue(() => _now),
      ],
      child: const MaterialApp(home: CollectionProgressScreen(collectionId: 'c1')),
    ));
    await tester.pump();
    expect(find.byKey(CollectionProgressScreen.tableKey), findsOneWidget);
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.columns.map((c) => (c.label as Text).data).toList(),
        ['#', 'Word', 'How good I know it', 'Translation']);
    String statusOfRow(int i) => (table.rows[i].cells[2].child as Text).data!;
    expect([for (var i = 0; i < 5; i++) statusOfRow(i)],
        ['Not learned yet', 'Bad', 'Good', 'Very good', 'Very good']);
    expect((table.rows[0].cells[1].child as Text).data, 'alpha');
    expect(find.byKey(CollectionProgressScreen.learnKey), findsOneWidget);
  });

  testWidgets('the table adds Definition and Context when a word has them', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final c3 = WordCollection.create()
      ..collectionId = 'c3'
      ..name = 'Full'
      ..words = [
        WordPair(word: 'ample', translation: 'достатній', definition: 'enough or more', rowId: 'a0')
          ..context = 'We have ample time.',
        WordPair(word: 'brisk', translation: 'жвавий', rowId: 'a1'),
      ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        learningDataProvider
            .overrideWith((ref) => Stream.value((collections: [c3], folders: <CollectionFolder>[]))),
        progressClockProvider.overrideWithValue(() => _now),
      ],
      child: const MaterialApp(home: CollectionProgressScreen(collectionId: 'c3')),
    ));
    await tester.pump();
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.columns.map((c) => (c.label as Text).data).toList(),
        ['#', 'Word', 'How good I know it', 'Translation', 'Definition', 'Context']);
    expect(find.text('We have ample time.'), findsOneWidget);
    expect(find.text('enough or more'), findsOneWidget);
  });

  test('every status has its label', () {
    expect({for (final s in WordStatus.values) s: statusLabel(s)}, {
      WordStatus.newWord: 'Not learned yet',
      WordStatus.notLearned: 'Bad',
      WordStatus.learned: 'Good',
      WordStatus.fullyLearned: 'Very good',
      WordStatus.mastered: 'Very good',
    });
  });
}
