import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/vocab_word.dart';
import 'package:flutter_vocabulary_app/core/table/table_columns.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/vocab_result_dialog.dart';

/// words-from-table W5 (AC-03, AC-04, AC-07): the results dialog after a table.
void main() {
  const harbour = (word: 'harbour', translation: 'гавань', definition: '', context: 'The harbour was full.');
  const tide = (word: 'tide', translation: '', definition: 'The sea rising.', context: '');

  Future<void> open(WidgetTester tester, TableCandidates rows,
      {bool truncated = false, void Function(List<VocabWord>?)? onResult}) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            final r = await showTableResultDialog(context, rows, sheetName: 'Teacher words', truncated: truncated);
            onResult?.call(r);
          },
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('the sheet name on top, rows in order with what the table gave, no lines when none apply',
      (tester) async {
    await open(tester, (candidates: [harbour, tide], skipped: 0, skippedOtherLanguage: 0));
    expect(find.text('Teacher words'), findsOneWidget);
    expect(find.textContaining('skipped'), findsNothing);
    expect(find.textContaining('first 1 000'), findsNothing);
    expect(find.text('Translation: гавань'), findsOneWidget);
    expect(find.text('Context: The harbour was full.'), findsOneWidget);
    expect(find.text('Definition: The sea rising.'), findsOneWidget);
    expect(find.textContaining('Translation:'), findsOneWidget, reason: 'an empty translation stays empty');
    expect(tester.getTopLeft(find.text('harbour')).dy, lessThan(tester.getTopLeft(find.text('tide')).dy));
  });

  testWidgets('AC-04, AC-07: the 1 000-row line and the skip line counting every skipped row', (tester) async {
    await open(tester, (candidates: [harbour], skipped: 3, skippedOtherLanguage: 2), truncated: true);
    expect(find.textContaining('Only the first 1 000 rows are read'), findsOneWidget);
    expect(
        find.textContaining(
            '5 rows skipped: already in the collection, repeated, without a word or in another language'),
        findsOneWidget);
    expect(tableSkippedLine(1), '1 row skipped: already in the collection, repeated, without a word or in another language');
  });

  testWidgets('AC-04: nothing left says "No new words in this table."', (tester) async {
    await open(tester, (candidates: <TableCandidate>[], skipped: 2, skippedOtherLanguage: 0));
    expect(find.text('No new words in this table.'), findsOneWidget);
  });

  testWidgets('Done returns the kept rows; a context is marked from the source', (tester) async {
    List<VocabWord>? result;
    await open(tester, (candidates: [harbour, tide], skipped: 0, skippedOtherLanguage: 0), onResult: (r) => result = r);
    await tester.tap(find.byIcon(Icons.close).last); // remove tide
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(result!.single.word, 'harbour');
    expect(result!.single.translation, 'гавань');
    expect(result!.single.description, isNull);
    expect(result!.single.context, 'The harbour was full.');
    expect(result!.single.contextSource, 'source');
  });
}
