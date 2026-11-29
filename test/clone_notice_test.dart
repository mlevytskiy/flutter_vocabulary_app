import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/clone/app_notice_host.dart';
import 'package:flutter_vocabulary_app/core/clone/clone_merge.dart';
import 'package:flutter_vocabulary_app/core/clone/original_page_watcher.dart';

/// clone-shared-collection T18 (SCR-11): the change snackbar and the
/// page-gone notice on any screen; both wait while a learning session is open.
void main() {
  late StreamController<PageNotice> notices;
  late ValueNotifier<String> location;
  late List<String> opened;
  final navKey = GlobalKey<NavigatorState>();

  setUp(() {
    notices = StreamController<PageNotice>.broadcast();
    location = ValueNotifier('/words');
    opened = [];
  });

  tearDown(() => notices.close());

  Future<void> pump(WidgetTester t) async {
    await t.pumpWidget(ProviderScope(
      child: MaterialApp(
        navigatorKey: navKey,
        home: const Scaffold(body: Text('home')),
        builder: (context, child) => AppNoticeHost(
          navigatorKey: navKey,
          routeChanges: location,
          location: () => location.value,
          notices: notices.stream,
          onOpenChanges: opened.add,
          child: child!,
        ),
      ),
    ));
    await t.pump();
  }

  Future<void> send(WidgetTester t, PageNotice n) async {
    notices.add(n);
    await t.pump();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  PageNotice changes(int a, int c, int d, int det, [String id = 'c1']) =>
      PageChangesNotice(id, ChangeCounts(a, c, d, det));

  testWidgets('the counts text leaves out zero counts', (t) async {
    await pump(t);
    final cases = {
      changes(2, 1, 1, 0): '2 added · 1 changed · 1 deleted',
      changes(2, 1, 1, 1): '2 added · 1 changed · 1 deleted · details changed',
      changes(0, 3, 0, 0): '3 changed',
      changes(0, 0, 0, 1): 'Details changed',
      changes(0, 0, 2, 1): '2 deleted · details changed',
    };
    for (final e in cases.entries) {
      await send(t, e.key);
      expect(find.text(e.value), findsOneWidget, reason: e.value);
      expect(find.text('Update'), findsOneWidget);
      ScaffoldMessenger.of(navKey.currentContext!).hideCurrentSnackBar();
      await t.pumpAndSettle();
    }
  });

  testWidgets('close dismisses it; a new change line brings it back',
      (t) async {
    await pump(t);
    await send(t, changes(1, 0, 0, 0));
    expect(find.text('1 added'), findsOneWidget);
    await t.pump(const Duration(seconds: 30));
    expect(find.text('1 added'), findsOneWidget, reason: 'no time-out');
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    expect(find.text('1 added'), findsNothing);
    await t.pump(const Duration(seconds: 20));
    expect(find.textContaining('added'), findsNothing);
    await send(t, changes(2, 0, 0, 0));
    expect(find.text('2 added'), findsOneWidget);
  });

  testWidgets('Update opens the Update list of that collection', (t) async {
    await pump(t);
    await send(t, changes(1, 0, 0, 0, 'abc'));
    await t.tap(find.text('Update'));
    await t.pumpAndSettle();
    expect(opened, ['abc']);
  });

  testWidgets('gone shows once, with no action', (t) async {
    await pump(t);
    await send(t, const PageGoneNotice('c1'));
    expect(find.text('The original page is gone. Your copy stays.'),
        findsOneWidget);
    expect(find.text('Update'), findsNothing);
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    expect(find.text('The original page is gone. Your copy stays.'),
        findsNothing);
    await send(t, const PageGoneNotice('c1'));
    expect(find.text('The original page is gone. Your copy stays.'),
        findsNothing);
  });

  testWidgets('a notice during a learning session shows after it',
      (t) async {
    location.value = '/learn/session';
    await pump(t);
    await send(t, changes(1, 0, 0, 0));
    await send(t, const PageGoneNotice('c1'));
    expect(find.textContaining('added'), findsNothing);
    expect(find.textContaining('gone'), findsNothing);
    location.value = '/learn';
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('1 added'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    expect(find.text('The original page is gone. Your copy stays.'),
        findsOneWidget);
  });
}
