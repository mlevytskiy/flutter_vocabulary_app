import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup_menu_2/popup_menu_2.dart';

import 'package:flutter_vocabulary_app/core/widgets/layout_scale.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/definition_dots_button.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/translation_dots_button.dart';

/// The Words screen's dots popups open right under their dots on a phone
/// narrower than 393 pt too. There `LayoutScale` draws the app scaled down;
/// `popup_menu_2` places the menu at the dots' *screen* position inside the
/// scaled overlay, so the popup drifted up and left, more the lower the row.
void main() {
  dotsToggleTests();

  Future<CustomPopupMenuController> pumpRow(
    WidgetTester tester,
    Size screen,
    Widget Function(CustomPopupMenuController) dots,
  ) async {
    tester.view.physicalSize = screen * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final controller = CustomPopupMenuController();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => LayoutScale(child: child!),
      home: Scaffold(
        body: Stack(children: [
          Positioned(
            right: 40,
            top: 560,
            height: 48,
            child: dots(controller),
          ),
        ]),
      ),
    ));
    await tester.pump();
    return controller;
  }

  // Above or below the dots (the package picks the roomier half), the arrow
  // keeps the 6 pt margin, drawn scaled.
  void expectNextToDots(Rect arrow, Rect dots) {
    final gap = arrow.top >= dots.bottom
        ? arrow.top - dots.bottom
        : dots.top - arrow.bottom;
    expect(gap, inInclusiveRange(0, 6.5));
  }

  // The arrow's ClipPath is the one the package draws under the dots.
  Rect arrowRect(WidgetTester tester) =>
      tester.getRect(find.byType(ClipPath).last);

  for (final screen in const [Size(360, 760), Size(393, 852)]) {
    testWidgets(
        'translation dots: the arrow sits under the dots on ${screen.width}',
        (tester) async {
      await pumpRow(
        tester,
        screen,
        (c) => TranslationDotsButton(
          key: const Key('dots'),
          controller: c,
          onSelectTranslation: (_) {},
          onLoadTranslations: () async => null,
          onOpen: () {},
          onClose: () {},
        ),
      );
      final dots = tester.getRect(find.byKey(const Key('dots')));
      await tester.tap(find.byKey(const Key('dots')));
      await tester.pumpAndSettle();
      final arrow = arrowRect(tester);
      expect(arrow.center.dx, closeTo(dots.center.dx, 0.5));
      expectNextToDots(arrow, dots);
    });

    testWidgets(
        'definition dots: the arrow sits under the dots on ${screen.width}',
        (tester) async {
      await pumpRow(
        tester,
        screen,
        (c) => DefinitionDotsButton(
          key: const Key('dots'),
          controller: c,
          onSelectSense: (_) {},
          onLoadSenses: () async => null,
          onOpen: () {},
          onClose: () {},
        ),
      );
      final dots = tester.getRect(find.byKey(const Key('dots')));
      await tester.tap(find.byKey(const Key('dots')));
      await tester.pumpAndSettle();
      final arrow = arrowRect(tester);
      expect(arrow.center.dx, closeTo(dots.center.dx, 0.5));
      expectNextToDots(arrow, dots);
    });
  }
}

/// A tap on the dots of an open menu closes it and leaves it closed; a tap
/// outside closes it; the next tap on the dots opens it again (owner,
/// 2026-11-23). The package closes the menu on the finger going down, and the
/// dots' tap used to reopen it on the finger going up.
void dotsToggleTests() {
  Future<CustomPopupMenuController> pump(WidgetTester tester) async {
    final controller = CustomPopupMenuController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          const Positioned.fill(child: SizedBox.expand(key: Key('outside'))),
          Positioned(
            right: 40,
            top: 100,
            height: 48,
            child: TranslationDotsButton(
              key: const Key('dots'),
              controller: controller,
              onSelectTranslation: (_) {},
              onLoadTranslations: () async => null,
              onOpen: () {},
              onClose: () {},
            ),
          ),
        ]),
      ),
    ));
    await tester.pump();
    return controller;
  }

  testWidgets('a tap on the dots of an open menu closes it', (tester) async {
    final c = await pump(tester);
    await tester.tap(find.byKey(const Key('dots')));
    await tester.pumpAndSettle();
    expect(c.menuIsShowing, isTrue);

    await tester.tap(find.byKey(const Key('dots')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.menuIsShowing, isFalse);

    // Later, the dots open it again.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 350)));
    await tester.tap(find.byKey(const Key('dots')));
    await tester.pumpAndSettle();
    expect(c.menuIsShowing, isTrue);
  });

  testWidgets('a tap outside closes the open menu', (tester) async {
    final c = await pump(tester);
    await tester.tap(find.byKey(const Key('dots')));
    await tester.pumpAndSettle();
    expect(c.menuIsShowing, isTrue);

    await tester.tapAt(const Offset(20, 500));
    await tester.pumpAndSettle();
    expect(c.menuIsShowing, isFalse);
    // The package's own 300 ms tap guard.
    await tester.pump(const Duration(milliseconds: 400));
  });
}
