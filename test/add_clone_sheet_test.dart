import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/clone/clone_maker.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/clone/add_clone_sheet.dart';

/// clone-shared-collection T17 (SCR-08): the "Add to my collections" sheet.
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
  late int opened;
  Completer<void>? hold;
  Future<Object?>? pendingAdd;

  PageSnapshot page({String? title = 'Phrasal verbs'}) =>
      PageSnapshot.fromJson({
        'rev': 5,
        'title': title,
        'rows': [
          {
            'rowId': 'r-1',
            'position': 0,
            'word': 'get over',
            'translation': 'a'
          },
          {
            'rowId': 'r-2',
            'position': 1,
            'word': 'give up',
            'translation': 'b'
          },
        ],
      });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('add_clone_sheet_test');
    store = await CollectionStore.open(directory: dir.path);
    opened = 0;
    hold = null;
    pendingAdd = null;
  });

  tearDown(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester t) async {
    await pendingAdd;
    pendingAdd = null;
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pumpAndSettle();
  }

  Future<WordCollection> current(WidgetTester t) async => (await t.runAsync(
      () async => (await store.byId((await store.currentCollectionId())!))!))!;

  Future<void> open(WidgetTester t, PageSnapshot p) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showAddCloneSheet(
            context,
            page: p,
            store: () async => store,
            add: (folderId, newFolderName, name, makeCurrent) async {
              await hold?.future;
              final made = t.runAsync<WordCollection?>(() => store.createClone(
                  cloneFromSnapshot('page-1', p, name: name),
                  folderId: folderId,
                  newFolderName: newFolderName,
                  makeCurrent: makeCurrent));
              pendingAdd = made;
              return made;
            },
            onAdded: () => opened++,
          ),
          child: const Text('go'),
        ),
      )),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  testWidgets('shows the name or Vocabulary, the count and the root choice',
      (t) async {
    await open(t, page());
    expect(find.text('Add to my collections'), findsOneWidget);
    expect(find.text('Phrasal verbs'), findsOneWidget);
    expect(find.text('2 words'), findsOneWidget);
    expect(find.text('Collections (top level)'), findsOneWidget);
    expect(find.text('New folder'), findsOneWidget);
  });

  testWidgets('a page with no title shows Vocabulary', (t) async {
    await open(t, page(title: null));
    expect(find.text('Vocabulary'), findsOneWidget);
  });

  testWidgets('an edited name is the copy\'s name', (t) async {
    await open(t, page());
    await t.enterText(find.byKey(const Key('clone-name')), '  My verbs ');
    await t.tap(find.text('Add'));
    await settle(t);
    expect((await current(t)).name, 'My verbs');
    expect(opened, 1);
  });

  testWidgets('"This collection will be current" is on by default', (t) async {
    await open(t, page());
    final box =
        t.widget<CheckboxListTile>(find.byKey(const Key('clone-make-current')));
    expect(box.value, isTrue);
  });

  testWidgets(
      'unticked: the copy is added, the current one stays, '
      '"Added …" shows and the Words screen is not opened', (t) async {
    final before = await t.runAsync(() => store.currentCollectionId());
    await open(t, page());
    await t.tap(find.byKey(const Key('clone-make-current')));
    await t.pump();
    await t.tap(find.text('Add'));
    await settle(t);
    expect(await t.runAsync(() => store.currentCollectionId()), before);
    final copies = await t.runAsync(() => store.collectionsForPage('page-1'));
    expect(copies, hasLength(1));
    expect(opened, 0);
    expect(find.text('Added "Phrasal verbs"'), findsOneWidget);
  });

  testWidgets('an empty name is refused and nothing is added', (t) async {
    await open(t, page());
    await t.enterText(find.byKey(const Key('clone-name')), '   ');
    await t.tap(find.text('Add'));
    await t.pumpAndSettle();
    expect(find.text('A name must be 1 to 60 characters on one line'),
        findsOneWidget);
    expect(find.text('Add to my collections'), findsOneWidget);
    expect(opened, 0);
  });

  testWidgets('a picked folder files the clone there', (t) async {
    final folder =
        (await t.runAsync(() => store.createFolder(name: 'Films')))!.folder!;
    await open(t, page());
    await t.tap(find.text('Folder'));
    await settle(t);
    await t.tap(find.text('Films'));
    await t.pumpAndSettle();
    expect(find.text('Films'), findsOneWidget);
    await t.tap(find.text('Add'));
    await settle(t);
    final c = await current(t);
    expect(c.folderId, folder.folderId);
    expect(opened, 1);
  });

  testWidgets('a new named folder is made on Add', (t) async {
    await open(t, page());
    await t.tap(find.text('New folder'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('name-dialog-field')), 'Series');
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(find.text('Series (new)'), findsOneWidget);
    await t.tap(find.text('Add'));
    await settle(t);
    final c = await current(t);
    expect(c.folderId, isNotNull);
    expect(opened, 1);
  });

  testWidgets('a blank new name makes no folder and keeps the choice',
      (t) async {
    await open(t, page());
    await t.tap(find.text('New folder'));
    await t.pumpAndSettle();
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(find.text('A name must be 1 to 60 characters on one line'),
        findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Collections (top level)'), findsOneWidget);
    await t.tap(find.text('Add'));
    await settle(t);
    final c = await current(t);
    expect(c.folderId, isNull);
  });

  testWidgets('Add is disabled while adding', (t) async {
    hold = Completer<void>();
    await open(t, page());
    await t.tap(find.text('Add'));
    await t.pump();
    final button = t.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    hold!.complete();
    await t.pump();
    await settle(t);
    expect(opened, 1);
    expect(find.text('Add to my collections'), findsNothing);
  });
}
