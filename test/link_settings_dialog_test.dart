import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';
import 'package:flutter_vocabulary_app/core/providers.dart' show PdfImportPrefs;
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_settings_dialog.dart';

/// words-from-link L8: the settings dialog in web-page mode (SCR-04) —
/// AC-04, AC-10.
void main() {
  const prefs = PdfImportPrefs(maximum: 25, level: EnglishLevel.b2, rules: 'Only phrasal verbs.');

  late PdfImportSettings? result;
  late bool closed;

  Future<void> openDialog(
    WidgetTester tester, {
    required List<String> paragraphs,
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
            result = await showWebPageSettingsDialog(
              context,
              pageTitle: 'How tides work',
              paragraphs: paragraphs,
              initial: prefs,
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
  Finder paragraphsField() => find.byKey(const Key('pdf-pages'));

  testWidgets('web page mode: title, page title, Paragraphs all (1–N), shared values (AC-04)', (tester) async {
    await openDialog(tester, paragraphs: List.generate(12, (i) => 'Paragraph number $i here.'));
    expect(find.text('Words from web page'), findsOneWidget);
    expect(find.text('Words from PDF'), findsNothing);
    expect(find.text('How tides work'), findsOneWidget);
    expect(find.text('Paragraphs'), findsOneWidget);
    expect(find.text('Pages'), findsNothing);
    expect(find.widgetWithText(TextField, 'all (1–12)'), findsOneWidget);
    expect(find.widgetWithText(TextField, '25'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Only phrasal verbs.'), findsOneWidget);
    expect(tester.widget<DropdownButton<EnglishLevel>>(find.byType(DropdownButton<EnglishLevel>)).value, EnglishLevel.b2);
    expect(find.text('Reset to default'), findsOneWidget);
    expect(find.text('The text of the chosen pages is sent to the AI to pick words.'), findsOneWidget);
    expect(find.text('At most 150 000 characters are read at a time'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect((result!.pageFrom, result!.pageTo), (1, 12));
    expect(result!.maximum, 25);
    expect(result!.level, EnglishLevel.b2);
    expect(result!.rules, 'Only phrasal verbs.');
  });

  testWidgets('a long article opens at the range that fits 150 000 characters, with the note (AC-10)', (tester) async {
    // 900 paragraphs of 1 000 characters: 150 fit.
    await openDialog(tester, paragraphs: List.generate(900, (_) => 'a' * 1000));
    expect(find.widgetWithText(TextField, '1–150'), findsOneWidget);
    expect(find.text('At most 150 000 characters are read at a time'), findsOneWidget);
    expect(nextButton(tester).onPressed, isNotNull);

    await tester.enterText(paragraphsField(), '151–300');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect((result!.pageFrom, result!.pageTo), (151, 300));
  });

  testWidgets('a range over 150 000 characters or outside 1–N turns Next off (AC-10)', (tester) async {
    await openDialog(tester, paragraphs: List.generate(900, (_) => 'a' * 1000));
    for (final bad in ['1–151', '0–3', '899–901', 'x', '5–2']) {
      await tester.enterText(paragraphsField(), bad);
      await tester.pump();
      expect(nextButton(tester).onPressed, isNull, reason: bad);
      expect(find.text('Paragraphs 1 to 900, at most 150 000 characters'), findsOneWidget, reason: bad);
    }
    await tester.enterText(paragraphsField(), '7');
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
  });

  testWidgets('Back from the text view reopens with the previous choice', (tester) async {
    await openDialog(
      tester,
      paragraphs: List.generate(12, (i) => 'Paragraph number $i here.'),
      previous: const PdfImportSettings(maximum: 9, level: EnglishLevel.c1, pageFrom: 3, pageTo: 5, rules: 'R'),
    );
    expect(find.widgetWithText(TextField, '3–5'), findsOneWidget);
    expect(find.widgetWithText(TextField, '9'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });
}
