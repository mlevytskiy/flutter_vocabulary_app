import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/vocab_result_dialog.dart';

/// words-from-pdf T14 (AC-06, AC-19, AC-21): the PDF results dialog.
void main() {
  const osmosis = PdfResultWord(
      word: 'osmosis', translation: 'осмос', definition: 'Water moving through a membrane.', highlight: true, inCollection: true);
  const reluctant = PdfResultWord(
      word: 'reluctant', translation: 'неохочий', definition: 'Unwilling.', context: 'He was reluctant.', highlight: true);
  const tide = PdfResultWord(word: 'tide', translation: 'приплив', definition: 'The sea rising.');

  /// Opens the dialog; [result] holds what it resolved with and [closed] is set when it did.
  Future<void> open(WidgetTester tester, List<PdfResultWord> words,
      {required void Function(List<PdfResultWord>?) onResult}) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              onResult(await showPdfResultDialog(context, words: words, pdfName: 'Biology notes', infoLine: 'Sonnet 5.5 · 3.20s · ≈ \$0.012')),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('header is the PDF name and the info line, no poster; words in the order given', (tester) async {
    await open(tester, [osmosis, reluctant, tide], onResult: (_) {});
    expect(find.text('Biology notes'), findsOneWidget);
    expect(find.text('Sonnet 5.5 · 3.20s · ≈ \$0.012'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    final order = ['osmosis', 'reluctant', 'tide'].map((w) => tester.getTopLeft(find.textContaining(w).first).dy).toList();
    expect(order, [...order]..sort());
    expect(find.text('Translation: неохочий'), findsOneWidget);
    expect(find.text('Definition: Unwilling.'), findsOneWidget);
    expect(find.text('Context: He was reluctant.'), findsOneWidget);
  });

  testWidgets('an in-collection highlight has the label in the secondary colour and no remove control', (tester) async {
    await open(tester, [osmosis, reluctant], onResult: (_) {});
    expect(find.textContaining('in collection', findRichText: true), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget, reason: 'only reluctant can be removed');
    final rich = tester.widget<RichText>(find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('in collection')));
    TextSpan? label;
    rich.text.visitChildren((s) {
      if (s is TextSpan && (s.text ?? '').contains('in collection')) label = s;
      return true;
    });
    final context = tester.element(find.byType(AlertDialog));
    expect(label!.style!.color, Theme.of(context).colorScheme.onSurfaceVariant);
  });

  testWidgets('Done returns the kept words that are not in the collection', (tester) async {
    List<PdfResultWord>? result;
    var done = false;
    await open(tester, [osmosis, reluctant, tide], onResult: (r) {
      result = r;
      done = true;
    });
    await tester.tap(find.byIcon(Icons.close).last); // remove tide
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(result!.map((w) => w.word), ['reluctant']);
  });

  testWidgets('closing without Done returns null', (tester) async {
    List<PdfResultWord>? result = [tide];
    var done = false;
    await open(tester, [reluctant], onResult: (r) {
      result = r;
      done = true;
    });
    await tester.tapAt(const Offset(2, 2)); // the barrier
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(result, isNull);
  });

  testWidgets('only in-collection highlights: the empty message shows and Done returns nothing', (tester) async {
    List<PdfResultWord>? result;
    await open(tester, [osmosis], onResult: (r) => result = r);
    expect(find.text('No new words on these pages.'), findsOneWidget);
    expect(find.textContaining('osmosis'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(result, isEmpty);
  });

  testWidgets('no words at all, or all removed: the empty message', (tester) async {
    await open(tester, [], onResult: (_) {});
    expect(find.text('No new words on these pages.'), findsOneWidget);
  });

  testWidgets('removing every addable word leaves the message', (tester) async {
    await open(tester, [tide], onResult: (_) {});
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('No new words on these pages.'), findsOneWidget);
  });

  test('pdfInfoLine: model · time · cost, Sonnet 5 priced', () {
    expect(
        pdfInfoLine(model: SubtitleModel.sonnet5, elapsed: const Duration(milliseconds: 3200), inputTokens: 5000, outputTokens: 1000),
        'Sonnet 5 · 3.20s · ≈ \$0.020');
    expect(pdfInfoLine(model: SubtitleModel.sonnet5, elapsed: const Duration(seconds: 1), inputTokens: 1, outputTokens: 1),
        'Sonnet 5 · 1.00s · < \$0.001');
  });
}
