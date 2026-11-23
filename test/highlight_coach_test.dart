import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/highlight_coach.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/link_text_view.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_highlight_view.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/pdf_settings_dialog.dart'
    show PdfImportSettings;
import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';

/// The highlight coach card (owner, 2026-11-23, variant C): over the PDF and
/// web-page highlight views on the first imports, until Got it.
void main() {
  PdfHighlightViewResult? result;

  Future<void> host(WidgetTester tester,
      Future<PdfHighlightViewResult> Function(BuildContext) open,
      {bool reducedMotion = false}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    result = null;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: child!,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await open(context),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    // The samples loop, so no pumpAndSettle while the card is up.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<PdfHighlightViewResult> pdfView(BuildContext context, bool coach) =>
      showPdfHighlightView(
        context,
        fileName: 'Unit 4 Travel',
        pageCount: 12,
        maximum: 20,
        initial: PdfHighlights.empty,
        collectionWords: const [],
        chosenTextLength: 1000,
        pageView: (_, __) => const Text('pages'),
        showCoach: coach,
      );

  testWidgets(
      'PDF view: the card shows the two-line title, both gestures, the AI line and Got it',
      (tester) async {
    await host(tester, (c) => pdfView(c, true));
    expect(find.text('Mark the words you must learn'), findsOneWidget);
    expect(find.text('(it is optional)'), findsOneWidget);
    expect(find.text('Tap a word to highlight it'), findsOneWidget);
    expect(find.text('Hold and drag for a phrase'), findsOneWidget);
    expect(
        find.textContaining(
            'The AI adds more words until it reaches your maximum'),
        findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightCoach), findsNothing);
    expect(find.text('pages'), findsOneWidget);
    expect(find.text('Get words'), findsOneWidget);
  });

  testWidgets('PDF view: without showCoach there is no card', (tester) async {
    await host(tester, (c) => pdfView(c, false));
    expect(find.byType(HighlightCoach), findsNothing);
  });

  testWidgets('PDF view: the system back closes the card first, then the view',
      (tester) async {
    await host(tester, (c) => pdfView(c, true));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HighlightCoach), findsNothing);
    expect(result, isNull, reason: 'the view is still open');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(result, isA<PdfHighlightBack>());
  });

  testWidgets('less motion: the samples stand still', (tester) async {
    await host(tester, (c) => pdfView(c, true), reducedMotion: true);
    await tester.pumpAndSettle(); // settles: nothing loops
    expect(find.byType(HighlightCoach), findsOneWidget);
  });

  testWidgets('web-page view: the same card, Got it shows the text',
      (tester) async {
    await host(
      tester,
      (c) => showLinkTextView(
        c,
        title: 'At the airport',
        host: 'example.com',
        paragraphs: const ['Maria checked in early.'],
        settings: const PdfImportSettings(
            maximum: 20,
            level: EnglishLevel.b1,
            pageFrom: 1,
            pageTo: 1,
            rules: 'r'),
        initial: PdfHighlights.empty,
        collectionWords: const [],
        showCoach: true,
      ),
    );
    expect(find.text('Mark the words you must learn'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightCoach), findsNothing);
  });

  group('HighlightCoachSeenNotifier', () {
    Future<ProviderContainer> fresh(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(highlightCoachSeenProvider);
      await c.read(highlightCoachSeenProvider.notifier).loaded;
      return c;
    }

    test('due on the first two imports, then not', () async {
      final c = await fresh({});
      final n = c.read(highlightCoachSeenProvider.notifier);
      expect(n.due, isTrue);
      await n.recordShown();
      expect(n.due, isTrue);
      await n.recordShown();
      expect(n.due, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(HighlightCoachSeenNotifier.prefsKey), 2);
    });

    test('the count is kept across restarts', () async {
      final c = await fresh({HighlightCoachSeenNotifier.prefsKey: 2});
      expect(c.read(highlightCoachSeenProvider), 2);
      expect(c.read(highlightCoachSeenProvider.notifier).due, isFalse);
    });
  });
}
