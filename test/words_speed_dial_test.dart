import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/features/words/widgets/words_speed_dial.dart';

/// words-from-pdf T11 (AC-01, SCR-01): the dial's four items, in order.
void main() {
  testWidgets('four items in order and From PDF calls onFromPdf', (tester) async {
    var pdf = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        floatingActionButton: WordsSpeedDial(
          onTakePhoto: () {},
          onFromSubtitles: () {},
          onFromPdf: () => pdf++,
          onImportFromQuizlet: () {},
        ),
      ),
    ));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    const labels = ['Get words from photo', 'From subtitles', 'From PDF', 'Import from Quizlet'];
    final tops = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
    // The dial opens upward: the first child is the lowest on screen.
    expect(tops, orderedEquals([...tops]..sort((a, b) => b.compareTo(a))));
    expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);

    await tester.tap(find.text('From PDF'));
    await tester.pumpAndSettle();
    expect(pdf, 1);
  });
}
