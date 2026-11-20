import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_text_rules.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';

/// words-from-pdf T12: the highlight view (SCR-07) with a fake page view —
/// AC-02, AC-03, AC-09, AC-12.
void main() {
  late PdfHighlightViewResult? result;
  late bool closed;

  /// A page view with buttons: each adds a word, the six-word note, page 3.
  Widget fakePages(BuildContext context, PdfPageViewHooks hooks) {
    var n = 0;
    return Column(children: [
      TextButton(
        onPressed: () {
          n = hooks.highlights.entries.length;
          hooks.onHighlightsChanged(hooks.highlights.tap(1, n * 10, n * 10 + 4, 'word$n', 'Sentence $n.'));
        },
        child: const Text('add word'),
      ),
      TextButton(
        onPressed: () => hooks.onHighlightsChanged(hooks.highlights.tap(1, 0, 4, 'word0', 'Sentence 0.')),
        child: const Text('tap first'),
      ),
      TextButton(onPressed: hooks.onTooManyWords, child: const Text('long drag')),
      TextButton(onPressed: () => hooks.onPageChanged(3), child: const Text('to page 3')),
    ]);
  }

  Future<void> openView(
    WidgetTester tester, {
    int maximum = 25,
    PdfHighlights initial = PdfHighlights.empty,
    List<String> collectionWords = const [],
    int textLength = 1000,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    closed = false;
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showPdfHighlightView(
              context,
              fileName: 'Biology notes',
              pageCount: 12,
              maximum: maximum,
              initial: initial,
              collectionWords: collectionWords,
              chosenTextLength: textLength,
              pageView: fakePages,
            );
            closed = true;
          },
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton getWords(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Get words'));
  Color errorColour(WidgetTester tester) => Theme.of(tester.element(find.text('Get words'))).colorScheme.error;

  Future<void> add(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text('add word'));
      await tester.pump();
    }
  }

  testWidgets('opens with the top bar, the counter and Get words on (AC-02)', (tester) async {
    await openView(tester);
    expect(find.text('Biology notes'), findsOneWidget);
    expect(find.text('12 pages · page 1'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.text('0 highlighted · up to 25 words'), findsOneWidget);
    expect(getWords(tester).onPressed, isNotNull);
    await tester.tap(find.text('to page 3'));
    await tester.pump();
    expect(find.text('12 pages · page 3'), findsOneWidget);
  });

  testWidgets('a tap adds and a second tap removes (AC-03); Get words hands back the highlights', (tester) async {
    await openView(tester);
    await add(tester, 1);
    expect(find.text('1 highlighted · up to 25 words'), findsOneWidget);
    await tester.tap(find.text('tap first'));
    await tester.pump();
    expect(find.text('0 highlighted · up to 25 words'), findsOneWidget);
    await add(tester, 2);
    await tester.tap(find.text('Get words'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isA<PdfGetWords>());
    expect((result! as PdfGetWords).highlights.entries.map((e) => e.text), ['word0', 'word1']);
  });

  testWidgets('more highlights than the maximum turn Get words off (AC-09)', (tester) async {
    await openView(tester, maximum: 2);
    await add(tester, 3);
    expect(find.text('3 highlighted · up to 2 words'), findsOneWidget);
    final msg = tester.widget<Text>(find.text('Raise the maximum or remove highlights'));
    expect(msg.style?.color, errorColour(tester));
    expect(getWords(tester).onPressed, isNull);
    await tester.tap(find.text('tap first'));
    await tester.pump();
    expect(find.text('Raise the maximum or remove highlights'), findsNothing);
    expect(getWords(tester).onPressed, isNotNull);
  });

  testWidgets('highlights already in the collection do not count (AC-09)', (tester) async {
    await openView(tester, maximum: 1, collectionWords: const ['Word0 ']);
    await add(tester, 2);
    expect(find.text('1 highlighted · up to 1 words'), findsOneWidget);
    expect(getWords(tester).onPressed, isNotNull);
  });

  testWidgets('chosen pages over 150 000 characters turn Get words off (AC-12)', (tester) async {
    await openView(tester, textLength: pdfTextLimit + 1);
    final msg = tester.widget<Text>(find.text('These pages hold too much text — choose fewer pages'));
    expect(msg.style?.color, errorColour(tester));
    expect(getWords(tester).onPressed, isNull);
  });

  testWidgets('chosen pages of exactly 150 000 characters are accepted (AC-12)', (tester) async {
    await openView(tester, textLength: pdfTextLimit);
    expect(find.text('These pages hold too much text — choose fewer pages'), findsNothing);
    expect(getWords(tester).onPressed, isNotNull);
  });

  testWidgets('review-4: chosen pages with no characters: no English text, Get words off (AC-13)', (tester) async {
    await openView(tester, textLength: 0);
    final msg = tester.widget<Text>(find.text(PdfImportMessages.noEnglish));
    expect(msg.style?.color, errorColour(tester));
    expect(getWords(tester).onPressed, isNull);
  });

  PdfHighlights highlightsOf(Iterable<String> texts) {
    var h = PdfHighlights.empty;
    var i = 0;
    for (final t in texts) {
      h = h.tap(2, i * 200, i * 200 + t.length, t, 'Sentence.');
      i++;
    }
    return h;
  }

  testWidgets('review-7: more than 100 highlights turn Get words off', (tester) async {
    final hundred = [for (var i = 0; i < 100; i++) 'w$i'];
    await openView(tester, maximum: 100, initial: highlightsOf(hundred), collectionWords: const ['w0', 'w1']);
    expect(getWords(tester).onPressed, isNotNull);
    await add(tester, 1);
    final msg = tester.widget<Text>(find.text('At most 100 highlights per import'));
    expect(msg.style?.color, errorColour(tester));
    expect(getWords(tester).onPressed, isNull);
  });

  testWidgets('review-7: a highlight over 100 characters turns Get words off', (tester) async {
    await openView(tester, initial: highlightsOf(['x' * 101]));
    final msg = tester.widget<Text>(find.text('A highlight holds up to 100 characters'));
    expect(msg.style?.color, errorColour(tester));
    expect(getWords(tester).onPressed, isNull);
  });

  testWidgets('review-7: a highlight of exactly 100 characters is accepted', (tester) async {
    await openView(tester, initial: highlightsOf(['x' * 100]));
    expect(getWords(tester).onPressed, isNotNull);
  });

  testWidgets('the six-word note stands for 2 s (AC-04)', (tester) async {
    await openView(tester);
    await tester.tap(find.text('long drag'));
    await tester.pump();
    expect(find.text('A highlight holds up to 6 words'), findsOneWidget);
    expect(getWords(tester).onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.text('A highlight holds up to 6 words'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('A highlight holds up to 6 words'), findsNothing);
    expect(getWords(tester).onPressed, isNotNull);
  });

  testWidgets('Back returns to the settings with the highlights kept (AC-02)', (tester) async {
    await openView(tester);
    await add(tester, 2);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isA<PdfHighlightBack>());
    expect((result! as PdfHighlightBack).highlights.entries.length, 2);
  });

  testWidgets('the system back is Back too', (tester) async {
    await openView(tester, initial: PdfHighlights.empty.tap(2, 0, 3, 'cat', 'A cat.'));
    expect(find.text('1 highlighted · up to 25 words'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(result, isA<PdfHighlightBack>());
    expect((result! as PdfHighlightBack).highlights.entries.single.text, 'cat');
  });
}
