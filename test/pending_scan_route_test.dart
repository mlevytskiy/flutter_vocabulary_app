import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_vocabulary_app/core/clone/pending_scan.dart';
import 'package:flutter_vocabulary_app/router/routes.dart';

/// A link or a scan hands a page id to [pendingScanProvider]
/// (clone-shared-collection T14, ADR-0005).
void main() {
  late ProviderContainer container;
  late String earlier;

  GoRouter build(String initial) {
    final router = GoRouter(
      initialLocation: initial,
      redirect: (c, s) => pendingScanLinkRedirect(s.uri),
      routes: [
        GoRoute(path: '/', builder: (c, s) => const Text('collections')),
        GoRoute(path: '/words', builder: (c, s) => const Text('words')),
        $pendingScanRoute,
      ],
    );
    addTearDown(router.dispose);
    return router;
  }

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    earlier = '/';
    pendingScanSink = (id) => container.read(pendingScanProvider.notifier).set(id);
    pendingScanEarlier = () => earlier;
  });

  Future<void> open(WidgetTester t, GoRouter r) async {
    await t.pumpWidget(MaterialApp.router(routerConfig: r));
    await t.pumpAndSettle();
  }

  testWidgets('/s/<id> sets the id and lands on the earlier screen', (t) async {
    earlier = '/words';
    final r = build('/s/abc-123');
    await open(t, r);
    expect(container.read(pendingScanProvider), 'abc-123');
    expect(find.text('words'), findsOneWidget);
  });

  testWidgets('vocabapp://open/s/<id> sets the id', (t) async {
    final r = build('/');
    await open(t, r);
    r.go('vocabapp://open/s/xyz9');
    await t.pumpAndSettle();
    expect(container.read(pendingScanProvider), 'xyz9');
    expect(find.text('collections'), findsOneWidget);
  });

  testWidgets('a bad id sets nothing', (t) async {
    final r = build('/s/bad%20id!');
    await open(t, r);
    expect(container.read(pendingScanProvider), isNull);
    expect(find.text('collections'), findsOneWidget);
  });

  test('another path or host sets nothing', () {
    expect(pendingScanLinkRedirect(Uri.parse('vocabapp://open/x/abc')), isNull);
    expect(pendingScanLinkRedirect(Uri.parse('vocabapp://other/s/abc')), isNull);
    expect(pendingScanLinkRedirect(Uri.parse('/words')), isNull);
    expect(container.read(pendingScanProvider), isNull);
  });

  test('the cold start lands on Words', () {
    pendingScanEarlier = defaultPendingScanEarlier;
    expect(pendingScanEarlier(), const WordsRoute().location);
  });

  test('the app router has the /s/:id route', () {
    String? found;
    void walk(List<RouteBase> rs) {
      for (final r in rs) {
        if (r is GoRoute && r.path == '/s/:id') found = r.path;
        walk(r.routes);
      }
    }

    walk($appRoutes);
    expect(found, '/s/:id');
  });
}
