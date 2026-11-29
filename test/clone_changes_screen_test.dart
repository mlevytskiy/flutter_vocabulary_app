import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/clone/clone_merge.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/clone/clone_changes_screen.dart';

/// clone-shared-collection T19 (SCR-12, AC-19, AC-20): the Update list and
/// Take changes.
BaseRow _r(String word, [String tr = 'tr']) =>
    BaseRow(word: word, translation: tr);

PageBase _page(Map<String, BaseRow> rows,
        {String title = 'T', String description = 'D'}) =>
    PageBase(
        title: title,
        description: description,
        order: rows.keys.toList(),
        rows: rows);

WordPair _w(String id, String word, [String tr = 'tr']) =>
    WordPair(word: word, translation: tr)..rowId = id;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final saved = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = saved;
    }
  });

  late Directory dir;
  late CollectionStore store;
  late String id;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('clone_changes_screen_test');
    store = await CollectionStore.open(directory: dir.path);
  });

  tearDown(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  /// A clone whose page moved: alpha renamed (untouched), beta's translation
  /// changed (edited by the learner), gamma deleted (studied), delta added,
  /// the description changed.
  Future<void> seed(WidgetTester t, {bool changes = true}) async {
    await t.runAsync(() async {
      final c = await store.create(name: 'T', description: 'D');
      id = c.collectionId;
      final base = _page({
        'a': _r('alpha'),
        'b': _r('beta'),
        'c': _r('gamma'),
      });
      final page = changes
          ? _page({
              'a': _r('alpha2'),
              'b': _r('beta', 'new'),
              'd': _r('delta', 'дельта'),
            }, description: 'D2')
          : base;
      await store.update(id, (c) {
        c.words = [_w('a', 'alpha'), _w('b', 'beta', 'mine'), _w('c', 'gamma')];
        c.boxes = [
          WordBox()
            ..rowId = 'a'
            ..word = 'alpha'
            ..reps = 3,
          WordBox()
            ..rowId = 'c'
            ..word = 'gamma'
            ..reps = 2,
        ];
        c.originalPageId = 'page-1';
        c.originalPageBase =
            OriginalPageState(base: base, page: page).toJsonString();
      });
    });
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final router = GoRouter(
      initialLocation: '/clone-changes/$id',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('Collections page')),
        GoRoute(path: '/words', builder: (_, __) => const Text('Words page')),
        GoRoute(
            path: '/clone-changes/:id',
            builder: (_, s) =>
                CloneChangesScreen(collectionId: s.pathParameters['id']!)),
      ],
    );
    await t.pumpWidget(ProviderScope(
      overrides: [collectionStoreProvider.overrideWith((ref) async => store)],
      child: MaterialApp.router(routerConfig: router),
    ));
    await settle(t);
  }

  Future<WordCollection> stored(WidgetTester t) async =>
      (await t.runAsync(() => store.byId(id)))!;

  bool checked(WidgetTester t, String key) =>
      t.widget<CheckboxListTile>(find.byKey(Key(key))).value!;

  testWidgets('lines are grouped with old -> new; conflicts start unchecked',
      (t) async {
    await seed(t);
    await open(t);
    expect(find.text('Changes from the shared page'), findsOneWidget);
    for (final h in ['ADDED', 'CHANGED', 'DELETED', 'COLLECTION DETAILS']) {
      expect(find.text(h), findsOneWidget);
    }
    expect(find.text('delta — дельта'), findsOneWidget);
    expect(find.text('alpha · word'), findsOneWidget);
    expect(find.text('alpha → alpha2'), findsOneWidget);
    expect(find.text('Description changed'), findsOneWidget);
    expect(find.text('D → D2'), findsOneWidget);
    expect(checked(t, 'change-added-d-row'), isTrue);
    expect(checked(t, 'change-changed-a-word'), isTrue);
    expect(checked(t, 'change-collection-collection-description'), isTrue);
    expect(checked(t, 'change-changed-b-translation'), isFalse);
    expect(find.textContaining('You edited it — yours: mine · page: new'),
        findsOneWidget);
    expect(checked(t, 'change-deleted-c-row'), isFalse);
    expect(find.text('You studied it, the page deleted it'), findsOneWidget);
    final gamma = t.widget<Text>(find.text('gamma'));
    expect(gamma.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets(
      'Take changes applies only checked lines, keeps boxes, declines the rest',
      (t) async {
    await seed(t);
    await open(t);
    await t.tap(find.byKey(const Key('take-changes')));
    await settle(t);
    final c = await stored(t);
    expect(find.text('Words page'), findsOneWidget);
    expect([for (final w in c.words) w.word],
        ['alpha2', 'beta', 'delta', 'gamma']);
    expect(c.words.firstWhere((w) => w.rowId == 'b').translation, 'mine');
    expect(c.description, 'D2');
    final box = c.boxes.firstWhere((b) => b.rowId == 'a');
    expect(box.word, 'alpha2');
    expect(box.reps, 3);
    expect(c.boxes.any((b) => b.rowId == 'c'), isTrue);
    // Declined lines are not listed again.
    final s = OriginalPageState.tryParse(c.originalPageBase)!;
    final again = diffClone(
      base: s.base,
      page: s.page,
      words: c.words,
      boxes: c.boxes,
      name: c.name ?? '',
      description: c.description ?? '',
    );
    expect(again, isEmpty);
  });

  testWidgets('a line the learner checks is taken', (t) async {
    await seed(t);
    await open(t);
    await t.tap(find.byKey(const Key('change-deleted-c-row')));
    await t.pump();
    await t.tap(find.byKey(const Key('take-changes')));
    await settle(t);
    final c = await stored(t);
    expect(c.words.any((w) => w.rowId == 'c'), isFalse);
    expect(c.boxes.any((b) => b.rowId == 'c'), isFalse);
  });

  testWidgets('no change waiting: empty text, Take changes disabled', (t) async {
    await seed(t, changes: false);
    await open(t);
    expect(find.text('No changes waiting'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('take-changes'))).onPressed,
        isNull);
  });

  testWidgets('clone erased meanwhile: the write is dropped, back to Collections',
      (t) async {
    await seed(t);
    await open(t);
    await t.runAsync(() => store.delete(id));
    await t.tap(find.byKey(const Key('take-changes')));
    await settle(t);
    expect(find.text('Collections page'), findsOneWidget);
    expect(await t.runAsync(() => store.byId(id)), isNull);
  });
}
