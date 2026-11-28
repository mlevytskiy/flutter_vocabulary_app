import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_vocabulary_app/router/routes.dart';

/// The Learn screens open on the root navigator (owner 2026-11-28): pushed
/// from a progress page (outside the menu shell) into the Words branch,
/// they broke the page stack, and Back showed a black screen.
void main() {
  const learnPaths = {
    'learn', 'soon', 'story', 'exercise', 'dialogue', //
    'flow', 'session', 'talk', 'gap-read', 'results', 'learn-settings',
  };

  test('every Learn route opens on the root navigator', () {
    final found = <String, GlobalKey<NavigatorState>?>{};
    void walk(List<RouteBase> routes) {
      for (final r in routes) {
        if (r is GoRoute && learnPaths.contains(r.path)) found[r.path] = r.parentNavigatorKey;
        walk(r.routes);
      }
    }

    walk($appRoutes);
    expect(found.keys.toSet(), learnPaths);
    for (final e in found.entries) {
      expect(e.value, same(rootNavigatorKey), reason: e.key);
    }
  });

  testWidgets('a shell-branch route on the root navigator, pushed from a page outside the shell, pops back to it',
      (tester) async {
    final root = GlobalKey<NavigatorState>();
    Widget page(String name) => Builder(
          builder: (c) => Scaffold(
            appBar: AppBar(title: Text(name)),
            body: TextButton(onPressed: () => c.push('/words/flow'), child: const Text('learn')),
          ),
        );
    final router = GoRouter(navigatorKey: root, initialLocation: '/menu', routes: [
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => shell,
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/words', builder: (c, s) => page('words'), routes: [
              GoRoute(parentNavigatorKey: root, path: 'flow', builder: (c, s) => page('flow')),
            ]),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/menu', builder: (c, s) => page('menu'))]),
        ],
      ),
      GoRoute(path: '/progress', builder: (c, s) => page('progress')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/progress');
    await tester.pumpAndSettle();
    await tester.tap(find.text('learn').hitTestable());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('flow').hitTestable(), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('progress').hitTestable(), findsOneWidget);
  });
}
