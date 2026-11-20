import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/vocab_word.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_document_reader.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_text_rules.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/features/words/pdf_import_flow.dart';
import 'package:flutter_vocabulary_app/features/words/subtitle_import_flow.dart' show SubtitleFilmRow;
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';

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

  Future<void> pumpHost(WidgetTester tester, {int pageCount = 3}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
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
            builder: (context, ref, _) => TextButton(
              onPressed: () => runPdfImport(
                context: context,
                ref: ref,
                currentCollectionId: () => collectionId,
                collectionWords: () => collection,
                addWords: (words, name, picture, row, fileUrl) {
                  added.add((words: words, name: name, picture: picture, row: row, fileUrl: fileUrl));
                  return addResult;
                },
                addWordsTo: (id, words, name, picture, row, fileUrl) async {
                  addedLate.add((id: id, words: words, name: name, picture: picture, fileUrl: fileUrl));
                  return addResult;
                },
                pickFile: () async => picked,
                openPdf: (bytes, name) async {
                  opened++;
                  return failure == null ? (file: pdf, failure: null) : (file: null, failure: failure);
                },
              ),
              child: const Text('import'),
            ),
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
}
