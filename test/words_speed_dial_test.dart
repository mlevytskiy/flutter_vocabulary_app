import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/features/words/widgets/words_speed_dial.dart';

/// words-from-pdf T11 (AC-01, SCR-01): the dial's items, in order; words-from-link L6 (AC-01) adds From web link
/// right after From PDF.
void main() {
  testWidgets('five items in order; From PDF and From web link call their callbacks', (tester) async {
    var pdf = 0;
    var link = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        floatingActionButton: WordsSpeedDial(
          onTakePhoto: () {},
          onFromSubtitles: () {},
          onFromPdf: () => pdf++,
          onFromLink: () => link++,
          onImportFromQuizlet: () {},
        ),
      ),
    ));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    const labels = ['Get words from photo', 'From subtitles', 'From PDF', 'From web link', 'Import from Quizlet'];
    final tops = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
    // The dial opens upward: the first child is the lowest on screen.
    expect(tops, orderedEquals([...tops]..sort((a, b) => b.compareTo(a))));
    expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);
    expect(find.byIcon(Icons.link), findsOneWidget);

    await tester.tap(find.text('From PDF'));
    await tester.pumpAndSettle();
    expect(pdf, 1);
    expect(link, 0);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('From web link'));
    await tester.pumpAndSettle();
    expect(link, 1);
    expect(pdf, 1);
  });
}
