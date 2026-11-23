import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_level.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/collections/bin_dialogs.dart';
import 'package:flutter_vocabulary_app/features/collections/recycle_bin_screen.dart';
import 'package:flutter_vocabulary_app/features/collections/collection_drag.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_screen.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_view.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

class _FakeInput extends WordsNotifier {
  _FakeInput(this.collection);
  final WordCollection collection;
  @override
  Future<WordCollection> build() async => collection;
}

/// Records every call; only move and reorder are expected from a drag.
class _FakeStore implements CollectionStore {
  final calls = <String>[];
  final others = <String>[];

  @override
  Future<FilingResult> move(String id, String? target, {int? at}) async {
    calls.add('move $id -> $target at $at');
    return FilingResult.done;
  }

  @override
  Future<FilingResult> reorder(String id, int index) async {
    calls.add('reorder $id $index');
    return FilingResult.done;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    others.add(invocation.memberName.toString());
    return null;
  }
}

CollectionFolder _folder(String id, String name, String? parent) =>
    CollectionFolder()
      ..folderId = id
      ..name = name
      ..parentId = parent;

WordCollection _coll(String name, int words) => WordCollection.create()
  ..name = name
  ..words = [
    for (var i = 0; i < words; i++) WordPair(word: 'w$i', translation: 't$i')
  ];

