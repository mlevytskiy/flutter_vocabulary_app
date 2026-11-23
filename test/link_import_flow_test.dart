import 'dart:async';
import 'dart:io' show Directory, HttpOverrides;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/features/words/link_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/pdf_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/subtitle_import_flow.dart' show SubtitleFilmRow;
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

/// words-from-link L12: the From web link flow — link dialog → Opening link…
/// → the PDF import, or web settings ↔ text view → progress → results → Done
/// — with fakes for the clipboard, fetcher, page reader and service.
class FakeFetcher extends LinkFetcher {
  final probed = <Uri>[];
  CancelToken? token;
  LinkProbe answer = const LinkFailure(LinkFailureKind.cannotOpen);
  Completer<LinkProbe>? pending;

  @override
  Future<LinkProbe> probe(Uri link, {CancelToken? cancel}) {
    probed.add(link);
    token = cancel;
    if (pending != null) return pending!.future;
    return Future.value(answer);
  }
}

class FakeReader extends LinkPageReader {
  final reads = <({Uri url, Duration budget})>[];
  LinkPageRead answer = const LinkPageFailure(LinkPageFailureReason.noText);
  Completer<LinkPageRead>? pending;
  bool cancelled = false;

  @override
  Future<LinkPageRead> read(Uri finalUrl, {Duration budget = linkPageBudget, Future<void>? cancel}) async {
    reads.add((url: finalUrl, budget: budget));
    cancel?.then((_) => cancelled = true);
    if (pending == null) return answer;
    view.value = const SizedBox(key: Key('hidden-page'));
    final r = await pending!.future;
    view.value = null;
    return r;
  }
}

class FakePdfWords extends PdfWordsService {
  final calls = <Map<String, Object>>[];
  Completer<PdfWordsResult>? pending;

  @override
  Future<PdfWordsResult> pickWords({
    required String text,
    required List<({String text, String sentence})> highlights,
    required String rules,
    required String level,
    required int maximum,
    required List<String> collectionWords,
  }) {
    calls.add({'text': text, 'highlights': highlights, 'maximum': maximum, 'collectionWords': collectionWords});
    pending = Completer();
    return pending!.future;
  }
}

class FakePhotos extends SourcePhotoStore {
  final kept = <SessionSource>[];

  @override
  Future<SessionSource?> keep(Uint8List bytes, {DateTime? takenAt}) async {
    final s = SessionSource()
      ..id = 'pic${kept.length}'
      ..fileName = 'pic${kept.length}.jpg';
    kept.add(s);
    return s;
  }

  @override
  Future<void> delete(SessionSource photo) async {}
}

class FakePdf implements PdfImportFile {
  FakePdf(this.pageCount);
  @override
  final int pageCount;

  @override
  Future<String?> pageText(int page) async => 'Page $page text.';

  @override
  Future<Uint8List?> firstPageJpeg() async => Uint8List.fromList([1, 2, 3]);

  @override
  Widget pages(BuildContext context, PdfPageViewHooks hooks) => const SizedBox();

  @override
  void dispose() {}
}

PdfWordsResult answer(List<PdfPickedWord> words) => PdfWordsResult(
      words: words,
      model: 'claude-sonnet-5',
      aiDuration: const Duration(seconds: 3),
      inputTokens: 5000,
      outputTokens: 1000,
    );

const paragraphs = [
  'How tides work',
  'You must take into account the pull of the moon when you plan a long walk on the beach.',
  'The second paragraph talks about the sun and the wind over the open sea.',
];
const pageTitle = 'How tides work';
const articleUrl = 'https://example.org/tides';
const moonSentence = 'You must take into account the pull of the moon when you plan a long walk on the beach.';
const moon = PdfPickedWord(
    word: 'moon', translation: 'місяць', definition: 'It goes round the earth.', context: moonSentence, highlight: true, inCollection: false);
const sea = PdfPickedWord(
    word: 'sea', translation: 'море', definition: 'Salt water.', context: 'The wind over the open sea.', highlight: false, inCollection: false);

