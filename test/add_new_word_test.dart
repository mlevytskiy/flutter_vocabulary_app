import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/words/words_screen.dart';

import 'seed_collections.dart';

/// words-from-ai AC-01: + → Add new word scrolls to the blank row at the end
/// of a long list and focuses its Word field (keyboard up).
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

  testWidgets('AC-01: Add new word scrolls to the end and focuses the blank Word field', (tester) async {
    // 500 px wide: the test font draws every letter as a full square, so the
    // dial's longest label needs more room than on a phone.
    tester.view.physicalSize = const Size(1500, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    late Directory dir;
    late CollectionStore store;
    await tester.runAsync(() async {
      dir = Directory.systemTemp.createTempSync('add_new_word_test');
      store = await CollectionStore.open(directory: dir.path);
      final collection = WordCollection.create()
        ..words = [for (var i = 0; i < 40; i++) WordPair(word: 'word$i', translation: 'т$i')];
      await seedCollection(store, collection);
      await store.setCurrentCollectionId(collection.collectionId);
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
    });
    final container = ProviderContainer(overrides: [
      collectionStoreProvider.overrideWith((ref) async => store),
    ]);
    await tester.runAsync(() => container.read(wordsProvider.future));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: WordsScreen()),
    ));
    await tester.pump();
    await tester.pump();

    bool isWord(Widget w) => w is TextField && w.decoration?.labelText == 'Word';
    expect(find.byWidgetPredicate((w) => isWord(w) && (w as TextField).controller!.text.isEmpty), findsNothing,
        reason: 'the blank row starts off screen');

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add new word'));
    await tester.pumpAndSettle();

    final blank = find.byWidgetPredicate((w) => isWord(w) && (w as TextField).controller!.text.isEmpty);
    expect(blank, findsOneWidget, reason: 'scrolled to the blank row');
    final field = tester.widget<TextField>(blank);
    expect(field.focusNode!.hasFocus, isTrue, reason: 'its Word field has focus');
    expect(tester.testTextInput.isVisible, isTrue, reason: 'the keyboard shows');
    final plus = tester.getRect(find.ancestor(of: find.byIcon(Icons.add), matching: find.byType(FloatingActionButton)));
    expect(tester.getRect(blank).bottom, lessThanOrEqualTo(plus.top), reason: 'not behind the round buttons');
    expect(container.read(wordsProvider).value!.words.where((w) => w.isEmpty), hasLength(1),
        reason: 'no second blank row');

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  }, timeout: const Timeout(Duration(seconds: 60)));
}
