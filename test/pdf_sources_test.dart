import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

/// words-from-pdf T10 (AC-07, AC-20, ADR-0007): a PDF is a source of its own,
/// reused by name inside one collection, also when Done lands late.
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
  late ProviderContainer container;
  late WordsNotifier notifier;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('pdf_sources_test');
    store = await CollectionStore.open(directory: dir.path);
    container = ProviderContainer(overrides: [
      collectionStoreProvider.overrideWith((ref) async => store),
    ]);
    await container.read(wordsProvider.future);
    notifier = container.read(wordsProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  List<SessionSource> sources() => container.read(wordsProvider).value!.sources;

  test('a new PDF is added as a pdf source with its picture', () {
    final id = notifier.upsertPdfSource('Biology notes', pictureFileName: 'p1.jpg');
    expect(id, startsWith('pdf-'));
    expect(RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(id), isTrue);
    final s = sources().single;
    expect([s.id, s.kind, s.name, s.fileName], [id, SourceKind.pdf, 'Biology notes', 'p1.jpg']);
  });

  test('the same name reuses the source and keeps the old picture', () {
    final a = notifier.upsertPdfSource('Biology notes', pictureFileName: 'p1.jpg');
    final b = notifier.upsertPdfSource('Biology notes', pictureFileName: 'p2.jpg');
    final other = notifier.upsertPdfSource('Other', pictureFileName: 'p3.jpg');
    expect(b, a);
    expect(other, isNot(a));
    expect([for (final s in sources()) '${s.name}|${s.fileName}'], ['Biology notes|p1.jpg', 'Other|p3.jpg']);
  });

  test('AC-27: the source keeps a link to the picked file; a reused one gets the newest', () {
    final a = notifier.upsertPdfSource('Biology notes', pictureFileName: 'p1.jpg', fileUrl: 'file:///tmp/a/Biology%20notes.pdf');
    expect(sources().single.url, 'file:///tmp/a/Biology%20notes.pdf');
    final b = notifier.upsertPdfSource('Biology notes', pictureFileName: 'p2.jpg', fileUrl: 'file:///tmp/b/Biology%20notes.pdf');
    expect(b, a);
    final s = sources().single;
    expect([s.fileName, s.url], ['p1.jpg', 'file:///tmp/b/Biology%20notes.pdf']);
  });

  test('a film or set with the same name is not reused', () {
    final film = notifier.upsertSubtitlesSource('Harbour');
    expect(notifier.upsertPdfSource('Harbour', pictureFileName: 'p.jpg'), isNot(film));
    expect(sources().length, 2);
  });

  group('addWordsTo', () {
    late String a;
    late String b;

    setUp(() async {
      a = container.read(wordsProvider).value!.collectionId;
      notifier.setPairs([WordPair(word: 'tide', rowId: 'row-1'), WordPair()]);
      await notifier.flush();
      b = (await store.create(keep: true)).collectionId;
      expect(await notifier.switchTo(b), isTrue);
    });

    Future<List<WordPair>> wordsOf(String id) async =>
        (await store.byId(id))!.words.where((w) => !w.isEmpty).toList();

    test('a non-current collection gets the rows and the PDF source; the current one is untouched', () async {
      final ok = await notifier.addWordsTo(a, [WordPair(word: 'gull'), WordPair(word: 'wave')],
          pdf: (name: 'Biology notes', pictureFileName: 'p1.jpg'));
      expect(ok, isTrue);
      final stored = (await store.byId(a))!;
      final s = stored.sources.single;
      expect([s.kind, s.name, s.fileName], [SourceKind.pdf, 'Biology notes', 'p1.jpg']);
      final words = await wordsOf(a);
      expect(words.map((w) => w.word), ['tide', 'gull', 'wave']);
      expect(words.skip(1).map((w) => w.sourceId), [s.id, s.id]);
      expect(words.every((w) => w.rowId.isNotEmpty), isTrue);
      expect(await wordsOf(b), isEmpty);
      expect((await store.byId(b))!.sources, isEmpty);
    });

    test('a second late Done with the same name reuses the source and its picture', () async {
      await notifier.addWordsTo(a, [WordPair(word: 'gull')], pdf: (name: 'N', pictureFileName: 'p1.jpg'));
      await notifier.addWordsTo(a, [WordPair(word: 'wave')], pdf: (name: 'N', pictureFileName: 'p2.jpg'));
      final stored = (await store.byId(a))!;
      expect([for (final s in stored.sources) s.fileName], ['p1.jpg']);
      expect((await wordsOf(a)).skip(1).map((w) => w.sourceId).toSet().length, 1);
    });

    test('AC-27: a late Done stores the link, and a reused source gets the newest', () async {
      await notifier.addWordsTo(a, [WordPair(word: 'gull')],
          pdf: (name: 'N', pictureFileName: 'p1.jpg'), pdfFileUrl: 'file:///x/N.pdf');
      expect((await store.byId(a))!.sources.single.url, 'file:///x/N.pdf');
      await notifier.addWordsTo(a, [WordPair(word: 'wave')],
          pdf: (name: 'N', pictureFileName: 'p2.jpg'), pdfFileUrl: 'file:///y/N.pdf');
      final s = (await store.byId(a))!.sources.single;
      expect([s.fileName, s.url], ['p1.jpg', 'file:///y/N.pdf']);
    });

    test('an erased collection gets nothing', () async {
      await store.bin(a);
      await store.erase(a);
      expect(await notifier.addWordsTo(a, [WordPair(word: 'gull')], pdf: (name: 'N', pictureFileName: 'p1.jpg')),
          isFalse);
      expect(await store.byId(a), isNull);
      expect(await wordsOf(b), isEmpty);
      expect((await store.byId(b))!.sources, isEmpty);
    });
  });
}