final pdfBytes = Uint8List.fromList([37, 80, 68, 70, 45]);
const deckLink = 'https://docs.google.com/presentation/d/1AbCdEfGhIjKlMnOpQrStUv/edit?usp=sharing';
const deckCanonical = 'https://docs.google.com/presentation/d/1AbCdEfGhIjKlMnOpQrStUv';

void main() {
  late FakeFetcher fetcher;
  late FakeReader reader;
  late FakePdfWords service;
  late String? clipboard;
  late String collectionId;
  late List<({Uint8List bytes, String name})> openedPdf;
  late List<({List<VocabWord> words, String name, SubtitleFilmRow row, String? fileUrl})> pdfAdded;
  late List<({List<VocabWord> words, LinkPageSource source, SubtitleFilmRow row})> pageAdded;
  late List<({String id, List<VocabWord> words, LinkPageSource source})> pageAddedLate;

  Future<void> pumpHost(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({HighlightCoachSeenNotifier.prefsKey: HighlightCoachSeenNotifier.shows}); // no coach card
    fetcher = FakeFetcher();
    reader = FakeReader();
    service = FakePdfWords();
    clipboard = articleUrl;
    collectionId = 'col-A';
    openedPdf = [];
    pdfAdded = [];
    pageAdded = [];
    pageAddedLate = [];
    final container = ProviderContainer(overrides: [
      pdfWordsServiceProvider.overrideWithValue(service),
      sourcePhotoStoreProvider.overrideWithValue(FakePhotos()),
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
                currentCollectionId: () => collectionId,
                collectionWords: () => const ['harbour'],
                addPdfWords: (words, name, picture, row, fileUrl) {
                  pdfAdded.add((words: words, name: name, row: row, fileUrl: fileUrl));
                  return PdfAdded.newPicture;
                },
                addPageWords: (words, source, row) => pageAdded.add((words: words, source: source, row: row)),
                addPageWordsTo: (id, words, source, row) async =>
                    pageAddedLate.add((id: id, words: words, source: source)),
                readClipboard: () async => clipboard,
                openPdf: (bytes, name) async {
                  openedPdf.add((bytes: bytes, name: name));
                  return (file: FakePdf(4), failure: null);
                },
              ),
              child: const Text('import'),
            ),
          ),
        ),
      ),
    ));
  }

  /// + → link dialog (prefilled from the clipboard) → Next.
  Future<void> openLink(WidgetTester tester) async {
    await tester.tap(find.text('import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  RenderParagraph paragraph(WidgetTester tester, int n) =>
      tester.renderObject<RenderParagraph>(find.byKey(ValueKey('link-paragraph-$n')));

  Future<void> tapWord(WidgetTester tester, int n, String word) async {
    final p = paragraph(tester, n);
    final s = paragraphs[n - 1].indexOf(word);
    final box = p.getBoxesForSelection(TextSelection(baseOffset: s, extentOffset: s + word.length)).first;
    await tester.tapAt(p.localToGlobal(box.toRect().center));
    await tester.pump(const Duration(milliseconds: 400));
  }

  void pageAnswers() {
    reader.answer = const LinkPageText(pageTitle, paragraphs, headings: {1});
    fetcher.answer = LinkPage(Uri.parse(articleUrl), const Duration(seconds: 25));
  }

  /// A page opened to the text view with "moon" highlighted.
  Future<void> toTextView(WidgetTester tester) async {
    pageAnswers();
    await openLink(tester);
    expect(find.text('Words from web page'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tapWord(tester, 2, 'moon');
  }

  Future<void> getWordsAndDone(WidgetTester tester, {void Function()? beforeDone}) async {
    await tester.tap(find.text('Get words'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    service.pending!.complete(answer([moon, sea]));
    await tester.pumpAndSettle();
    beforeDone?.call();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  }

  group('AC-02, AC-03: a link that sends a PDF goes on in the PDF import', () {
    testWidgets('a Google Slides link: its export bytes and canonical url', (tester) async {
      await pumpHost(tester);
      clipboard = deckLink;
      fetcher.answer = LinkPdf(pdfBytes, 'Lecture deck.pdf', deckCanonical);
      await openLink(tester);
      expect(fetcher.probed.single, Uri.parse(deckLink));
      expect(openedPdf.single.bytes, pdfBytes);
      expect(openedPdf.single.name, 'Lecture deck.pdf');
      expect(find.text('Words from PDF'), findsOneWidget);
      expect(reader.reads, isEmpty);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get words'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      service.pending!.complete(answer([sea]));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(pdfAdded.single.fileUrl, deckCanonical);
      expect(pdfAdded.single.name, 'Lecture deck');
    });

    testWidgets('a link whose answer is a PDF: the final address is kept', (tester) async {
      await pumpHost(tester);
      clipboard = 'https://example.com/download?id=7';
      fetcher.answer = LinkPdf(pdfBytes, 'notes.pdf', 'https://cdn.example.com/notes.pdf');
      await openLink(tester);
      expect(openedPdf.single.name, 'notes.pdf');
      expect(find.text('Words from PDF'), findsOneWidget);
    });
  });

  group('AC-04: a web page', () {
    testWidgets('the clipboard link opens the page, Get words sends the chosen text, Done adds under the page',
        (tester) async {
      await pumpHost(tester);
      pageAnswers();
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(find.text(articleUrl), findsOneWidget, reason: 'the clipboard link is in the field');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(reader.reads.single.url, Uri.parse(articleUrl));
      expect(reader.reads.single.budget, const Duration(seconds: 25), reason: 'the rest of the 30 s');
      expect(find.text('Words from web page'), findsOneWidget);
      expect(find.text(pageTitle), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('example.org'), findsOneWidget, reason: 'the site in the top bar');
      final theme = Theme.of(tester.element(find.text(paragraphs[1])));
      expect(paragraph(tester, 1).text.style!.fontSize, theme.textTheme.titleMedium!.fontSize,
          reason: 'the heading paragraph in the title style');
      await tapWord(tester, 2, 'moon');
      expect(service.calls, isEmpty, reason: 'AC-15: nothing counts before Get words');

      await getWordsAndDone(tester, beforeDone: () => expect(find.text(pageTitle), findsOneWidget));
      final call = service.calls.single;
      expect(call['text'], paragraphs.join('\n\n'));
      expect(call['highlights'], [(text: 'moon', sentence: moonSentence)]);

      final add = pageAdded.single;
      expect([add.source.name, add.source.url, add.source.fullText], [pageTitle, articleUrl, paragraphs.join('\n\n')]);
      expect(add.words.map((w) => w.word), ['moon', 'sea']);
      final row = add.row(WordPair(word: 'moon', translation: ''));
      expect(row.origin.typeOfSource, SourceType.link);
      expect(row.origin.movieName, pageTitle);
      expect(row.context, moonSentence);
      expect(row.contextKind, ContextKind.source);
      expect(pdfAdded, isEmpty);
    });

    testWidgets('a late Done goes to the collection Get words started in', (tester) async {
      await pumpHost(tester);
      await toTextView(tester);
      await getWordsAndDone(tester, beforeDone: () => collectionId = 'col-B');
      expect(pageAdded, isEmpty);
      expect(pageAddedLate.single.id, 'col-A');
      expect(pageAddedLate.single.source.url, articleUrl);
    });

    testWidgets('AC-24: Back keeps the highlights and the settings', (tester) async {
      await pumpHost(tester);
      await toTextView(tester);
      expect(find.text('1 highlighted · up to 20 words'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Words from web page'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('1 highlighted · up to 20 words'), findsOneWidget);
    });

    testWidgets('a page without a title is named by its site', (tester) async {
      await pumpHost(tester);
      pageAnswers();
      reader.answer = const LinkPageText('', paragraphs);
      await openLink(tester);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tapWord(tester, 2, 'moon');
      await getWordsAndDone(tester);
      expect(pageAdded.single.source.name, 'example.org');
    });

    testWidgets('AC-13: the page\'s own final address is the source\'s and the top bar\'s', (tester) async {
      await pumpHost(tester);
      pageAnswers();
      final moved = Uri.parse('https://news.example.net/tides?id=7');
      reader.answer = LinkPageText('', paragraphs, url: moved);
      await openLink(tester);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('news.example.net'), findsWidgets, reason: 'the site in the top bar');
      await tapWord(tester, 2, 'moon');
      await getWordsAndDone(tester);
      expect(pageAdded.single.source.url, moved.toString());
      expect(pageAdded.single.source.name, 'news.example.net');
    });

    testWidgets('AC-15: no English text after Get words has the PDF message', (tester) async {
      await pumpHost(tester);
      await toTextView(tester);
      await tester.tap(find.text('Get words'));
      await tester.pump();
      service.pending!.completeError(PdfWordsException(PdfWordsError.noEnglish, 'test'));
      await tester.pumpAndSettle();
      expect(find.text(PdfImportMessages.noEnglish), findsOneWidget);
      expect(pageAdded, isEmpty);
    });
  });

  testWidgets('AC-04: a page\'s progress says "Picking words from the page…"', (tester) async {
    await pumpHost(tester);
    await toTextView(tester);
    await tester.tap(find.text('Get words'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Picking words from the page…'), findsOneWidget);
    expect(find.text('Picking words from the PDF…'), findsNothing);
    service.pending!.complete(answer([moon]));
    await tester.pumpAndSettle();
  });

  group('AC-05 … AC-08, AC-17: every failure has its message, nothing is picked', () {
    testWidgets('AC-05: a loopback address is refused in the dialog, nothing is opened', (tester) async {
      await pumpHost(tester);
      clipboard = 'http://127.0.0.1/admin';
      await openLink(tester);
      expect(find.text(LinkImportMessages.notWebLink), findsOneWidget);
      expect(fetcher.probed, isEmpty);
    });

    for (final c in [
      (LinkFailureKind.unsafe, LinkImportMessages.notWebLink),
      (LinkFailureKind.notShared, LinkImportMessages.notShared),
      (LinkFailureKind.notPdfDrive, LinkImportMessages.notPdfDrive),
      (LinkFailureKind.driveBlocked, LinkImportMessages.driveBlocked),
      (LinkFailureKind.tooLarge, LinkImportMessages.tooLarge),
      (LinkFailureKind.timedOut, LinkImportMessages.timedOut),
      (LinkFailureKind.cannotOpen, LinkImportMessages.cannotOpen),
    ]) {
      testWidgets('the probe says ${c.$1.name}: "${c.$2}"', (tester) async {
        await pumpHost(tester);
        fetcher.answer = LinkFailure(c.$1);
        await openLink(tester);
        expect(find.text(c.$2), findsOneWidget);
        expect(find.text('Opening link…'), findsNothing);
        expect(reader.reads, isEmpty);
        expect(openedPdf, isEmpty);
        expect(service.calls, isEmpty);
      });
    }

    for (final c in [
      (LinkPageFailureReason.wall, LinkImportMessages.wall),
      (LinkPageFailureReason.noText, LinkImportMessages.noText),
      (LinkPageFailureReason.timedOut, LinkImportMessages.timedOut),
      (LinkPageFailureReason.unsafe, LinkImportMessages.notWebLink),
      (LinkPageFailureReason.cannotOpen, LinkImportMessages.cannotOpen),
    ]) {
      testWidgets('the page reads ${c.$1.name}: "${c.$2}"', (tester) async {
        await pumpHost(tester);
        pageAnswers();
        reader.answer = LinkPageFailure(c.$1);
        await openLink(tester);
        expect(find.text(c.$2), findsOneWidget);
        expect(find.text('Words from web page'), findsNothing);
        expect(service.calls, isEmpty);
      });
    }

    testWidgets('an exception while opening says it cannot be opened, not "Paste a web link"', (tester) async {
      await pumpHost(tester);
      fetcher.pending = Completer();
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pump();
      fetcher.pending!.completeError(StateError('boom'));
      await tester.pumpAndSettle();
      expect(find.text(LinkImportMessages.cannotOpen), findsOneWidget);
      expect(find.text(LinkImportMessages.notWebLink), findsNothing);
    });

    test('the texts are the spec\'s', () {
      expect(LinkImportMessages.notWebLink, "This link can't be opened. Paste a web link (https://…).");
      expect(LinkImportMessages.cannotOpen, "This link can't be opened. Check it and try again.");
      expect(LinkImportMessages.notShared,
          "This file isn't shared with 'Anyone with the link'. Share it that way, or download it and use From PDF.");
      expect(LinkImportMessages.tooLarge, 'This file is too large. The largest accepted is 50 MB.');
      expect(LinkImportMessages.noText, 'No text to read on this page.');
      expect(LinkImportMessages.timedOut, 'The link took too long to open. Try again.');
      expect(LinkImportMessages.wall, 'This page blocks reading. Open it in a browser, or download it.');
      expect(LinkImportMessages.linkGone, "This link can't be opened any more.");
      expect(LinkImportMessages.notPdfDrive,
          "This Drive file isn't a PDF or a Google document. Download it as PDF and use From PDF.");
      expect(LinkImportMessages.driveBlocked, "Can't download this Drive file. Download it and use From PDF.");
    });
  });

  group('AC-11: Cancel in Opening link…', () {
    testWidgets('while the link opens: it stops, nothing is read, no message', (tester) async {
      await pumpHost(tester);
      fetcher.pending = Completer();
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Opening link…'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(fetcher.token!.isCancelled, isTrue);
      fetcher.pending!.complete(LinkPage(Uri.parse(articleUrl), const Duration(seconds: 20)));
      await tester.pumpAndSettle();
      expect(find.text('Opening link…'), findsNothing);
      expect(reader.reads, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('import'), findsOneWidget);
    });

    testWidgets('while the page is read in the dialog: the hidden page is there, Cancel stops the read', (tester) async {
      await pumpHost(tester);
      pageAnswers();
      reader.pending = Completer();
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Opening link…'), findsOneWidget);
      expect(find.byKey(const Key('hidden-page')), findsOneWidget, reason: 'the reader host is inside the dialog');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(reader.cancelled, isTrue);
      reader.pending!.complete(const LinkPageText(pageTitle, paragraphs));
      await tester.pumpAndSettle();
      expect(find.text('Words from web page'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('AC-13: where a page import\'s Done puts its words', () {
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
      SharedPreferences.setMockInitialValues({HighlightCoachSeenNotifier.prefsKey: HighlightCoachSeenNotifier.shows}); // no coach card
      dir = Directory.systemTemp.createTempSync('link_import_flow_test');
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

    test('a page becomes one link source; the same page with utm and www. joins it', () {
      final a = putLinkPageSource(notifier, (name: pageTitle, url: articleUrl, fullText: 'The text.'));
      final s = sources().single;
      expect([s.id, s.kind, s.name, s.url, s.fullText], [a, SourceKind.link, pageTitle, articleUrl, 'The text.']);
      final b = putLinkPageSource(
          notifier, (name: 'Tides', url: 'http://www.example.org/tides/?utm_source=x#top', fullText: 'Other.'));
      expect(b, a);
      expect(sources().length, 1);
    });

    test('two unrelated pages both titled "Home" stay separate', () {
      final a = putLinkPageSource(notifier, (name: 'Home', url: 'https://one.example/', fullText: 'One.'));
      final b = putLinkPageSource(notifier, (name: 'Home', url: 'https://two.example/', fullText: 'Two.'));
      expect(a, isNot(b));
      expect(sources().length, 2);
    });

    test('a late Done joins the start collection\'s page source', () async {
      final other = container.read(wordsProvider).value!.collectionId;
      notifier.setPairs([WordPair(word: 'harbour', rowId: 'row-1'), WordPair()]);
      await notifier.flush();
      expect(await notifier.switchTo((await store.create(keep: true)).collectionId), isTrue);
      const page = (name: pageTitle, url: articleUrl, fullText: 'The text.');
      expect(await addLinkPageWordsTo(notifier, other, [WordPair(word: 'moon', translation: '')], page), isTrue);
      expect(
          await addLinkPageWordsTo(notifier, other, [WordPair(word: 'sea', translation: '')],
              (name: 'Again', url: 'https://www.example.org/tides?fbclid=1', fullText: '')),
          isTrue);
      final c = (await store.byId(other))!;
      expect(c.sources.length, 1);
      expect([c.sources.single.kind, c.sources.single.url, c.sources.single.fullText],
          [SourceKind.link, articleUrl, 'The text.']);
      expect([for (final w in c.words) if (w.word == 'moon' || w.word == 'sea') w.sourceId],
          [c.sources.single.id, c.sources.single.id]);
    });
  });
}
