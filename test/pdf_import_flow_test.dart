import 'dart:async';
import 'dart:io' show Directory, HttpOverrides;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/vocab_word.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_document_reader.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_text_rules.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/features/words/pdf_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/subtitle_import_flow.dart' show SubtitleFilmRow;
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

/// words-from-pdf T15: the From PDF flow — file checks, settings ↔ highlight
/// view, progress, results, Done (sad §6) — with a fake PDF, service and pick.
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
    calls.add({
      'text': text,
      'highlights': highlights,
      'rules': rules,
      'level': level,
      'maximum': maximum,
      'collectionWords': collectionWords,
    });
    pending = Completer();
    return pending!.future;
  }
}

class FakePhotos extends SourcePhotoStore {
  final kept = <SessionSource>[];
  final deleted = <SessionSource>[];

  @override
  Future<SessionSource?> keep(Uint8List bytes, {DateTime? takenAt}) async {
    final s = SessionSource()
      ..id = 'pic${kept.length}'
      ..fileName = 'pic${kept.length}.jpg';
    kept.add(s);
    return s;
  }

  @override
  Future<void> delete(SessionSource photo) async => deleted.add(photo);
}

/// A PDF of [pageCount] pages; page n reads "Page n text."; the body is a
/// row of buttons that highlight words.
class FakePdf implements PdfImportFile {
  FakePdf(this.pageCount, {this.blank = false});
  @override
  final int pageCount;
  final bool blank;
  bool disposed = false;

  /// Page 1's raw text instead of "Page 1 text." when set.
  String? page1;

  @override
  Future<String?> pageText(int page) async => blank ? '  \n ' : page == 1 && page1 != null ? page1 : 'Page $page text.';

  @override
  Future<Uint8List?> firstPageJpeg() async => Uint8List.fromList([1, 2, 3]);

  @override
  Widget pages(BuildContext context, PdfPageViewHooks hooks) => Column(children: [
        TextButton(
          onPressed: () => hooks.onHighlightsChanged(hooks.highlights.tap(1, 0, 7, 'osmosis', 'Osmosis is slow.')),
          child: const Text('add osmosis'),
        ),
        TextButton(
          onPressed: () => hooks.onHighlightsChanged(hooks.highlights.tap(60, 0, 9, 'reluctant', 'He was reluctant.')),
          child: const Text('add page 60'),
        ),
        TextButton(
          // A tap on the word at character 3 of page 1, as PdfPagesView does it.
          onPressed: () {
            final (s, e) = wordAt(page1!, 3)!;
            hooks.onHighlightsChanged(
                hooks.highlights.tapOnPage(1, s, e, page1!, ligatures: hooks.ligatures).highlights);
          },
          child: const Text('tap page 1'),
        ),
      ]);

  @override
  void dispose() => disposed = true;
}

PdfWordsResult answer(List<PdfPickedWord> words) => PdfWordsResult(
      words: words,
      model: 'claude-sonnet-5',
      aiDuration: const Duration(seconds: 3),
      inputTokens: 5000,
      outputTokens: 1000,
    );

const osmosis = PdfPickedWord(
    word: 'osmosis', translation: 'осмос', definition: 'Water moving.', context: 'Osmosis is slow.', highlight: true, inCollection: false);
const tide = PdfPickedWord(
    word: 'tide', translation: 'приплив', definition: 'Sea rising.', context: 'The tide came.', highlight: false, inCollection: false);

/// words-from-link L10: a PDF a link sent, already downloaded.
final linkBytes = Uint8List.fromList([37, 80, 68, 70, 45]);
const lectureUrl = 'https://example.com/slides/lecture.pdf';

XFile pdfFile({String name = 'Biology notes.pdf', int? length}) =>
    XFile.fromData(Uint8List.fromList([37, 80, 68, 70]), name: name, path: '/docs/$name', length: length);

