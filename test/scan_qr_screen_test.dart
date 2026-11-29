@Tags(['smoke'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_vocabulary_app/core/clone/pending_scan.dart';
import 'package:flutter_vocabulary_app/features/app_menu/app_drawer.dart';
import 'package:flutter_vocabulary_app/features/clone/scan_qr_screen.dart';
import 'package:flutter_vocabulary_app/router/routes.dart';

/// Scan QR code (clone-shared-collection T15, SCR-04, SCR-05): the scanner
/// page with a fake camera, and the menu item that opens it.
void main() {
  late void Function(String) feed;
  late VoidCallback deny;
  var settingsOpened = 0;

  Widget fakeCamera(BuildContext context, ValueChanged<String> onCode,
      VoidCallback onDenied) {
    feed = onCode;
    deny = onDenied;
    return const SizedBox(key: Key('fake-camera'), height: 100);
  }

  setUp(() => settingsOpened = 0);

  Future<ProviderContainer> openScanner(WidgetTester tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/scan'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/scan',
        builder: (_, __) => ScanQrScreen(
          cameraBuilder: fakeCamera,
          openSettings: () async {
            settingsOpened++;
            return true;
          },
        ),
      ),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('default: title, camera and hint', (tester) async {
    await openScanner(tester);
    expect(find.text('Scan QR code'), findsOneWidget);
    expect(find.byKey(const Key('fake-camera')), findsOneWidget);
    expect(find.text("Point the camera at a shared page's QR code"),
        findsOneWidget);
  });

  testWidgets('a shared link sets the pending id and closes the page',
      (tester) async {
    final container = await openScanner(tester);
    feed('vocabapp://open/s/abc-123');
    await tester.pumpAndSettle();
    expect(container.read(pendingScanProvider), 'abc-123');
    expect(find.byType(ScanQrScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a foreign code shows the banner, keeps the page, adds nothing; '
      'the next scan clears it', (tester) async {
    final container = await openScanner(tester);
    feed('https://example.com/other');
    await tester.pump();
    expect(find.text('This QR code is not a shared word list'), findsOneWidget);
    expect(find.byType(ScanQrScreen), findsOneWidget);
    expect(container.read(pendingScanProvider), isNull);

    feed('vocabapp://open/s/ok1');
    await tester.pumpAndSettle();
    expect(find.text('This QR code is not a shared word list'), findsNothing);
    expect(container.read(pendingScanProvider), 'ok1');
  });

  testWidgets('a refused camera shows the message and Open settings',
      (tester) async {
    await openScanner(tester);
    deny();
    await tester.pump();
    expect(find.byKey(const Key('fake-camera')), findsNothing);
    expect(find.byIcon(Icons.no_photography_outlined), findsOneWidget);
    expect(find.text("Scanning needs the camera. Allow it in the phone's settings."),
        findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pump();
    expect(settingsOpened, 1);
  });

  testWidgets('the drawer item opens ScanQrRoute', (tester) async {
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(
            drawer: AppDrawer(current: AppMenuItem.words), body: SizedBox()),
      ),
      $scanQrRoute,
    ]);
    await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)));
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('Scan QR code'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    await tester.tap(find.text('Scan QR code'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanQrScreen), findsOneWidget);
  });
}
