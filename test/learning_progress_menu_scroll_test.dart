import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/services/collection_level.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/features/app_menu/app_drawer.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_screen.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_view.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_now_screen.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_providers.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

/// Learning progress menu and scroll (owner Maksym, 2026-11-27): menu order
/// and label, the saved scroll offset after Up, the always-shown scrollbar.

WordCollection _col(String id, {String? folderId}) => WordCollection.create()
  ..collectionId = id
  ..name = id
  ..folderId = folderId
  ..words = [WordPair(word: 'w$id', translation: 't', rowId: '${id}0')];

CollectionItemView _item(int i, {bool folder = false}) => CollectionItemView(
    id: '${folder ? 'f' : 'c'}$i', isFolder: folder, name: 'Item $i');

class _NoWords extends WordsNotifier {
  @override
  Future<WordCollection> build() async => _col('none');
}

void main() {
  collectionsScreenTests();
  testWidgets(
      'the side menu ends with "Learning progress", "Scan QR code" and '
      '"Account" (account-login, owner 2026-11-30)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        home: Scaffold(
            drawer: AppDrawer(current: AppMenuItem.words), body: SizedBox()),
      ),
    ));
    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold));
    scaffold.openDrawer();
    await tester.pumpAndSettle();
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    final titles = [for (final t in tiles) (t.title as Text).data];
    expect(titles, [
      'Collections',
      'Words',
      'App settings',
      'Learning progress',
      'Scan QR code',
      'Account'
    ]);
    expect(find.text('Sign in or create one'), findsOneWidget);
    expect(find.text('Learning now'), findsNothing);
  });

  group('CollectionsGrid', () {
    Widget host(String level, List<CollectionItemView> items) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 400,
              child:
                  CollectionsGrid(items: items, levelKey: level, onTap: (_) {}),
            ),
          ),
        );
    final top = [for (var i = 0; i < 60; i++) _item(i, folder: i == 55)];
    final inner = [for (var i = 0; i < 40; i++) _item(100 + i)];

    testWidgets('the parent level comes back at the offset it had',
        (tester) async {
      await tester.pumpWidget(host('', top));
      final grid = find.byType(GridView);
      await tester.drag(grid, const Offset(0, -900));
      await tester.pump();
      final before = tester
          .state<ScrollableState>(
              find.descendant(of: grid, matching: find.byType(Scrollable)))
          .position
          .pixels;
      expect(before, greaterThan(500));
      await tester.pumpWidget(host('f55', inner));
      await tester.pump();
      var now = tester
          .state<ScrollableState>(
              find.descendant(of: grid, matching: find.byType(Scrollable)))
          .position
          .pixels;
      expect(now, 0, reason: 'a folder opens at its top');
      await tester.pumpWidget(host('', top));
      await tester.pump();
      await tester.pump();
      now = tester
          .state<ScrollableState>(
              find.descendant(of: grid, matching: find.byType(Scrollable)))
          .position
          .pixels;
      expect(now, before);
    });

    testWidgets(
        'a long list shows a scrollbar thumb, a short one scrolls nothing',
        (tester) async {
      await tester.pumpWidget(host('', top));
      final bar = tester.widget<Scrollbar>(find.byType(Scrollbar));
      expect(bar.thumbVisibility, isTrue);
      expect(bar.controller, isNotNull);
      expect(bar.controller!.position.maxScrollExtent, greaterThan(0));
      await tester.pumpWidget(host('', [_item(1)]));
      await tester.pump();
      expect(
          tester
              .widget<Scrollbar>(find.byType(Scrollbar))
              .controller!
              .position
              .maxScrollExtent,
          0);
    });
  });

  testWidgets(
      'Learning progress screen: Up returns to the parent list where it was scrolled',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(330, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final folder = CollectionFolder()
      ..folderId = 'f'
      ..name = 'Folder f';
    final cols = [for (var i = 0; i < 40; i++) _col('a$i')];
    final inside = _col('in', folderId: 'f');
    final container = ProviderContainer(overrides: [
      learningDataProvider.overrideWith((ref) =>
          Stream.value((collections: [...cols, inside], folders: [folder]))),
      collectionLevelProvider(null).overrideWith((ref) => Stream.value([
            for (final c in cols) LevelItem.collection(c),
            LevelItem.folder(folder),
          ])),
      collectionLevelProvider('f')
          .overrideWith((ref) => Stream.value([LevelItem.collection(inside)])),
      wordsProvider.overrideWith(_NoWords.new),
      progressClockProvider.overrideWithValue(() => DateTime(2026, 11, 27)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: LearningNowScreen()),
    ));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    double offset() => tester
        .state<ScrollableState>(find.descendant(
            of: find.byType(GridView), matching: find.byType(Scrollable)))
        .position
        .pixels;
    await tester.drag(find.byType(GridView), const Offset(0, -3000));
    await tester.pump();
    final before = offset();
    expect(before, greaterThan(500));
    expect(tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
        isTrue);
    await tester.tap(find.text('Folder f'));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(find.text('in'), findsOneWidget);
    await tester.tap(find.byTooltip('Up'));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(offset(), before);
  });
}

class _Cur extends WordsNotifier {
  _Cur(this.c);
  final WordCollection c;
  @override
  Future<WordCollection> build() async => c;
}

void collectionsScreenTests() {
  testWidgets(
      'Collections screen: Up returns to the parent list where it was scrolled, scrollbar shown',
      (tester) async {
    tester.view.physicalSize = const Size(330, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final folder = CollectionFolder()
      ..folderId = 'f1'
      ..name = 'Last folder';
    final cols = [for (var i = 0; i < 40; i++) _col('a$i')];
    final inside = _col('in', folderId: 'f1');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        wordsProvider.overrideWith(() => _Cur(cols.first)),
        collectionFoldersProvider.overrideWith((ref) => Stream.value([folder])),
        collectionLevelProvider(null).overrideWith((ref) => Stream.value([
              for (final c in cols) LevelItem.collection(c),
              LevelItem.folder(folder),
            ])),
        collectionLevelProvider('f1').overrideWith(
            (ref) => Stream.value([LevelItem.collection(inside)])),
      ],
      child: const MaterialApp(home: CollectionsScreen()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    double offset() => tester
        .state<ScrollableState>(find.descendant(
            of: find.byType(GridView), matching: find.byType(Scrollable)))
        .position
        .pixels;
    expect(tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
        isTrue);
    await tester.drag(find.byType(GridView), const Offset(0, -3000));
    await tester.pump();
    final before = offset();
    expect(before, greaterThan(500));
    await tester.tap(find.text('Last folder'));
    await tester.pump();
    await tester.pump();
    expect(find.text('in'), findsOneWidget);
    await tester.tap(find.byTooltip('Up'));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(offset(), before);
  });
}
