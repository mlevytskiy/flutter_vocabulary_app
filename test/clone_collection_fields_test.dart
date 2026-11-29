import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';

/// clone-shared-collection T07: the original-page fields survive autosave.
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
  final gone = DateTime(2026, 11, 1, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('clone_fields_test');
    store = await CollectionStore.open(directory: dir.path);
  });

  tearDown(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<String> withFields() async {
    final id = (await store.create(keep: true)).collectionId;
    await store.update(id, (c) {
      c.originalPageId = 'page-1';
      c.originalPageRev = 4;
      c.originalPageGoneAt = gone;
      c.originalPageBase = '{"rows":[]}';
    });
    return id;
  }

  test('a put of a copy without the fields keeps the stored values', () async {
    final id = await withFields();
    final copy = WordCollection()
      ..collectionId = id
      ..updatedAt = DateTime(2026, 11, 2)
      ..lastLocalModifiedAt = DateTime(2026, 11, 2)
      ..words = [WordPair(word: 'a', translation: 'b')];
    await store.put(copy);
    final s = (await store.byId(id))!;
    expect(s.words.single.word, 'a');
    expect(s.originalPageId, 'page-1');
    expect(s.originalPageRev, 4);
    expect(s.originalPageGoneAt, gone);
    expect(s.originalPageBase, '{"rows":[]}');
  });

  test('update sets and clears them; the index finds the clone', () async {
    final id = await withFields();
    final isar = Isar.getInstance('vocab')!;
    final hit =
        await isar.wordCollections.where().originalPageIdEqualTo('page-1').findAll();
    expect([for (final c in hit) c.collectionId], [id]);

    await store.update(id, (c) {
      c.originalPageId = null;
      c.originalPageRev = null;
      c.originalPageGoneAt = null;
      c.originalPageBase = null;
    });
    final s = (await store.byId(id))!;
    expect(s.originalPageId, isNull);
    expect(s.originalPageRev, isNull);
    expect(s.originalPageGoneAt, isNull);
    expect(s.originalPageBase, isNull);
    expect(
        await isar.wordCollections.where().originalPageIdEqualTo('page-1').count(),
        0);
  });
}
