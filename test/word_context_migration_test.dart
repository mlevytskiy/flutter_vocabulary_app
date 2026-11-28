import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/review_log.dart';
import 'package:flutter_vocabulary_app/core/models/story_run.dart';
import 'package:flutter_vocabulary_app/core/models/tag_library_entry.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/words/context_forms.dart';

/// gap-read word forms (owner Maksym 2026-11-28): a row's context lives in a
/// `WordContext`; the old flat fields move in once on store open, and every
/// store write fills the word's form by the rules.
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
  CollectionStore? store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('word_context_migration');
  });

  tearDown(() async {
    await store?.close();
    store = null;
    final left = Isar.getInstance('vocab');
    if (left != null && left.isOpen) await left.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('the old flat context fields move into WordContext on open, with the form found', () async {
    // A record as the build before WordContext wrote it.
    final isar = await Isar.open([
      WordCollectionSchema,
      StoryRunSchema,
      CollectionFolderSchema,
      TagLibraryEntrySchema,
      ReviewLogSchema,
    ], directory: dir.path, name: 'vocab');
    final old = WordPair(word: 'drive', translation: 'їхати', rowId: 'r1')
      ..legacyContext = 'She drove home late.'
      ..legacyContextKind = ContextKind.source
      ..legacyContextTried = true
      ..legacySentenceTranslation = 'Вона поїхала додому пізно.'
      ..legacySentenceTranslationOf = 'She drove home late.';
    await isar.writeTxn(() => isar.wordCollections.put(WordCollection()
      ..collectionId = 'c1'
      ..updatedAt = DateTime(2026, 11, 1)
      ..lastLocalModifiedAt = DateTime(2026, 11, 1)
      ..words = [old]));

    store = await CollectionStore.open(directory: dir.path);
    final w = (await store!.byId('c1'))!.words.single;
    expect(w.context, 'She drove home late.');
    expect(w.contextKind, ContextKind.source);
    expect(w.contextTried, isTrue);
    expect(w.sentenceTranslation, 'Вона поїхала додому пізно.');
    expect(w.sentenceTranslationOf, 'She drove home late.');
    expect(w.contextForm, 'drove');
    expect(w.hasLegacyContext, isFalse, reason: 'emptied');
  });

  test('every store write fills the form; a stale one is found again; one the rules cannot read stays empty',
      () async {
    store = await CollectionStore.open(directory: dir.path);
    final c = await store!.create(keep: true, name: 'Forms');
    c.words = [
      WordPair(word: 'come up', translation: 'т', rowId: 'a', context: 'Then he came it up again.'),
      WordPair(word: 'bring over', translation: 'т', rowId: 'b', context: 'She fetched it over.'),
      WordPair(word: 'bring over', translation: 'т', rowId: 'c', context: 'She fetched it over.', contextForm: 'fetched it over'),
    ];
    await store!.put(c);
    var words = (await store!.byId(c.collectionId))!.words;
    expect(words.map((w) => w.contextForm), ['came it up', null, 'fetched it over']);
    expect(needsLocatedForm(words[1]), isTrue);
    expect(needsLocatedForm(words[2]), isFalse, reason: "a form the context holds is kept, the AI's too");

    await store!.update(c.collectionId, (c) => c.words.first.context = 'It will come up soon.');
    words = (await store!.byId(c.collectionId))!.words;
    expect(words.first.contextForm, 'come up', reason: 'a new sentence, its own form');
  });

  test('a new sentence drops the old form at once; a copy keeps everything', () {
    final w = WordPair(word: 'drive', context: 'She drove.', contextForm: 'drove');
    final copy = w.copy();
    expect(copy.contextForm, 'drove');
    w.context = 'I drive.';
    expect(w.contextForm, isNull);
    expect(copy.contextForm, 'drove', reason: 'its own WordContext');
    expect(WordPair.fromJson(copy.toJson()).contextForm, 'drove');
  });
}