void main() {
  final english = _folder('f1', 'English course', null);
  final unit3 = _folder('f2', 'Unit 3', 'f1');
  final phrasal = _coll('Phrasal verbs', 3);
  final films = _coll('Films words', 1);
  final lesson = _coll('Lesson 3', 2);
  late _FakeStore store;

  Future<void> pump(WidgetTester t,
      {Size size = const Size(800, 600),
      List<WordCollection> before = const []}) async {
    store = _FakeStore();
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(ProviderScope(
      overrides: [
        collectionStoreProvider.overrideWith((ref) async => store),
        binItemsProvider.overrideWith((ref) => Stream.value(const [])),
        wordsProvider.overrideWith(() => _FakeInput(phrasal)),
        collectionFoldersProvider
            .overrideWith((ref) => Stream.value([english, unit3])),
        collectionLevelProvider(null).overrideWith((ref) => Stream.value([
              for (final c in before) LevelItem.collection(c),
              LevelItem.folder(english),
              LevelItem.collection(phrasal),
              LevelItem.collection(films),
            ])),
        collectionLevelProvider('f1').overrideWith((ref) => Stream.value([
              LevelItem.folder(unit3),
              LevelItem.collection(lesson),
            ])),
        collectionLevelProvider('f2').overrideWith((ref) => Stream.value([])),
      ],
      child: const MaterialApp(home: CollectionsScreen()),
    ));
    await t.pump();
    await t.pump();
  }

  /// A long press that moves to [to], optionally held there, then let go.
  Future<void> drag(WidgetTester t, Finder from, Offset to,
      {Duration hold = Duration.zero}) async {
    final g = await t.startGesture(t.getCenter(from));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, 30));
    await t.pump();
    await g.moveTo(to);
    await t.pump();
    if (hold > Duration.zero) await t.pump(hold);
    await g.up();
    await t.pumpAndSettle();
  }

  Offset gapBefore(WidgetTester t, int i) {
    final r = t.getRect(find.byType(DraggableCollectionIcon).at(i));
    return Offset(r.left + 3, r.center.dy);
  }

  testWidgets('a collection dropped on a folder icon moves into it', (t) async {
    await pump(t);
    await drag(
        t, find.text('Films words'), t.getCenter(find.text('English course')));
    expect(store.calls, ['move ${films.collectionId} -> f1 at null']);
  });

  testWidgets('a collection dropped on another collection takes its place',
      (t) async {
    await pump(t);
    await drag(
        t, find.text('Films words'), t.getCenter(find.text('Phrasal verbs')));
    expect(store.calls, ['reorder ${films.collectionId} 1']);
  });

  testWidgets('a drop on a gap reorders', (t) async {
    await pump(t);
    await drag(t, find.text('Films words'), gapBefore(t, 0));
    expect(store.calls, ['reorder ${films.collectionId} 0']);
  });

  testWidgets('Up and a path part are move targets', (t) async {
    await pump(t);
    await t.tap(find.text('English course'));
    await t.pumpAndSettle();
    await drag(t, find.text('Lesson 3'), t.getCenter(find.byTooltip('Up')));
    await drag(
        t,
        find.text('Lesson 3'),
        t.getCenter(find.descendant(
            of: find.byType(CollectionsPathBar),
            matching: find.text('Collections'))));
    expect(store.calls, [
      'move ${lesson.collectionId} -> null at null',
      'move ${lesson.collectionId} -> null at null',
    ]);
  });

  testWidgets('a folder onto itself springs back with the message', (t) async {
    await pump(t);
    await drag(t, find.text('English course'),
        t.getCenter(find.text('English course')));
    expect(find.text(RefusedIntoItself.message), findsOneWidget);
    expect(store.calls, isEmpty);
  });

  testWidgets('a no-op drop on an empty spot does nothing', (t) async {
    await pump(t);
    await drag(t, find.text('Films words'), const Offset(400, 350));
    expect(store.calls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Collections'), findsWidgets);
  });

  testWidgets(
      'held about 1 s over a folder it opens mid-drag; the drag goes on',
      (t) async {
    await pump(t);
    await drag(
        t, find.text('Films words'), t.getCenter(find.text('English course')),
        hold: const Duration(milliseconds: 1100));
    // the folder opened (path grew) and the drop went to the opened level's
    // folder icon "English course" no longer there: nothing but the open.
    expect(find.byTooltip('Up'), findsOneWidget);
    expect(
        t
            .widget<IconButton>(find.ancestor(
                of: find.byTooltip('Up'), matching: find.byType(IconButton)))
            .onPressed,
        isNotNull);
    expect(find.text('Unit 3'), findsOneWidget);
  });

  testWidgets('after a hover-open, the drag drops into the opened level folder',
      (t) async {
    await pump(t);
    final g = await t.startGesture(t.getCenter(find.text('Films words')));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, 30));
    await g.moveTo(t.getCenter(find.text('English course')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump();
    await g.moveTo(t.getCenter(find.text('Unit 3')));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(store.calls, ['move ${films.collectionId} -> f2 at null']);
  });

  testWidgets('QG-6: 50 scripted drags never touch the current pointer',
      (t) async {
    await pump(t);
    final kinds = <Future<void> Function()>[
      () => drag(t, find.text('Films words'),
          t.getCenter(find.text('English course'))),
      () => drag(
          t, find.text('Films words'), t.getCenter(find.text('Phrasal verbs'))),
      () => drag(t, find.text('Films words'), gapBefore(t, 0)),
      () => drag(t, find.text('Phrasal verbs'),
          t.getCenter(find.text('English course'))),
      () => drag(t, find.text('English course'),
          t.getCenter(find.text('English course'))),
      () => drag(t, find.text('Films words'), const Offset(400, 350)),
    ];
    for (var i = 0; i < 50; i++) {
      await kinds[i % kinds.length]();
    }
    expect(store.others, isEmpty);
    expect(
        store.calls
            .every((c) => c.startsWith('move') || c.startsWith('reorder')),
        isTrue);
    expect(find.text('current'), findsOneWidget);
  });

  testWidgets(
      'the current collection dropped on a folder near the bin moves into it',
      (t) async {
    // Ten fillers put the folder in the second row, right above the bin
    // button: the dragged icon's rectangle reaches the bin.
    await pump(t,
        size: const Size(800, 400),
        before: [for (var i = 0; i < 10; i++) _coll('Filler $i', 1)]);
    final target = t.getCenter(find.text('English course'));
    final bin = t.getRect(find.byTooltip('Recycle bin'));
    expect(bin.overlaps(t.getRect(find.text('English course')).inflate(40)),
        isTrue,
        reason: 'the folder sits right above the bin');
    await drag(t, find.text('Phrasal verbs'), target);
    expect(store.calls, ['move ${phrasal.collectionId} -> f1 at null']);
    expect(find.text(refusedCurrentText), findsNothing);
  });
}
