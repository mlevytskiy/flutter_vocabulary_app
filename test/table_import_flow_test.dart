import 'dart:convert';
import 'dart:io' show Directory, HttpOverrides;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/link/link_fetcher.dart';
import 'package:flutter_vocabulary_app/core/link/link_import_messages.dart';
import 'package:flutter_vocabulary_app/core/link/link_page_reader.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/vocab_word.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';
import 'package:flutter_vocabulary_app/features/words/link_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/pdf_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/subtitle_import_flow.dart' show SubtitleFilmRow;
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

/// words-from-table W6 (AC-01, AC-03, AC-04, AC-05, AC-06, AC-07, AC-09,
/// AC-11): a table link → Words from table → results → Done, with fakes for
/// the clipboard, the fetcher and the collection's words.
class FakeFetcher extends LinkFetcher {
  LinkProbe answer = const LinkFailure(LinkFailureKind.cannotOpen);

  @override
  Future<LinkProbe> probe(Uri link, {CancelToken? cancel}) => Future.value(answer);
}

class FakeReader extends LinkPageReader {
  int reads = 0;

  @override
  Future<LinkPageRead> read(Uri finalUrl, {Duration budget = linkPageBudget, Future<void>? cancel}) async {
    reads++;
    return const LinkPageFailure(LinkPageFailureReason.noText);
  }
}

class FakePdfWords extends PdfWordsService {
  int calls = 0;

  @override
  Future<PdfWordsResult> pickWords({
    required String text,
    required List<({String text, String sentence})> highlights,
    required String rules,
    required String level,
    required int maximum,
    required List<String> collectionWords,
  }) {
    calls++;
    throw StateError('no AI for a table');
  }
}

const sheetLink = 'https://docs.google.com/spreadsheets/d/1SheetIdAbCdEfGhIjKlMnOp/edit#gid=0';
const sheetCanonical = 'https://docs.google.com/spreadsheets/d/1SheetIdAbCdEfGhIjKlMnOp';

LinkTable table(String csv, {String name = 'Teacher words'}) =>
    LinkTable(Uint8List.fromList(utf8.encode(csv)), name, sheetCanonical);

