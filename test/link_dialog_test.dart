import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/features/words/widgets/link_dialog.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/link_opening_dialog.dart';

/// words-from-link L7 (AC-01, AC-05, AC-11, SCR-02, SCR-03).
void main() {
  late Future<Uri?>? result;

  Future<void> open(WidgetTester tester, {String? clipboardText}) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => result = showLinkDialog(context, clipboardText: clipboardText),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  bool nextEnabled(WidgetTester tester) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, 'Next')).onPressed != null;

  group('link dialog', () {
    testWidgets('title, empty field, Next off, Paste and Close', (tester) async {
      await open(tester);
      expect(find.text('Words from web link'), findsOneWidget);
      expect(fieldText(tester), '');
      expect(nextEnabled(tester), isFalse);
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('AC-01: an http(s) clipboard text prefills the field', (tester) async {
      await open(tester, clipboardText: 'https://example.com/a');
      expect(fieldText(tester), 'https://example.com/a');
      expect(nextEnabled(tester), isTrue);
    });

    testWidgets('AC-01: other clipboard text does not prefill', (tester) async {
      await open(tester, clipboardText: 'hello https://example.com');
      expect(fieldText(tester), '');
      expect(nextEnabled(tester), isFalse);
    });

    testWidgets('Paste fills the field from the clipboard', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async => call.method == 'Clipboard.getData' ? {'text': 'http://a.org/x'} : null);
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await open(tester);
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(fieldText(tester), 'http://a.org/x');
      expect(nextEnabled(tester), isTrue);
    });

    testWidgets('text that is not an http(s) address is told so under the field', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'just words');
      await tester.pump();
      expect(find.text('Paste a web link (https://…)'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'https://example.com');
      await tester.pump();
      expect(find.text('Paste a web link (https://…)'), findsNothing);
    });

    testWidgets('AC-05: Next with a local address says it cannot be opened', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'http://192.168.0.1/x');
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text("This link can't be opened. Paste a web link (https://…)."), findsOneWidget);
      expect(find.text('Words from web link'), findsOneWidget);
    });

    testWidgets('Next returns the address; Close returns null', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), '  https://example.com/a?b=1 ');
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(await result, Uri.parse('https://example.com/a?b=1'));

      await open(tester);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(await result, isNull);
    });
  });

  group('Opening link… dialog', () {
    Future<void> openOpening<T>(WidgetTester tester, Future<T> work, VoidCallback onCancel,
        void Function(Future<LinkOpening<T>>) got) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => got(showLinkOpeningDialog<T>(context, work: work, onCancel: onCancel)),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows the bar and Cancel; the result closes it', (tester) async {
      final work = Future<int>.delayed(const Duration(seconds: 1), () => 7);
      late Future<LinkOpening<int>> out;
      await openOpening<int>(tester, work, () {}, (f) => out = f);
      expect(find.text('Opening link…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final r = await out;
      expect(r, isA<LinkOpened<int>>());
      expect((r as LinkOpened<int>).value, 7);
      expect(find.text('Opening link…'), findsNothing);
    });

    testWidgets('AC-11: Cancel calls onCancel and returns cancelled', (tester) async {
      var cancelled = 0;
      late Future<LinkOpening<int>> out;
      await openOpening<int>(tester, Completer<int>().future, () => cancelled++, (f) => out = f);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(cancelled, 1);
      expect(await out, isA<LinkOpenCancelled<int>>());
      expect(find.text('Opening link…'), findsNothing);
    });

    testWidgets('a failure closes it with the error', (tester) async {
      late Future<LinkOpening<int>> out;
      final work = Completer<int>();
      await openOpening<int>(tester, work.future, () {}, (f) => out = f);
      work.completeError(StateError('x'));
      await tester.pumpAndSettle();
      expect(await out, isA<LinkOpenFailed<int>>());
    });
  });
}
