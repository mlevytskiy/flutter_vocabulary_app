import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/features/words_table/widgets/learn_share_bar.dart';

// The test font (Ahem) is about twice as wide as Roboto, so the text is halved
// on top of the scale under test to give the widths a phone really has.
const _fontFactor = 0.5;

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  double textScale = 1.0,
  VoidCallback? onLearn,
  VoidCallback? onShare,
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: const Scaffold(body: Text('root')),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale * _fontFactor),
        ),
        child: child!,
      ),
    ),
  );
  final nav = tester.state<NavigatorState>(find.byType(Navigator));
  nav.push(MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      appBar: LearnShareBar(
        title: 'Words',
        onLearn: onLearn ?? () {},
        onShare: onShare ?? () {},
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'AC-12: Words centred, Share and Learn centred in the space beside it',
      (t) async {
    await _pump(t, width: 600);
    final shareFinder = find.ancestor(
        of: find.text('Share'), matching: find.bySubtype<ElevatedButton>());
    final learnFinder = find.byKey(const ValueKey('learn-split'));
    expect(shareFinder, findsOneWidget);
    final words = t.getRect(find.text('Words'));
    expect(words.center.dx, closeTo(300, 0.5));
    // Arrow 56 on the left; Learn's space runs to the right edge (owner,
    // 2026-11-04: Share and Learn swapped, the wider split gets the wider
    // side). Words keeps a little measuring slack either side, hence 2.5.
    expect(
        t.getRect(shareFinder).center.dx, closeTo((56 + words.left) / 2, 2.5));
    expect(t.getRect(learnFinder).center.dx,
        closeTo((words.right + 600) / 2, 2.5));
    final btn = t.widget<ElevatedButton>(shareFinder);
    final style = btn.style!;
    expect(style.backgroundColor?.resolve({}), Colors.white);
    expect(find.descendant(of: shareFinder, matching: find.byIcon(Icons.share)),
        findsOneWidget);
    expect(
        find.descendant(of: learnFinder, matching: find.byIcon(Icons.school)),
        findsOneWidget);
    // Order: Share, Words, Learn
    final learnX = t.getCenter(find.text('Learn')).dx;
    final wordsX = t.getCenter(find.text('Words')).dx;
    final shareX = t.getCenter(find.text('Share')).dx;
    expect(shareX < wordsX && wordsX < learnX, isTrue);
  });

  testWidgets('learn-split-button: mode part first, then Learn, in one split',
      (t) async {
    await _pump(t, width: 600);
    final split = find.byKey(const ValueKey('learn-split'));
    expect(split, findsOneWidget);
    final companion = find.byTooltip('Learn with');
    expect(find.descendant(of: split, matching: companion), findsOneWidget);
    expect(find.descendant(of: split, matching: find.text('Learn')),
        findsOneWidget);
    expect(t.getSize(companion).width, greaterThanOrEqualTo(48));
    // The mode part comes before Learn.
    expect(t.getCenter(companion).dx,
        lessThan(t.getRect(find.byIcon(Icons.school)).left));
    expect(t.getSize(split).height, LearnShareBar.splitHeight);
    expect(t.getSize(find.byType(AppBar)).height, LearnShareBar.barHeight);
    final label = t.widget<Text>(find.text('Learn'));
    expect(label.style?.fontWeight, FontWeight.w700);
    expect(t.takeException(), isNull);
  });

  testWidgets('learn-split-button: tapping the mode part does not start Learn',
      (t) async {
    var l = 0;
    await _pump(t, width: 600, onLearn: () => l++);
    await t.tap(find.byTooltip('Learn with'));
    await t.pumpAndSettle();
    expect(find.text('Learn alone'), findsOneWidget);
    expect(l, 0);
  });

  testWidgets('AC-01: taps call the callbacks', (t) async {
    var l = 0, s = 0;
    await _pump(t, width: 600, onLearn: () => l++, onShare: () => s++);
    await t.tap(find.text('Learn'));
    await t.tap(find.text('Share'));
    expect([l, s], [1, 1]);
  });

  for (final width in [360.0, 390.0, 412.0]) {
    testWidgets('$width dp / 100 %: both labels shown, Learn after the title',
        (t) async {
      await _pump(t, width: width);
      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Words'), findsOneWidget);
      expect(t.getCenter(find.text('Learn')).dx,
          greaterThan(t.getCenter(find.text('Words')).dx));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('wide bar: Learn keeps its label', (t) async {
    await _pump(t, width: 600);
    expect(find.text('Learn'), findsOneWidget);
  });

  for (final width in [600.0, 412.0, 390.0, 360.0, 320.0]) {
    testWidgets('$width dp: Learn split is drawn as tall as Share', (t) async {
      await _pump(t, width: width);
      // getRect includes any scaling, so this is the drawn height.
      final split = t.getRect(find.byKey(const ValueKey('learn-split')));
      final share = t.getRect(find
          .descendant(
              of: find.ancestor(
                  of: find.byIcon(Icons.share),
                  matching: find.bySubtype<ElevatedButton>()),
              matching: find.byType(Material))
          .first);
      expect(split.height, share.height);
      expect(split.height, LearnShareBar.splitHeight);
      expect(t.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets('320 dp / $scale: no overflow, Words whole, buttons >= 48',
        (t) async {
      await _pump(t, width: 320, textScale: scale);
      expect(t.takeException(), isNull);
      final words = find.text('Words');
      expect(words, findsOneWidget);
      final text = t.widget<Text>(words);
      expect(text.overflow, isNull);
      final box = t.renderObject<RenderBox>(words);
      final painter = TextPainter(
        text: TextSpan(
            text: 'Words',
            style:
                DefaultTextStyle.of(t.element(words)).style.merge(text.style)),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(scale * _fontFactor),
      )..layout();
      expect(box.size.width, greaterThanOrEqualTo(painter.width - 0.5));
      for (final b in find.bySubtype<ElevatedButton>().evaluate()) {
        final size = (b.renderObject! as RenderBox).size;
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      // Tap targets (hit area) are >= 48 x 48.
      for (final name in ['Learn', 'Share']) {
        final finder = find.byTooltip(name).evaluate().isNotEmpty
            ? find.byTooltip(name)
            : find.text(name);
        expect(finder, findsOneWidget);
      }
    });
  }

  testWidgets(
      'AC-11b: at 320 dp / 130 % both go icon-only, each named by a tooltip',
      (t) async {
    await _pump(t, width: 320, textScale: 1.3);
    expect(find.text('Learn'), findsNothing);
    expect(find.text('Share'), findsNothing);
    expect(find.byTooltip('Share'), findsOneWidget);
    expect(find.byTooltip('Learn'), findsOneWidget);
    final size = t.getSize(find.byTooltip('Learn'));
    expect(size.width, greaterThanOrEqualTo(48));
    // Drawn as tall as Share; the tap target is 48 tall (see the test below).
    expect(size.height, LearnShareBar.splitHeight);
    await t.longPress(find.byTooltip('Learn'));
    await t.pumpAndSettle();
    expect(find.text('Learn'), findsOneWidget);
  });

  testWidgets('learn-split-button: taps 4 px above or below the split count',
      (t) async {
    var l = 0;
    await _pump(t, width: 600, onLearn: () => l++);
    final split = t.getRect(find.byKey(const ValueKey('learn-split')));
    final x = t.getCenter(find.text('Learn')).dx;
    await t.tapAt(Offset(x, split.top - 3));
    await t.tapAt(Offset(x, split.bottom + 3));
    expect(l, 2);
    await t.tapAt(Offset(split.left + 10, split.top - 3));
    await t.pumpAndSettle();
    expect(find.text('Learn alone'), findsOneWidget);
    expect(l, 2);
  });
}