void main() {
  late FakePdfWords service;
  late FakePhotos photos;
  late FakePdf pdf;
  late PdfOpenResult? failure;
  late int opened;
  late String collectionId;
  late List<({List<VocabWord> words, String name, String picture, SubtitleFilmRow row, String? fileUrl})> added;
  late List<({String id, List<VocabWord> words, String name, String picture, String? fileUrl})> addedLate;
  late PdfAdded addResult;
  late XFile? picked;
  late List<String> collection;
  late List<({Uint8List bytes, String name})> openedWith;

  Future<void> pumpHost(WidgetTester tester, {int pageCount = 3, bool fromLink = false}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({HighlightCoachSeenNotifier.prefsKey: HighlightCoachSeenNotifier.shows}); // no coach card
    service = FakePdfWords();
    photos = FakePhotos();
    pdf = FakePdf(pageCount);
    failure = null;
    opened = 0;
    collectionId = 'col-A';
    added = [];
    addedLate = [];
    addResult = PdfAdded.newPicture;
    picked = pdfFile();
    collection = ['Text', 'harbour'];
    openedWith = [];
    final container = ProviderContainer(overrides: [
      pdfWordsServiceProvider.overrideWithValue(service),
      sourcePhotoStoreProvider.overrideWithValue(photos),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              PdfAdded addWords(List<VocabWord> words, String name, String picture, SubtitleFilmRow row, String? fileUrl) {
                added.add((words: words, name: name, picture: picture, row: row, fileUrl: fileUrl));
                return addResult;
              }

              Future<PdfAdded> addWordsTo(
                  String id, List<VocabWord> words, String name, String picture, SubtitleFilmRow row, String? fileUrl) async {
                addedLate.add((id: id, words: words, name: name, picture: picture, fileUrl: fileUrl));
                return addResult;
              }

              Future<({PdfImportFile? file, PdfOpenResult? failure})> openPdf(Uint8List bytes, String name) async {
                opened++;
                openedWith.add((bytes: bytes, name: name));
                return failure == null ? (file: pdf, failure: null) : (file: null, failure: failure);
              }

              return TextButton(
                onPressed: () => fromLink
                    ? runPdfImportFromBytes(
                        context: context,
                        ref: ref,
                        bytes: linkBytes,
                        name: 'Lecture slides.pdf',
                        linkUrl: lectureUrl,
                        currentCollectionId: () => collectionId,
                        collectionWords: () => collection,
                        addWords: addWords,
                        addWordsTo: addWordsTo,
                        openPdf: openPdf,
                      )
                    : runPdfImport(
                        context: context,
                        ref: ref,
                        currentCollectionId: () => collectionId,
                        collectionWords: () => collection,
                        addWords: addWords,
                        addWordsTo: addWordsTo,
                        pickFile: () async => picked,
                        openPdf: openPdf,
                      ),
                child: const Text('import'),
              );
            },
          ),
        ),
      ),
    ));
  }

  Future<void> toHighlightView(WidgetTester tester) async {
    await tester.tap(find.text('import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  Future<void> getWords(WidgetTester tester) async {
    await tester.tap(find.text('Get words'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Nothing about the highlights is ever saved on the phone (owner, 2026-11-20, AC-18).
  Future<Iterable<String>> savedHighlightKeys() async =>
      (await SharedPreferences.getInstance()).getKeys().where((k) => k.startsWith('pdf_hl'));

  /// Closes the import from the highlight view: Back, then Close in the settings dialog.
  Future<void> closeImport(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  }

  group('AC-13: the file messages', () {
    testWidgets('over 50 MB: too large, the PDF is never opened; 50 MB exactly opens', (tester) async {
      await pumpHost(tester);
      picked = pdfFile(length: 50 * 1024 * 1024 + 1);
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(find.text(PdfImportMessages.tooLarge), findsOneWidget);
      expect(opened, 0);

      picked = pdfFile(length: 50 * 1024 * 1024);
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(find.text('Next'), findsOneWidget, reason: 'the settings dialog opens');
    });

    for (final c in [
      (const PdfDamaged(), PdfImportMessages.cannotOpen),
      (const PdfPasswordProtected(), PdfImportMessages.passwordProtected),
      (const PdfNoText(2), PdfImportMessages.noText),
    ]) {
      testWidgets('${c.$1.runtimeType}: "${c.$2}", no settings dialog', (tester) async {
        await pumpHost(tester);
        failure = c.$1;
        await tester.tap(find.text('import'));
        await tester.pumpAndSettle();
        expect(find.text(c.$2), findsOneWidget);
        expect(find.text('Next'), findsNothing);
        expect(added, isEmpty);
      });
    }

    testWidgets('no file chosen: nothing happens', (tester) async {
      await pumpHost(tester);
      picked = null;
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(opened, 0);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('no English text on the chosen pages: its message, nothing saved', (tester) async {
      await pumpHost(tester);
      await toHighlightView(tester);
      await tester.tap(find.text('add osmosis'));
      await tester.pump();
      await getWords(tester);
      service.pending!.completeError(PdfWordsException(PdfWordsError.noEnglish, 'test'));
      await tester.pumpAndSettle();
      expect(find.text(PdfImportMessages.noEnglish), findsOneWidget);
      expect(await savedHighlightKeys(), isEmpty);
    });
  });

  testWidgets('AC-06, AC-07: progress, results, Done adds the kept rows under one PDF source', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    expect(find.text('Picking words from the PDF…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    final call = service.calls.single;
    expect(call['text'], 'Page 1 text.\n\nPage 2 text.\n\nPage 3 text.');
    expect(call['highlights'], [(text: 'osmosis', sentence: 'Osmosis is slow.')]);
    expect(call['maximum'], 20);
    // review-3: only the collection words on the chosen pages or among the highlights.
    expect(call['collectionWords'], ['Text']);
    // review-1: the Worker accepts the level in lower case only.
    expect(call['level'], 'b2');

    service.pending!.complete(answer([osmosis, tide]));
    await tester.pumpAndSettle();
    expect(find.text('Picking words from the PDF…'), findsNothing);
    expect(find.text('Biology notes'), findsOneWidget, reason: 'the results dialog names the PDF');
    expect(find.textContaining('Sonnet 5 · '), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    final a = added.single;
    expect(a.name, 'Biology notes');
    expect(a.words.map((w) => w.word), ['osmosis', 'tide']);
    expect(a.picture, 'pic0.jpg');
    expect(photos.kept, hasLength(1));
    expect(photos.deleted, isEmpty);
    final row = a.row(WordPair(word: 'tide', translation: 'приплив'));
    expect(row.origin.typeOfSource, SourceType.pdf);
    expect(row.origin.movieName, 'Biology notes');
    expect(row.context, 'The tide came.');
    expect(row.contextKind, ContextKind.source);
    expect(await savedHighlightKeys(), isEmpty, reason: 'nothing saved on the phone (AC-18)');
    expect(pdf.disposed, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('pdf_maximum'), 20, reason: 'Get words records the prefs');
  });

  testWidgets('review-3, AC-21: Done skips a kept word the whole collection already holds', (tester) async {
    await pumpHost(tester);
    collection = ['Text', ' TIDE '];
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    expect(service.calls.single['collectionWords'], ['Text'], reason: '"tide" is not on the chosen pages');
    service.pending!.complete(answer([osmosis, tide]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.words.map((w) => w.word), ['osmosis']);
  });

  testWidgets('review-4, AC-13: chosen pages without characters: no English text, nothing sent', (tester) async {
    await pumpHost(tester);
    pdf = FakePdf(3, blank: true);
    await toHighlightView(tester);
    expect(find.text(PdfImportMessages.noEnglish), findsOneWidget);
    await tester.tap(find.text('Get words'));
    await tester.pump();
    expect(service.calls, isEmpty);
  });

  testWidgets('AC-07: an existing PDF source is reused, so the new picture is dropped', (tester) async {
    await pumpHost(tester);
    addResult = PdfAdded.oldPicture;
    await toHighlightView(tester);
    await getWords(tester);
    service.pending!.complete(answer([tide]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added, hasLength(1));
    expect(photos.deleted.map((p) => p.fileName), ['pic0.jpg']);
  });

  testWidgets('AC-20: another collection is current at Done: the words go to the start one', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await getWords(tester);
    service.pending!.complete(answer([tide]));
    await tester.pumpAndSettle();
    collectionId = 'col-B';
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added, isEmpty);
    expect(addedLate.single.id, 'col-A');
    expect(addedLate.single.name, 'Biology notes');
    expect(addedLate.single.fileUrl, 'file:///docs/Biology%20notes.pdf',
        reason: 'a late Done keeps the link too (owner, 2026-11-20, AC-27)');
  });

  testWidgets('AC-27: Done hands over a link to the picked file, never a copy', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await getWords(tester);
    service.pending!.complete(answer([tide]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.fileUrl, 'file:///docs/Biology%20notes.pdf');
  });

  test('AC-27: pdfFileUrl is a file:// link to the absolute path; none without a path', () {
    expect(pdfFileUrl('/var/mobile/tmp/Biology notes.pdf'), 'file:///var/mobile/tmp/Biology%20notes.pdf');
    expect(Uri.parse(pdfFileUrl('/a/b c.pdf')!).toFilePath(), '/a/b c.pdf');
    expect(pdfFileUrl(''), isNull);
  });

  testWidgets('a private-use ligature (U+E007 "ff") is read as its letters (owner, 2026-11-20)', (tester) async {
    await pumpHost(tester);
    pdf.page1 = 'We di\uE007er. Hands o\uE007 the di\uE007erent cake.';
    await toHighlightView(tester);
    await tester.tap(find.text('tap page 1'));
    await tester.pump();
    await getWords(tester);
    final call = service.calls.single;
    expect(call['highlights'], [(text: 'differ', sentence: 'We differ.')]);
    expect(call['text'] as String, startsWith('We differ. Hands off the different cake.'));
    service.pending!.complete(answer([]));
    await tester.pumpAndSettle();
  });

  testWidgets('AC-12b: a highlight outside the chosen pages is sent with its sentence', (tester) async {
    await pumpHost(tester, pageCount: 80);
    await toHighlightView(tester);
    await tester.tap(find.text('add page 60'));
    await tester.pump();
    await getWords(tester);
    final call = service.calls.single;
    expect(call['highlights'], [(text: 'reluctant', sentence: 'He was reluctant.')]);
    final text = call['text'] as String;
    expect(text, contains('Page 50 text.'));
    expect(text, isNot(contains('Page 51 text.')));
  });

  testWidgets('AC-17: the service fails: message, nothing added, nothing saved', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    service.pending!.completeError(PdfWordsException(PdfWordsError.notPicked, 'timeout'));
    await tester.pumpAndSettle();
    expect(find.text(PdfImportMessages.notPicked), findsOneWidget);
    expect(find.text('Picking words from the PDF…'), findsNothing);
    expect(added, isEmpty);
    expect(photos.kept, isEmpty);
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-16: too many imports has its own message', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await getWords(tester);
    service.pending!.completeError(PdfWordsException(PdfWordsError.tooManyImports, '429'));
    await tester.pumpAndSettle();
    expect(find.text(PdfImportMessages.tooManyImports), findsOneWidget);
  });

  for (final c in [
    (PdfWordsError.tooLong, PdfImportMessages.tooLong),
    (PdfWordsError.timedOut, PdfImportMessages.timedOut),
    (PdfWordsError.tooMuchText, PdfImportMessages.tooMuchText),
    (PdfWordsError.noConnection, PdfImportMessages.noConnection),
  ]) {
    testWidgets('AC-17: ${c.$1.name} has its own message, nothing added', (tester) async {
      await pumpHost(tester);
      await toHighlightView(tester);
      await getWords(tester);
      service.pending!.completeError(PdfWordsException(c.$1, 'test'));
      await tester.pumpAndSettle();
      expect(find.text(c.$2), findsOneWidget);
      expect(find.text(PdfImportMessages.notPicked), findsNothing);
      expect(added, isEmpty);
    });
  }

  testWidgets('AC-18, AC-24: Back keeps the highlights within the import; closing it forgets them', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    expect(await savedHighlightKeys(), isEmpty, reason: 'nothing is saved on the phone');

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget, reason: 'Back is the settings dialog');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('1 highlighted · up to 20 words'), findsOneWidget, reason: 'kept within the import');
    await closeImport(tester);
    expect(find.text('Next'), findsNothing);
    expect(pdf.disposed, isTrue);

    pdf = FakePdf(3);
    await toHighlightView(tester);
    expect(find.text('0 highlighted · up to 20 words'), findsOneWidget, reason: 'the same file starts empty');
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-18: after a failed import the same file starts with no highlights', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    service.pending!.completeError(PdfWordsException(PdfWordsError.notPicked, 'test'));
    await tester.pumpAndSettle();

    pdf = FakePdf(3);
    service.pending = null;
    await toHighlightView(tester);
    expect(find.text('0 highlighted · up to 20 words'), findsOneWidget);
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-19: closing the results dialog adds nothing', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    service.pending!.complete(answer([osmosis, tide]));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pumpAndSettle();
    expect(added, isEmpty);
    expect(photos.kept, isEmpty);
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-19: Done with every word removed adds nothing', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    service.pending!.complete(answer([tide]));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added, isEmpty);
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-24: Cancel in the progress dialog: a late reply is ignored', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await tester.tap(find.text('add osmosis'));
    await tester.pump();
    await getWords(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Picking words from the PDF…'), findsNothing);
    service.pending!.complete(answer([osmosis, tide]));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing, reason: 'no results dialog after cancel');
    expect(added, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(await savedHighlightKeys(), isEmpty);
  });

  testWidgets('AC-24: the back gesture in the progress dialog cancels too', (tester) async {
    await pumpHost(tester);
    await toHighlightView(tester);
    await getWords(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Picking words from the PDF…'), findsNothing);
    service.pending!.complete(answer([tide]));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
    expect(added, isEmpty);
  });

  test('review-3: pdfCollectionWordsToSend keeps the words on the pages or highlighted, at most 500', () {
    final highlights = PdfHighlights.empty.tap(60, 0, 9, 'Reluctant', 'He was reluctant.');
    expect(
      pdfCollectionWordsToSend(
        [' Tide ', 'moon', 'reluctant', 'came in', 'come in', 'ship', ''],
        highlights: highlights,
        text: 'The TIDE came\nin slowly; ships left.',
      ),
      ['Tide', 'reluctant', 'came in'],
    );
    final many = [for (var i = 0; i < 600; i++) 'w$i'];
    expect(pdfCollectionWordsToSend(many, highlights: PdfHighlights.empty, text: many.join(' ')), hasLength(500));
  });

  test('pdfNameOf drops the .pdf ending', () {
    expect(pdfNameOf('Biology notes.pdf'), 'Biology notes');
    expect(pdfNameOf('Notes.PDF'), 'Notes');
    expect(pdfNameOf('plain'), 'plain');
  });

  group('words-from-link L10 (AC-02, AC-03, AC-14): the import from downloaded bytes', () {
    testWidgets('opens the settings dialog with the link PDF\'s name and pages, nothing picked', (tester) async {
      await pumpHost(tester, pageCount: 4, fromLink: true);
      picked = null;
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      expect(openedWith.single.bytes, linkBytes);
      expect(openedWith.single.name, 'Lecture slides.pdf');
      expect(find.text('Words from PDF'), findsOneWidget);
      expect(find.textContaining('Lecture slides'), findsWidgets);
      expect(find.textContaining('1–4'), findsWidgets, reason: 'its four pages');
      expect(find.text('Next'), findsOneWidget);
    });

    for (final c in [
      (const PdfDamaged(), PdfImportMessages.cannotOpen),
      (const PdfPasswordProtected(), PdfImportMessages.passwordProtected),
      (const PdfNoText(2), PdfImportMessages.noText),
    ]) {
      testWidgets('the same open checks: ${c.$1.runtimeType} says "${c.$2}"', (tester) async {
        await pumpHost(tester, fromLink: true);
        failure = c.$1;
        await tester.tap(find.text('import'));
        await tester.pumpAndSettle();
        expect(find.text(c.$2), findsOneWidget);
        expect(find.text('Next'), findsNothing);
      });
    }

    testWidgets('Done hands over the https link, never a file link', (tester) async {
      await pumpHost(tester, fromLink: true);
      await toHighlightView(tester);
      await getWords(tester);
      service.pending!.complete(answer([tide]));
      await tester.pumpAndSettle();
      expect(find.text('Lecture slides'), findsOneWidget, reason: 'the results dialog names the PDF');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(added.single.name, 'Lecture slides');
      expect(added.single.fileUrl, lectureUrl);
      expect(added.single.row(WordPair(word: 'tide', translation: '')).origin.typeOfSource, SourceType.pdf);
      expect(pdf.disposed, isTrue);
    });

    testWidgets('a late Done hands the link to addWordsTo', (tester) async {
      await pumpHost(tester, fromLink: true);
      await toHighlightView(tester);
      await getWords(tester);
      service.pending!.complete(answer([tide]));
      await tester.pumpAndSettle();
      collectionId = 'col-B';
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(addedLate.single.id, 'col-A');
      expect(addedLate.single.fileUrl, lectureUrl);
    });
  });

  group('words-from-link L10 (AC-14, ADR-0006): where a PDF import\'s Done puts its words', () {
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
      dir = Directory.systemTemp.createTempSync('pdf_import_link_test');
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

    test('a link PDF becomes a pdf source with the https url', () {
      expect(hasPdfImportSource(sources(), 'Lecture slides', lectureUrl), isFalse);
      final id = putPdfImportSource(notifier, 'Lecture slides', 'p.jpg', lectureUrl);
      final s = sources().single;
      expect([s.id, s.kind, s.name, s.fileName, s.url], [id, SourceKind.pdf, 'Lecture slides', 'p.jpg', lectureUrl]);
    });

    test('a second import of the same link joins it, by address not by name', () {
      final a = putPdfImportSource(notifier, 'Lecture slides', 'p.jpg', lectureUrl);
      const again = 'https://www.example.com/slides/lecture.pdf?utm_source=mail';
      expect(hasPdfImportSource(sources(), 'Renamed', again), isTrue);
      expect(putPdfImportSource(notifier, 'Renamed', 'q.jpg', again), a);
      expect(sources().length, 1);
      expect(sources().single.fileName, 'p.jpg', reason: 'it keeps its own picture');
      expect(sources().single.url, lectureUrl, reason: 'and its openable url');
    });

    test('a picked file of the same name neither joins nor counts as the link source', () {
      putPdfImportSource(notifier, 'Lecture slides', 'p.jpg', lectureUrl);
      const file = 'file:///docs/Lecture%20slides.pdf';
      expect(hasPdfImportSource(sources(), 'Lecture slides', file), isFalse);
      putPdfImportSource(notifier, 'Lecture slides', 'q.jpg', file);
      expect(sources().length, 2);
      expect(hasPdfImportSource(sources(), 'Lecture slides', file), isTrue);
      expect(sources().first.url, lectureUrl);
    });

    test('a late Done of a link PDF joins the start collection\'s link source', () async {
      final other = container.read(wordsProvider).value!.collectionId;
      notifier.setPairs([WordPair(word: 'harbour', rowId: 'row-1'), WordPair()]);
      await notifier.flush();
      expect(await notifier.switchTo((await store.create(keep: true)).collectionId), isTrue);
      expect(await addPdfImportWordsTo(notifier, other, [WordPair(word: 'tide', translation: '')], 'Lecture slides', 'p.jpg', lectureUrl), isTrue);
      expect(await addPdfImportWordsTo(notifier, other, [WordPair(word: 'osmosis', translation: '')], 'Again', 'q.jpg', lectureUrl), isTrue);
      final c = (await store.byId(other))!;
      expect(c.sources.length, 1);
      expect([c.sources.single.kind, c.sources.single.url], [SourceKind.pdf, lectureUrl]);
      expect([for (final w in c.words) if (w.word == 'tide' || w.word == 'osmosis') w.sourceId], [c.sources.single.id, c.sources.single.id]);
    });
  });

  testWidgets('owner, 2026-11-23: the coach card on the first view of an import, counted once', (tester) async {
    await pumpHost(tester);
    SharedPreferences.setMockInitialValues({}); // a first import
    await tester.tap(find.text('import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mark the words you must learn'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    // Back to the settings and Next again: no card on the same import.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Mark the words you must learn'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(HighlightCoachSeenNotifier.prefsKey), 1);
  });
}
