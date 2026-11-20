// words-from-pdf T13 (AC-03, AC-04, ADR-0003): the pdfrx viewer runs under
// the app's MaterialApp; a tap on a word highlights it, a second tap removes
// it; a long press and a drag highlight up to 6 words on one page.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_page_view.dart';

const _sentence = 'Please take into account the cost of osmosis.';

Future<Uint8List> _pdf() async {
  final doc = pw.Document();
  for (var i = 0; i < 2; i++) {
    doc.addPage(pw.Page(
      pageFormat: const PdfPageFormat(400, 200),
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(left: 20, top: 30),
        child: pw.Text(_sentence, style: const pw.TextStyle(fontSize: 14)),
      ),
    ));
  }
  return doc.save();
}

void main() {
  setUpAll(() => pdfrxInitialize());

  late PdfDocument document;
  late PdfPageText page1;
  setUpAll(() async {
    document = await PdfDocument.openData(await _pdf(), sourceName: 'view-test.pdf');
    page1 = await document.pages.first.loadStructuredText(ensureLoaded: true);
  });
  tearDownAll(() => document.dispose());

  Future<_Harness> pumpView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = _Harness(PdfViewerController());
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => PdfPagesView(
            document: document,
            controller: h.controller,
            hooks: PdfPageViewHooks(
              highlights: h.highlights,
              onHighlightsChanged: (x) => setState(() => h.highlights = x),
              onTooManyWords: () => h.notes++,
              onPageChanged: (_) {},
            ),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 50 && !(h.controller.isReady && find.byType(CircularProgressIndicator).evaluate().isEmpty); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(h.controller.isReady, isTrue, reason: 'the viewer opened the document');
    expect(find.byType(CircularProgressIndicator), findsNothing);
    return h;
  }

  /// The screen position of the middle of character [index] on page 1.
  Offset at(_Harness h, int index) {
    final page = document.pages.first;
    final rect = page1.charRects[index].toRectInDocument(page: page, pageRect: h.controller.layout.pageLayouts[0]);
    return h.controller.documentToGlobal(rect.center)!;
  }

  int indexOf(String word) => page1.fullText.indexOf(word);

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400)); // past the double-tap wait
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  testWidgets('a tap highlights the word, a second tap removes it (AC-03)', (tester) async {
    final h = await pumpView(tester);
    expect(tester.takeException(), isNull, reason: 'pdfrx renders under the app MaterialApp');
    await tester.tapAt(at(h, indexOf('account') + 2));
    await settle(tester);
    expect(h.highlights.entries.map((e) => e.text), ['account']);
    expect(h.highlights.entries.single.sentence, _sentence);
    expect(h.highlights.entries.single.first.page, 1);

    await tester.tapAt(at(h, indexOf('account') + 5));
    await settle(tester);
    expect(h.highlights.isEmpty, isTrue);
  });

  testWidgets('adjacent taps join into one phrase (owner, 2026-11-20, AC-25)', (tester) async {
    final h = await pumpView(tester);
    for (final w in ['take', 'into', 'account']) {
      await tester.tapAt(at(h, indexOf(w) + 1));
      await settle(tester);
    }
    expect(h.highlights.entries.map((e) => e.text), ['take into account']);
    expect(h.highlights.entries.single.sentence, _sentence);
  });

  testWidgets('a long press and a drag highlight the phrase (AC-04)', (tester) async {
    final h = await pumpView(tester);
    final g = await tester.startGesture(at(h, indexOf('take') + 1));
    await tester.pump(const Duration(milliseconds: 700)); // the long press
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await g.moveTo(at(h, indexOf('account') + 3));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(h.highlights.entries.map((e) => e.text), ['take into account']);
    expect(h.notes, 0);
  });

  testWidgets('a drag over more than 6 words keeps the first 6 and says so (AC-04)', (tester) async {
    final h = await pumpView(tester);
    final g = await tester.startGesture(at(h, 1));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await g.moveTo(at(h, indexOf('osmosis') + 2));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(h.highlights.entries.map((e) => e.text), ['Please take into account the cost']);
    expect(h.notes, 1);
  });

  testWidgets('the highlight view shows the document in the viewer', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPdfHighlightView(context,
              fileName: 'view-test',
              pageCount: 2,
              maximum: 20,
              initial: PdfHighlights.empty,
              collectionWords: const [],
              chosenTextLength: 100,
              document: document),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(find.byType(PdfPagesView), findsOneWidget);
    expect(find.byType(PdfViewer), findsOneWidget);
    expect(find.text('2 pages · page 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

class _Harness {
  _Harness(this.controller);
  final PdfViewerController controller;
  PdfHighlights highlights = PdfHighlights.empty;
  int notes = 0;
}
