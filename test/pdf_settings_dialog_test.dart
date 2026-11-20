import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_default_rules.dart';
import 'package:flutter_vocabulary_app/core/providers.dart' show PdfImportPrefs;
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_settings_dialog.dart';

/// words-from-pdf T12: the settings dialog (SCR-03) — AC-02, AC-02b, AC-10,
/// AC-11, AC-12.
void main() {
  const edited = PdfImportPrefs(maximum: 25, level: EnglishLevel.b2, rules: 'Only phrasal verbs.');

  late PdfImportSettings? result;
  late bool closed;

  Future<void> openDialog(
    WidgetTester tester, {
    PdfImportPrefs initial = edited,
    int pageCount = 12,
    PdfImportSettings? previous,
  }) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    closed = false;
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showPdfSettingsDialog(
              context,
              fileName: 'Biology notes.pdf',
              pageCount: pageCount,
              initial: initial,
              previous: previous,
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

  TextButton nextButton(WidgetTester tester) => tester.widget<TextButton>(find.widgetWithText(TextButton, 'Next'));
  Finder field(String key) => find.byKey(Key(key));
  Color errorColour(WidgetTester tester) => Theme.of(tester.element(find.text('Next'))).colorScheme.error;

  testWidgets('opens with the remembered values, the note and Rules counter (AC-02)', (tester) async {
    await openDialog(tester);
    expect(find.text('Words from PDF'), findsOneWidget);
    expect(find.text('Biology notes'), findsOneWidget, reason: 'the file name without .pdf');
    expect(tester.widget<DropdownButton<EnglishLevel>>(find.byType(DropdownButton<EnglishLevel>)).value, EnglishLevel.b2);
    expect(find.text('My English level'), findsOneWidget);
    expect(find.widgetWithText(TextField, '25'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'all (1–12)'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Only phrasal verbs.'), findsOneWidget);
    expect(find.text('19 / 800'), findsOneWidget);
    expect(find.text('Reset to default'), findsOneWidget);
    expect(find.text('The text of the chosen pages is sent to the AI to pick words.'), findsOneWidget);
    expect(find.text('At most 50 pages are read at a time'), findsNothing);
    expect(nextButton(tester).onPressed, isNotNull);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result!.maximum, 25);
    expect(result!.level, EnglishLevel.b2);
    expect((result!.pageFrom, result!.pageTo), (1, 12));
    expect(result!.rules, 'Only phrasal verbs.');
  });

  testWidgets('first time: default Rules; Reset to default puts them back (AC-02b, AC-10)', (tester) async {
    await openDialog(tester, initial: const PdfImportPrefs(maximum: 20, level: EnglishLevel.b1, rules: pdfDefaultRules));
    expect(find.widgetWithText(TextField, '20'), findsOneWidget);
    expect(find.text('${pdfDefaultRules.length} / 800'), findsOneWidget);
    await tester.enterText(field('pdf-rules'), 'Phrasal verbs only');
    await tester.pump();
    expect(find.text('18 / 800'), findsOneWidget);
    await tester.tap(find.text('Reset to default'));
    await tester.pump();
    expect(find.widgetWithText(TextField, pdfDefaultRules), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(result!.rules, pdfDefaultRules);
    expect(result!.level, EnglishLevel.b1);
  });

  testWidgets('Close returns null', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('maximum outside 1 to 100 keeps Next off with the message (AC-11)', (tester) async {
    await openDialog(tester);
    for (final bad in ['0', '101', '']) {
      await tester.enterText(field('pdf-maximum'), bad);
      await tester.pump();
      expect(nextButton(tester).onPressed, isNull, reason: 'maximum "$bad"');
      final msg = tester.widget<Text>(find.text('The maximum must be from 1 to 100'));
      expect(msg.style?.color ?? errorColour(tester), errorColour(tester));
    }
    await tester.enterText(field('pdf-maximum'), '100');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
    expect(find.text('The maximum must be from 1 to 100'), findsNothing);
  });

  testWidgets('empty Rules or more than 800 characters keep Next off (AC-11)', (tester) async {
    await openDialog(tester);
    const msg = 'Rules must not be empty and hold up to 800 characters — or Reset to default';
    await tester.enterText(field('pdf-rules'), '');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNull);
    expect(find.text(msg), findsOneWidget);
    await tester.enterText(field('pdf-rules'), 'a' * 801);
    await tester.pump();
    expect(find.text('801 / 800'), findsOneWidget);
    expect(nextButton(tester).onPressed, isNull);
    expect(find.text(msg), findsOneWidget);
    await tester.enterText(field('pdf-rules'), 'a' * 800);
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
    expect(find.text(msg), findsNothing);
  });

  testWidgets('a page range outside the PDF keeps Next off; a–b is read (AC-11)', (tester) async {
    await openDialog(tester);
    const msg = 'Pages 1 to 12, at most 50 pages';
    for (final bad in ['0–3', '5–13', '7–3', 'abc', '']) {
      await tester.enterText(field('pdf-pages'), bad);
      await tester.pump();
      expect(nextButton(tester).onPressed, isNull, reason: 'pages "$bad"');
      expect(find.text(msg), findsOneWidget);
    }
    await tester.enterText(field('pdf-pages'), '3-7');
    await tester.pump();
    expect(find.text(msg), findsNothing);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect((result!.pageFrom, result!.pageTo), (3, 7));
  });

  testWidgets('a 320-page PDF opens at 1–50 with the note; 51 pages are refused (AC-12)', (tester) async {
    await openDialog(tester, pageCount: 320);
    expect(find.widgetWithText(TextField, '1–50'), findsOneWidget);
    expect(find.text('At most 50 pages are read at a time'), findsOneWidget);
    await tester.enterText(field('pdf-pages'), '10–60');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNull);
    expect(find.text('Pages 1 to 320, at most 50 pages'), findsOneWidget);
    await tester.enterText(field('pdf-pages'), '271–320');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
  });

  testWidgets('Back from the highlight view reopens with the settings kept (AC-02)', (tester) async {
    await openDialog(
      tester,
      previous: const PdfImportSettings(
        maximum: 30,
        level: EnglishLevel.c1,
        pageFrom: 2,
        pageTo: 4,
        rules: 'Kept rules',
      ),
    );
    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    expect(find.widgetWithText(TextField, '2–4'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Kept rules'), findsOneWidget);
    expect(tester.widget<DropdownButton<EnglishLevel>>(find.byType(DropdownButton<EnglishLevel>)).value, EnglishLevel.c1);
  });
}
