import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/link_text_view.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_settings_dialog.dart';

/// words-from-link L9: the text highlight view (SCR-05) — AC-04.
void main() {
  const paragraphs = [
    'How tides work',
    'You must take into account the pull of the moon when you plan a long walk on the beach.',
    'The second paragraph talks about the sun and the wind over the open sea.',
  ];

  late PdfHighlightViewResult? result;
  late bool closed;

  Future<void> openView(WidgetTester tester, {int maximum = 25, PdfHighlights initial = PdfHighlights.empty}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    closed = false;
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showLinkTextView(
              context,
              title: 'How tides work',
              host: 'example.org',
              paragraphs: paragraphs,
              headings: const {1},
              settings: PdfImportSettings(
                maximum: maximum,
                level: EnglishLevel.b1,
                pageFrom: 1,
                pageTo: paragraphs.length,
                rules: 'R',
              ),
              initial: initial,
              collectionWords: const [],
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

  /// The paragraph [n] (1-based) as laid out on screen.
  RenderParagraph paragraph(WidgetTester tester, int n) => tester.renderObject<RenderParagraph>(
      find.byKey(ValueKey('link-paragraph-$n')));

  /// The screen point in the middle of [word]'s [occurrence] in paragraph [n].
  Offset wordCentre(WidgetTester tester, int n, String word) {
    final p = paragraph(tester, n);
    final text = paragraphs[n - 1];
    final s = text.indexOf(word);
    final box = p.getBoxesForSelection(TextSelection(baseOffset: s, extentOffset: s + word.length)).first;
    return p.localToGlobal(box.toRect().center);
  }

  Future<void> tapWord(WidgetTester tester, int n, String word) async {
    await tester.tapAt(wordCentre(tester, n, word));
    await tester.pump(const Duration(milliseconds: 400)); // past the double-tap window
  }

  FilledButton getWords(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Get words'));

  testWidgets('top bar: Back, page title and host; paragraphs; the counter', (tester) async {
    await openView(tester);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.text('example.org'), findsOneWidget);
    expect(find.text('How tides work'), findsNWidgets(2), reason: 'the top bar and the heading paragraph');
    expect(find.text(paragraphs[1]), findsOneWidget);
    expect(find.text('0 highlighted · up to 25 words'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text(paragraphs[1])));
    expect(paragraph(tester, 1).text.style!.fontSize, theme.textTheme.titleMedium!.fontSize);
    expect(paragraph(tester, 2).text.style!.fontSize, theme.textTheme.bodyMedium!.fontSize);
  });

  testWidgets('a tap highlights a word and the counter updates; a second tap removes it', (tester) async {
    await openView(tester);
    await tapWord(tester, 2, 'moon');
    expect(find.text('1 highlighted · up to 25 words'), findsOneWidget);
    await tapWord(tester, 2, 'moon');
    expect(find.text('0 highlighted · up to 25 words'), findsOneWidget);
    await tapWord(tester, 3, 'wind');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isA<PdfHighlightBack>());
    final e = result!.highlights.entries.single;
    expect(e.text, 'wind');
    expect(e.first.page, 3, reason: 'the paragraph number is the page');
    expect(e.sentence, paragraphs[2]);
  });

  testWidgets('adjacent taps join into "take into account"', (tester) async {
    await openView(tester);
    await tapWord(tester, 2, 'take');
    await tapWord(tester, 2, 'into');
    await tapWord(tester, 2, 'account');
    expect(find.text('1 highlighted · up to 25 words'), findsOneWidget);
    await tester.tap(find.text('Get words'));
    await tester.pumpAndSettle();
    expect(result, isA<PdfGetWords>());
    expect(result!.highlights.entries.single.text, 'take into account');
  });

  testWidgets('a long-press drag across two paragraphs stays in the first', (tester) async {
    await openView(tester);
    final gesture = await tester.startGesture(wordCentre(tester, 2, 'beach'));
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveTo(wordCentre(tester, 3, 'second'));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final e = result!.highlights.entries.single;
    expect(e.first.page, 2);
    expect(e.text, 'beach');
  });

  testWidgets('a drag over more than 6 words is cut with the note', (tester) async {
    await openView(tester);
    final gesture = await tester.startGesture(wordCentre(tester, 2, 'You'));
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.moveTo(wordCentre(tester, 2, 'moon'));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(find.text('A highlight holds up to 6 words'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(result!.highlights.entries.single.text, 'You must take into account the');
  });

  testWidgets('Get words is off over the maximum, with the message', (tester) async {
    await openView(tester, maximum: 1);
    await tapWord(tester, 2, 'moon');
    expect(getWords(tester).onPressed, isNotNull);
    await tapWord(tester, 3, 'wind');
    expect(find.text('2 highlighted · up to 1 words'), findsOneWidget);
    expect(find.text('Raise the maximum or remove highlights'), findsOneWidget);
    expect(getWords(tester).onPressed, isNull);
  });
}