void main() {
  late FakeFetcher fetcher;
  late FakeReader reader;
  late FakePdfWords service;
  late List<String> held;
  late List<({List<VocabWord> words, LinkTableSource source, SubtitleFilmRow row})> added;
  late int pdfOpened;

  Future<void> pumpHost(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    fetcher = FakeFetcher();
    reader = FakeReader();
    service = FakePdfWords();
    held = ['harbour'];
    added = [];
    pdfOpened = 0;
    final container = ProviderContainer(overrides: [
      pdfWordsServiceProvider.overrideWithValue(service),
      linkFetcherProvider.overrideWithValue(fetcher),
      linkPageReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => runLinkImport(
                context: context,
                ref: ref,
                currentCollectionId: () => 'col-A',
                collectionWords: () => held,
                addPdfWords: (words, name, picture, row, fileUrl) => PdfAdded.newPicture,
                addPageWords: (words, source, row) {},
                addTableWords: (words, source, row) => added.add((words: words, source: source, row: row)),
                readClipboard: () async => sheetLink,
                openPdf: (bytes, name) async {
                  pdfOpened++;
                  return (file: null, failure: null);
                },
              ),
              child: const Text('import'),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> openLink(WidgetTester tester) async {
    await tester.tap(find.text('import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('AC-01, AC-03: a 3-column table → the dialog → results → Done adds the rows under the sheet',
      (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('Word,Translation,Example\n'
        'tide,приплив,The tide came in.\n'
        'moon,місяць,\n');
    await openLink(tester);
    expect(find.text('Words from table'), findsOneWidget);
    expect(find.text('Teacher words'), findsOneWidget);
    expect(find.text('Words from PDF'), findsNothing);
    await tester.tap(find.text('Import 2 words'));
    await tester.pumpAndSettle();
    expect(find.text('Vocabulary Found'), findsOneWidget);
    expect(find.text('Teacher words'), findsOneWidget);
    expect(find.text('Translation: приплив'), findsOneWidget);
    expect(find.text('Context: The tide came in.'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    final a = added.single;
    expect(a.words.map((w) => (w.word, w.translation)), [('tide', 'приплив'), ('moon', 'місяць')]);
    expect(a.source, (name: 'Teacher words', url: sheetCanonical));
    final tide = a.row(WordPair(word: 'tide', translation: 'приплив'));
    expect([tide.origin.typeOfSource, tide.origin.movieName], [SourceType.link, 'Teacher words']);
    expect([tide.context, tide.contextKind], ['The tide came in.', ContextKind.source]);
    final moon = a.row(WordPair(word: 'moon', translation: 'місяць'));
    expect([moon.context, moon.contextKind], ['', ContextKind.none]);
    expect(service.calls, 0, reason: 'no AI is used');
    expect(pdfOpened, 0);
    expect(reader.reads, 0);
  });

  testWidgets('AC-05: a Google Translate export, both directions, no English side skipped', (tester) async {
    await pumpHost(tester);
    held = [];
    fetcher.answer = table('English,Ukrainian,harbour,гавань\n'
        'Ukrainian,English,приплив,tide\n'
        'German,English,Hafen,port\n'
        'German,French,Haus,maison\n');
    await openLink(tester);
    await tester.tap(find.text('Import 4 words'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 row skipped'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.words.map((w) => (w.word, w.translation)),
        [('harbour', 'гавань'), ('tide', 'приплив'), ('port', 'Hafen')]);
  });

  testWidgets('AC-04: held, repeated and wordless rows are skipped and counted', (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('Word,Translation\n'
        'Harbour,гавань\n'
        'tide,приплив\n'
        'TIDE,приплив\n'
        ',порожньо\n'
        'moon,місяць\n');
    await openLink(tester);
    await tester.tap(find.text('Import 4 words'));
    await tester.pumpAndSettle();
    expect(find.text(
        '3 rows skipped: already in the collection, repeated, without a word or in another language'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.words.map((w) => w.word), ['tide', 'moon']);
  });

  testWidgets('AC-04: nothing new says so and Done adds nothing', (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('Word,Translation\nharbour,гавань\n');
    await openLink(tester);
    await tester.tap(find.text('Import 1 word'));
    await tester.pumpAndSettle();
    expect(find.text('No new words in this table.'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added, isEmpty);
  });

  testWidgets('AC-07: a table of more than 1 000 rows says only the first are read', (tester) async {
    await pumpHost(tester);
    held = [];
    fetcher.answer = table(['Word,Translation', for (var i = 0; i < 1005; i++) 'w$i,слово$i'].join('\n'));
    await openLink(tester);
    await tester.tap(find.text('Import 1000 words'));
    await tester.pumpAndSettle();
    expect(find.text('Only the first 1 000 rows are read'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.words.length, 1000);
  });

  testWidgets('AC-07: a table with no rows says so and opens nothing', (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('\n\n');
    await openLink(tester);
    expect(find.text(LinkImportMessages.noRows), findsOneWidget);
    expect(find.text('Words from table'), findsNothing);
  });

  testWidgets('review-3: a windows-1251 table is read by its charset', (tester) async {
    await pumpHost(tester);
    // "Word,Translation\ntide,приплив" with the Cyrillic in windows-1251.
    fetcher.answer = LinkTable(
        Uint8List.fromList([...ascii.encode('Word,Translation\ntide,'), 0xEF, 0xF0, 0xE8, 0xEF, 0xEB, 0xE8, 0xE2]),
        'Teacher words',
        sheetCanonical,
        charset: 'windows-1251');
    await openLink(tester);
    expect(find.text('приплив'), findsWidgets);
  });

  testWidgets('review-8: a header with no rows under it says there are no rows', (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('Word,Translation\n');
    await openLink(tester);
    expect(find.text(LinkImportMessages.noRows), findsOneWidget);
    expect(find.text('Words from table'), findsNothing);
  });

  testWidgets('Close in the dialog adds nothing', (tester) async {
    await pumpHost(tester);
    fetcher.answer = table('Word,Translation\ntide,приплив\n');
    await openLink(tester);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Vocabulary Found'), findsNothing);
    expect(added, isEmpty);
  });

  for (final c in [
    (LinkFailureKind.excel, LinkImportMessages.excel),
    (LinkFailureKind.sheetNotShared, LinkImportMessages.sheetNotShared),
    (LinkFailureKind.tableTooLarge, LinkImportMessages.tableTooLarge),
  ]) {
    testWidgets('AC-06, AC-07: the probe says ${c.$1.name}: "${c.$2}"', (tester) async {
      await pumpHost(tester);
      fetcher.answer = LinkFailure(c.$1);
      await openLink(tester);
      expect(find.text(c.$2), findsOneWidget);
      expect(find.text('Words from table'), findsNothing);
    });
  }

  test('review-5: a table over 64 KB reads in an isolate, at most 50 columns', () async {
    final line = List.generate(60, (i) => 'c$i').join(',');
    final bytes = Uint8List.fromList(utf8.encode(List.filled(400, line).join('\n')));
    expect(bytes.length, greaterThan(linkTableIsolateBytes));
    final data = await compute(readLinkTable, (bytes: bytes, charset: null));
    expect(data.rows.length, 400);
    expect(data.rows.first.length, 50);
    expect(data.columnsCut, isTrue);
  });

  test('the texts are the spec\'s', () {
    expect(LinkImportMessages.noRows, 'No rows to read in this table.');
    expect(LinkImportMessages.excel, 'This is an Excel file. Save it as Google Sheets or CSV and share that link.');
    expect(LinkImportMessages.sheetNotShared,
        "This sheet isn't shared with 'Anyone with the link'. Share it that way and try again.");
    expect(LinkImportMessages.tableTooLarge, 'This table is too large. The largest accepted is 5 MB.');
  });

  group('AC-09: the same sheet twice joins one table source', () {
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
      dir = Directory.systemTemp.createTempSync('table_import_flow_test');
      store = await CollectionStore.open(directory: dir.path);
      container = ProviderContainer(overrides: [collectionStoreProvider.overrideWith((ref) async => store)]);
      await container.read(wordsProvider.future);
      notifier = container.read(wordsProvider.notifier);
    });

    tearDown(() async {
      container.dispose();
      await store.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    List<SessionSource> sources() => container.read(wordsProvider).value!.sources;

    test('the open collection: one link source named after the sheet, no page text', () {
      final a = putLinkTableSource(notifier, (name: 'Teacher words', url: sheetCanonical));
      final b = putLinkTableSource(notifier, (name: 'Teacher words', url: 'https://drive.google.com/file/d/1SheetIdAbCdEfGhIjKlMnOp/view?usp=sharing'));
      expect(b, a);
      final s = sources().single;
      expect([s.id, s.kind, s.name, s.url, s.fullText], [a, SourceKind.link, 'Teacher words', sheetCanonical, null]);
    });

    test('a late Done joins the start collection\'s table source', () async {
      final other = container.read(wordsProvider).value!.collectionId;
      notifier.setPairs([WordPair(word: 'harbour', rowId: 'row-1'), WordPair()]);
      await notifier.flush();
      expect(await notifier.switchTo((await store.create(keep: true)).collectionId), isTrue);
      const sheet = (name: 'Teacher words', url: sheetCanonical);
      expect(await addLinkTableWordsTo(notifier, other, [WordPair(word: 'tide', translation: '')], sheet), isTrue);
      expect(await addLinkTableWordsTo(notifier, other, [WordPair(word: 'moon', translation: '')], sheet), isTrue);
      final c = (await store.byId(other))!;
      expect(c.sources.length, 1);
      expect([c.sources.single.kind, c.sources.single.url], [SourceKind.link, sheetCanonical]);
      expect([for (final w in c.words) if (w.word == 'tide' || w.word == 'moon') w.sourceId],
          [c.sources.single.id, c.sources.single.id]);
    });
  });
}
