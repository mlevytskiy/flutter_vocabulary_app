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

/// words-from-link L5 (AC-13, ADR-0006): link sources join by cleaned address.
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
    dir = Directory.systemTemp.createTempSync('link_sources_test');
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

  test('a link joins by cleaned address, keeping the openable url', () {
    final a = notifier.upsertLinkSource(SourceKind.link, 'Page', 'https://example.com/a?utm_source=x#top');
    final b = notifier.upsertLinkSource(SourceKind.link, 'Page again', 'https://example.com/a');
    expect(b, a);
    expect(sources().length, 1);
    expect(sources().single.kind, SourceKind.link);
    expect(sources().single.url, 'https://example.com/a?utm_source=x#top');
    expect(a, startsWith('link-'));
  });

  test('a PDF found by link joins a link source with the same address', () {
    final a = notifier.upsertLinkSource(SourceKind.link, 'Page', 'https://example.com/f.pdf');
    final b = notifier.upsertLinkSource(SourceKind.pdf, 'f', 'https://example.com/f.pdf', pictureFileName: 'p.jpg');
    expect(b, a);
    expect(sources().length, 1);
  });

  test('a new pdf link source is a pdf source with its picture and url', () {
    final id = notifier.upsertLinkSource(SourceKind.pdf, 'f', 'https://example.com/f.pdf', pictureFileName: 'p.jpg');
    final s = sources().single;
    expect([s.id, s.kind, s.fileName, s.url], [id, SourceKind.pdf, 'p.jpg', 'https://example.com/f.pdf']);
  });

  test('a PDF picked as a file never joins a link source and keeps its url', () {
    final link = notifier.upsertLinkSource(SourceKind.pdf, 'Notes', 'https://example.com/n.pdf', pictureFileName: 'p.jpg');
    final file = notifier.upsertPdfSource('Notes', pictureFileName: 'q.jpg', fileUrl: 'file:///tmp/Notes.pdf');
    expect(file, isNot(link));
    expect(sources().length, 2);
    expect(sources().first.url, 'https://example.com/n.pdf');
  });

  test('a PDF picked as a file joins a file PDF source by name', () {
    final a = notifier.upsertPdfSource('Notes', pictureFileName: 'q.jpg', fileUrl: 'file:///a/Notes.pdf');
    final b = notifier.upsertPdfSource('Notes', pictureFileName: 'r.jpg', fileUrl: 'file:///b/Notes.pdf');
    expect(b, a);
    expect(sources().single.url, 'file:///b/Notes.pdf');
  });

  test('a PDF source without a url is joined by name', () {
    final a = notifier.upsertPdfSource('Notes', pictureFileName: 'q.jpg');
    expect(notifier.upsertPdfSource('Notes', pictureFileName: 'r.jpg'), a);
  });

  test('addWordsTo with link: joins by address in another collection', () async {
    final a = container.read(wordsProvider).value!.collectionId;
    notifier.setPairs([WordPair(word: 'tide', rowId: 'row-1'), WordPair()]);
    await notifier.flush();
    final b = (await store.create(keep: true)).collectionId;
    expect(await notifier.switchTo(b), isTrue);
    await notifier.addWordsTo(a, [WordPair(word: 'x')],
        link: (kind: SourceKind.link, name: 'Page', url: 'https://example.com/a?utm_medium=y', pictureFileName: null));
    await notifier.addWordsTo(a, [WordPair(word: 'y')],
        link: (kind: SourceKind.link, name: 'Page', url: 'https://example.com/a', pictureFileName: null));
    final c = (await store.byId(a))!;
    expect(c.sources.length, 1);
    expect(c.sources.single.url, 'https://example.com/a?utm_medium=y');
    final ids = {for (final w in c.words.where((w) => w.word == 'x' || w.word == 'y')) w.sourceId};
    expect(ids, {c.sources.single.id});
  });
}
