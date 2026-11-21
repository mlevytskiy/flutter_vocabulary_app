import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/table/table_columns.dart';
import 'package:flutter_vocabulary_app/core/table/table_csv.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/table_columns_dialog.dart';

/// words-from-table W4 (AC-02, AC-05): the "Words from table" dialog.
void main() {
  final threeColumns = readCsvTable('Word,Translation,Example\n'
      'harbour,гавань,The harbour was full.\n'
      'tide,приплив,The tide came in.\n'
      ',порожньо,\n'
      'moon,місяць,\n'
      'sea,море,\n'
      'wind,вітер,\n'
      'sun,сонце,\n');

  final translateExport = readCsvTable('English,Ukrainian,harbour,гавань\n'
      'Ukrainian,English,приплив,tide\n'
      'English,Ukrainian,moon,місяць\n');

  Future<void> open(WidgetTester tester, TableData data, void Function(TableMapping?) onResult) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => onResult(await showTableColumnsDialog(context, name: 'Teacher words', data: data)),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  DropdownButton<int?> dropdown(WidgetTester tester, String key) =>
      tester.widget<DropdownButton<int?>>(find.byKey(Key(key)));

  Future<void> choose(WidgetTester tester, String key, String item) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('title, the sheet name, the header switch on, guesses pre-selected, Import N words', (tester) async {
    await open(tester, threeColumns, (_) {});
    expect(find.text('Words from table'), findsOneWidget);
    expect(find.text('Teacher words'), findsOneWidget);
    final header = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(header.value, isTrue);
    expect(find.text('First row is a header'), findsOneWidget);
    expect(dropdown(tester, 'table-word').value, 0);
    expect(dropdown(tester, 'table-translation').value, 1);
    expect(dropdown(tester, 'table-definition').value, isNull);
    expect(dropdown(tester, 'table-context').value, 2, reason: 'its header names it');
    expect(find.text('Import 6 words'), findsOneWidget, reason: 'the row without a word is not counted');
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('the preview shows the column letters, the header names and the first 5 data rows', (tester) async {
    await open(tester, threeColumns, (_) {});
    final preview = find.byKey(const Key('table-preview'));
    expect(find.descendant(of: preview, matching: find.text('A')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('C')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('Example')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('harbour')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('sea')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('wind')), findsNothing, reason: 'the 6th data row');
    expect(find.ancestor(of: preview, matching: find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal)), findsOneWidget);
  });

  testWidgets('switching the header off shows the first row as data and counts it', (tester) async {
    await open(tester, threeColumns, (_) {});
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    final preview = find.byKey(const Key('table-preview'));
    expect(find.descendant(of: preview, matching: find.text('Example')), findsOneWidget, reason: 'now a data cell');
    expect(find.descendant(of: preview, matching: find.text('sea')), findsNothing);
    expect(find.text('Import 7 words'), findsOneWidget);
  });

  testWidgets('a column used by one choice is disabled in the others', (tester) async {
    await open(tester, threeColumns, (_) {});
    await choose(tester, 'table-context', 'None');
    await tester.tap(find.byKey(const Key('table-context')));
    await tester.pumpAndSettle();
    final items = tester.widgetList<DropdownMenuItem<int?>>(find.byType(DropdownMenuItem<int?>)).toList();
    bool enabled(int? v) => items.lastWhere((i) => i.value == v).enabled;
    expect(enabled(0), isFalse, reason: 'A is the word');
    expect(enabled(1), isFalse, reason: 'B is the translation');
    expect(enabled(2), isTrue);
    expect(enabled(null), isTrue);
  });

  testWidgets('Import is off until Word is chosen; Import returns the choices and the header', (tester) async {
    TableMapping? result;
    await open(tester, threeColumns, (r) => result = r);
    await choose(tester, 'table-word', 'None');
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Import 0 words')).onPressed, isNull);
    await choose(tester, 'table-context', 'None');
    await choose(tester, 'table-word', 'A · Word');
    await choose(tester, 'table-context', 'C · Example');
    expect(find.text('Import 6 words'), findsOneWidget);
    await tester.tap(find.text('Import 6 words'));
    await tester.pumpAndSettle();
    expect(result!.header, isTrue);
    expect([result!.columns.word, result!.columns.translation, result!.columns.definition, result!.columns.context],
        [0, 1, null, 2]);
  });

  testWidgets('the count follows the Word choice live', (tester) async {
    await open(tester, threeColumns, (_) {});
    await choose(tester, 'table-context', 'None');
    await choose(tester, 'table-word', 'C · Example');
    expect(find.text('Import 2 words'), findsOneWidget);
  });

  testWidgets('Close returns null', (tester) async {
    TableMapping? result = (columns: const TableColumns(), header: false);
    await open(tester, threeColumns, (r) => result = r);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('AC-05: a Google Translate export has no header, the text columns as Word and Translation',
      (tester) async {
    await open(tester, translateExport, (_) {});
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
    expect(dropdown(tester, 'table-word').value, 2);
    expect(dropdown(tester, 'table-translation').value, 3);
    expect(find.text('Import 3 words'), findsOneWidget);
  });
}
