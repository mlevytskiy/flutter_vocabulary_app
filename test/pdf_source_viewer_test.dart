// words-from-pdf AC-27 (owner, 2026-11-20): a PDF source keeps a link to the
// picked file; tapping its picture on the Notes page opens the PDF in a plain
// full-screen viewer, or says the file is no longer on the phone.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/notes/notes_screen.dart';
import 'package:flutter_vocabulary_app/features/notes/pdf_source_viewer.dart';
import 'package:flutter_vocabulary_app/features/notes/photo_viewer_screen.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

import 'photo_preview_test.dart' show MapSourcePhotoStore, kPng;

class _FakeWords extends WordsNotifier {
  _FakeWords(this.collection);
  final WordCollection collection;

  @override
  Future<WordCollection> build() async => collection;
}

WordCollection _collection({String? pdfUrl}) => WordCollection.create()
  ..sources = [
    SessionSource()
      ..id = 'p1'
      ..fileName = 'p1.jpg'
      ..takenAt = DateTime(2026, 11, 20, 9),
    SessionSource()
      ..id = 'pdf1'
      ..kind = SourceKind.pdf
      ..name = 'Biology notes'
      ..fileName = 'pdf1.jpg'
      ..url = pdfUrl
      ..takenAt = DateTime(2026, 11, 20, 10),
  ]
  ..words = [
    WordPair(word: 'cup', translation: 'чашка', sourceId: 'p1', rowId: 'r1'),
    WordPair(word: 'osmosis', translation: 'осмос', sourceId: 'pdf1', rowId: 'r2'),
  ];

Future<File> _writePdf(Directory dir) async {
  final doc = pw.Document()
    ..addPage(pw.Page(
      pageFormat: const PdfPageFormat(400, 200),
      build: (_) => pw.Text('Osmosis is slow.'),
    ));
  final file = File('${dir.path}/Biology notes.pdf');
  await file.writeAsBytes(await doc.save());
  return file;
}

void main() {
  setUpAll(() => pdfrxInitialize());

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pdf_source_viewer'));
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group('showPdfSourceViewer', () {
    Future<void> pumpHost(WidgetTester tester, String? fileUrl) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPdfSourceViewer(context,
                  name: 'Biology notes',
                  fileUrl: fileUrl,
                  // pdfrxInitialize() above stands in for the Flutter one.
                  open: openPdfSourceFile),
              child: const Text('open'),
            ),
          ),
        ),
      ));
    }

    Future<void> tapOpen(WidgetTester tester) async {
      await tester.tap(find.text('open'));
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    testWidgets('AC-27: an existing file opens full screen with its name and a close button', (tester) async {
      final file = await tester.runAsync(() => _writePdf(dir));
      await pumpHost(tester, Uri.file(file!.path).toString());
      await tapOpen(tester);
      expect(find.byKey(PdfSourceViewer.viewerKey), findsOneWidget);
      expect(find.byType(PdfViewer), findsOneWidget);
      expect(find.text('Biology notes'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
    });

    testWidgets('AC-27: a file no longer there says so', (tester) async {
      await pumpHost(tester, Uri.file('${dir.path}/gone.pdf').toString());
      await tapOpen(tester);
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
      expect(find.text(PdfSourceViewer.goneMessage), findsOneWidget);
    });

    testWidgets('AC-27: a source with no link (imported before) says the same', (tester) async {
      await pumpHost(tester, null);
      await tapOpen(tester);
      expect(find.text(PdfSourceViewer.goneMessage), findsOneWidget);
    });

    testWidgets('AC-27: a damaged file cannot be opened', (tester) async {
      final file = File('${dir.path}/bad.pdf')..writeAsStringSync('not a pdf');
      await pumpHost(tester, Uri.file(file.path).toString());
      await tapOpen(tester);
      expect(find.byKey(PdfSourceViewer.viewerKey), findsNothing);
      expect(find.text(PdfSourceViewer.cannotOpenMessage), findsOneWidget);
    });
  });

  group('the Notes page', () {
    late List<({String name, String? fileUrl})> opened;

    Future<void> pumpNotes(WidgetTester tester, {String? selectedId, String? pdfUrl}) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.7;
      addTearDown(tester.view.reset);
      opened = [];
      final container = ProviderContainer(overrides: [
        wordsProvider.overrideWith(() => _FakeWords(_collection(pdfUrl: pdfUrl))),
        collectionStoreProvider.overrideWith((ref) => Completer<CollectionStore>().future),
        sourcePhotoStoreProvider.overrideWithValue(MapSourcePhotoStore({'p1': kPng, 'pdf1': kPng})),
      ]);
      addTearDown(container.dispose);
      await tester.runAsync(() => container.read(wordsProvider.future));
      final router = GoRouter(initialLocation: '/words', routes: [
        GoRoute(
          path: '/words',
          builder: (_, __) => NotesScreen(
            selectedId: selectedId,
            openPdf: (context, {required name, fileUrl}) async => opened.add((name: name, fileUrl: fileUrl)),
          ),
          routes: [
            GoRoute(
              path: 'photo/:sourceId',
              builder: (_, state) => PhotoViewerScreen(sourceId: state.pathParameters['sourceId']!),
            ),
          ],
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('AC-27: tapping a PDF source\'s picture opens the PDF from its link', (tester) async {
      await pumpNotes(tester, selectedId: 'pdf1', pdfUrl: 'file:///docs/Biology%20notes.pdf');
      await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
      await tester.pumpAndSettle();
      expect(opened, [(name: 'Biology notes', fileUrl: 'file:///docs/Biology%20notes.pdf')]);
      expect(find.byKey(PhotoViewerScreen.viewerKey), findsNothing);
    });

    testWidgets('AC-27: a PDF source with no link still asks the viewer, which says it is gone', (tester) async {
      await pumpNotes(tester, selectedId: 'pdf1');
      await tester.tap(find.byKey(NotesScreen.pictureKey('pdf1')));
      await tester.pumpAndSettle();
      expect(opened, [(name: 'Biology notes', fileUrl: null)]);
    });

    testWidgets('a photo\'s picture still opens the photo view', (tester) async {
      await pumpNotes(tester, selectedId: 'p1');
      await tester.tap(find.byKey(NotesScreen.pictureKey('p1')));
      await tester.pumpAndSettle();
      expect(find.byKey(PhotoViewerScreen.viewerKey), findsOneWidget);
      expect(opened, isEmpty);
    });
  });
}
