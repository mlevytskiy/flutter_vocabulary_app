// words-from-link L11 (AC-14): a PDF source from a link keeps its web link;
// a tap on its picture downloads it again with LinkFetcher (50 MB, 60 s, kept
// only in memory) and opens it in the plain viewer, or says the link can't
// be opened any more. file:// sources behave as before.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/link/link_fetcher.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/notes/notes_screen.dart';
import 'package:flutter_vocabulary_app/features/notes/pdf_source_viewer.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

import 'photo_preview_test.dart' show MapSourcePhotoStore, kPng;

/// Answers every probe with [answer] and records the links asked for.
class _FakeFetcher extends LinkFetcher {
  _FakeFetcher(this.answer);
  final LinkProbe answer;
  final asked = <Uri>[];
  CancelToken? token;
  Completer<LinkProbe>? pending;

  @override
  Future<LinkProbe> probe(Uri link, {CancelToken? cancel}) async {
    asked.add(link);
    token = cancel;
    if (pending != null) return pending!.future;
    return answer;
  }
}

class _FakeWords extends WordsNotifier {
  _FakeWords(this.collection);
  final WordCollection collection;

  @override
  Future<WordCollection> build() async => collection;
}

const _link = 'https://example.com/slides/lecture.pdf';

Future<Uint8List> _pdfBytes() async {
  final doc = pw.Document()
    ..addPage(pw.Page(
      pageFormat: const PdfPageFormat(400, 200),
      build: (_) => pw.Text('Osmosis is slow.'),
    ));
  return doc.save();
}

void main() {
  setUpAll(() => pdfrxInitialize());

  group('showPdfSourceViewer with a web link', () {
    late List<String> openedFiles;

    Future<void> pumpHost(WidgetTester tester, String? url, LinkFetcher fetcher) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      openedFiles = [];
      await tester.pumpWidget(ProviderScope(
        overrides: [linkFetcherProvider.overrideWithValue(fetcher)],
        child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPdfSourceViewer(context,
                  name: 'Lecture slides',
                  fileUrl: url,
                  open: (path) {
                    openedFiles.add(path);
                    return openPdfSourceFile(path);
                  },
                  // pdfrxInitialize() above stands in for the Flutter one.
                  openData: openPdfSourceData),
              child: const Text('open'),
            ),
          ),
        ),
      )));
    }

    Future<void> tapOpen(WidgetTester tester) async {
      await tester.tap(find.text('open'));
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    testWidgets('downloads the PDF again and opens it in the plain viewer', (tester) async {
      final bytes = await tester.runAsync(_pdfBytes);
      final fetcher = _FakeFetcher(LinkPdf(bytes!, 'lecture.pdf', _link));
      await pumpHost(tester, _link, fetcher);
      await tapOpen(tester);
      expect(fetcher.asked, [Uri.parse(_link)]);
      expect(openedFiles, isEmpty, reason: 'nothing is written to or read from a file');
      expect(find.byKey(PdfSourceViewer.viewerKey), findsOneWidget);
      expect(find.byType(PdfViewer), findsOneWidget);
      expect(find.text('Lecture slides'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
    });

    for (final answer in [
      const LinkFailure(LinkFailureKind.notShared),
      const LinkFailure(LinkFailureKind.tooLarge),
      const LinkFailure(LinkFailureKind.timedOut),
      const LinkFailure(LinkFailureKind.cannotOpen),
      LinkPage(Uri.parse('https://example.com/login'), const Duration(seconds: 30)),
    ]) {
      testWidgets('${answer is LinkFailure ? answer.kind.name : 'a page instead of a PDF'}: '
          '"This link can\'t be opened any more."', (tester) async {
        await pumpHost(tester, _link, _FakeFetcher(answer));
        await tapOpen(tester);
        expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
        expect(find.text(PdfSourceViewer.linkGoneMessage), findsOneWidget);
        expect(PdfSourceViewer.linkGoneMessage, "This link can't be opened any more.");
      });
    }

    testWidgets('bytes that are not a readable PDF: the same message', (tester) async {
      await pumpHost(tester, _link, _FakeFetcher(LinkPdf(Uint8List.fromList([1, 2, 3]), 'x.pdf', _link)));
      await tapOpen(tester);
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
      expect(find.text(PdfSourceViewer.linkGoneMessage), findsOneWidget);
    });

    testWidgets('"Opening link…" with Cancel shows during the download; Cancel stops it silently', (tester) async {
      final fetcher = _FakeFetcher(const LinkFailure(LinkFailureKind.cannotOpen))..pending = Completer();
      await pumpHost(tester, _link, fetcher);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Opening link…'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Opening link…'), findsNothing);
      expect(fetcher.token?.isCancelled, isTrue);
      fetcher.pending!.complete(const LinkFailure(LinkFailureKind.cancelled));
      await tester.pumpAndSettle();
      expect(find.text(PdfSourceViewer.linkGoneMessage), findsNothing);
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
    });

    testWidgets('a file:// source never asks the fetcher and behaves as before', (tester) async {
      final fetcher = _FakeFetcher(const LinkFailure(LinkFailureKind.cannotOpen));
      final dir = Directory.systemTemp.createTempSync('link_pdf_viewer');
      addTearDown(() => dir.deleteSync(recursive: true));
      final gone = '${dir.path}/gone.pdf';
      await pumpHost(tester, Uri.file(gone).toString(), fetcher);
      await tapOpen(tester);
      expect(fetcher.asked, isEmpty);
      expect(openedFiles, [gone]);
      expect(find.text(PdfSourceViewer.goneMessage), findsOneWidget);
    });

    test('the download comes from linkFetcherProvider: LinkFetcher\'s 50 MB / 60 s', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final f = container.read(linkFetcherProvider);
      expect([f.maxBytes, f.downloadLimit], [50 * 1024 * 1024, const Duration(seconds: 60)]);
    });
  });

  testWidgets('the Notes page hands a link PDF\'s web link to the viewer', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.7;
    addTearDown(tester.view.reset);
    final opened = <({String name, String? fileUrl})>[];
    Completer<void>? busy;
    final collection = WordCollection.create()
      ..sources = [
        SessionSource()
          ..id = 'pdf1'
          ..kind = SourceKind.pdf
          ..name = 'Lecture slides'
          ..fileName = 'pdf1.jpg'
          ..url = _link
          ..takenAt = DateTime(2026, 11, 20, 10),
      ]
      ..words = [WordPair(word: 'osmosis', translation: 'осмос', sourceId: 'pdf1', rowId: 'r1')];
    final container = ProviderContainer(overrides: [
      wordsProvider.overrideWith(() => _FakeWords(collection)),
      collectionStoreProvider.overrideWith((ref) => Completer<CollectionStore>().future),
      sourcePhotoStoreProvider.overrideWithValue(MapSourcePhotoStore({'pdf1': kPng})),
    ]);
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(wordsProvider.future));
    final router = GoRouter(initialLocation: '/words', routes: [
      GoRoute(
        path: '/words',
        builder: (_, __) => NotesScreen(
          selectedId: 'pdf1',
          openPdf: (context, {required name, fileUrl}) async {
            opened.add((name: name, fileUrl: fileUrl));
            await busy?.future;
          },
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
    await tester.pumpAndSettle();
    expect(opened, [(name: 'Lecture slides', fileUrl: _link)]);
    // Busy: a second tap while the first is still opening is ignored.
    busy = Completer();
    await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
    await tester.pump();
    await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
    await tester.pump();
    expect(opened, hasLength(2));
    busy!.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
    await tester.pumpAndSettle();
    expect(opened, hasLength(3));
  });
}
