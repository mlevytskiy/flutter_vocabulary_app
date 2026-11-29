import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/clone/app_notice_host.dart';
import 'package:flutter_vocabulary_app/core/clone/pending_scan.dart';
import 'package:flutter_vocabulary_app/core/clone/shared_page_client.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';

/// clone-shared-collection T16 (SCR-06, SCR-07): a pending scan reads its
/// page, then opens the "already have it" sheet or hands on to "Add".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final saved = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = saved;
    }
  });

  late Directory dir;
  late CollectionStore store;
  late ProviderContainer container;
  late int reads;
  late http.Response Function() answer;
  late ValueNotifier<String> location;
  late List<String> added;
  final navKey = GlobalKey<NavigatorState>();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('open_shared_list_test');
    store = await CollectionStore.open(directory: dir.path);
    reads = 0;
    location = ValueNotifier('/words');
    added = [];
    answer = () => http.Response(
        jsonEncode({'full': true, 'rev': 5, 'title': 'Phrasal verbs', 'rows': []}),
        200);
    container = ProviderContainer(overrides: [
      collectionStoreProvider.overrideWith((ref) async => store),
      sharedPageClientProvider.overrideWith((ref) => SharedPageClient(
            baseUrl: 'https://w.test',
            client: MockClient((r) async {
              reads++;
              return answer();
            }),
          )),
    ]);
  });

  tearDown(() async {
    container.dispose();
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> pump(WidgetTester t) async {
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        navigatorKey: navKey,
        home: const Scaffold(body: Text('home')),
        builder: (context, child) => AppNoticeHost(
          navigatorKey: navKey,
          routeChanges: location,
          location: () => location.value,
          onAddCopy: (context, pageId, page) => added.add(pageId),
          notices: const Stream.empty(),
          child: child!,
        ),
      ),
    ));
    await t.pump();
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> scan(WidgetTester t, [String id = 'page-1']) async {
    container.read(pendingScanProvider.notifier).set(id);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<WordCollection> made(
      {String name = 'Phrasal verbs',
      String? original,
      String? published,
      bool binned = false,
      DateTime? modified}) async {
    final c = await store.create(name: name, keep: true);
    await store.update(c.collectionId, (x) {
      x.originalPageId = original;
      x.publishedId = published;
    });
    if (modified != null) {
      await store.update(c.collectionId, (x) => x.lastLocalModifiedAt = modified);
    }
    if (binned) await store.bin(c.collectionId);
    return (await store.byId(c.collectionId))!;
  }

  testWidgets('gone shows its dialog, adds nothing, and clears the scan',
      (t) async {
    answer = () => http.Response(jsonEncode({'code': 'gone'}), 404);
    await pump(t);
    await scan(t);
    expect(find.text('This word list is gone'), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(find.text('This word list is gone'), findsNothing);
    expect(added, isEmpty);
    expect(container.read(pendingScanProvider), isNull);
  });

  testWidgets('offline shows its dialog; Try again reads again', (t) async {
    answer = () => http.Response('x', 503);
    await pump(t);
    await scan(t);
    expect(find.text("Can't reach the shared page — check the internet"),
        findsOneWidget);
    expect(reads, 1);
    answer = () => http.Response(
        jsonEncode({'full': true, 'rev': 5, 'title': 'T', 'rows': []}), 200);
    await t.tap(find.text('Try again'));
    await t.pump();
    await settle(t);
    expect(reads, 2);
    expect(added, ['page-1']);
  });

  testWidgets('no match hands on to Add', (t) async {
    await pump(t);
    await scan(t);
    await settle(t);
    expect(added, ['page-1']);
    expect(find.text('Already in your collections'), findsNothing);
  });

  testWidgets('a clone match shows the sheet; Open it picks the newest copy',
      (t) async {
    late WordCollection newest;
    await t.runAsync(() async {
      await made(name: 'Old', original: 'page-1', modified: DateTime(2026, 1, 1));
      newest = await made(
          name: 'New', original: 'page-1', modified: DateTime(2026, 6, 1));
    });
    await pump(t);
    await scan(t);
    await settle(t);
    expect(find.text('Already in your collections'), findsOneWidget);
    expect(find.textContaining('New'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Open it'));
    await settle(t);
    final current = await t.runAsync(() => store.currentCollectionId());
    expect(current, newest.collectionId);
    expect(added, isEmpty);
  });

  testWidgets('an own match says so; Add another copy hands on', (t) async {
    await t.runAsync(() async => made(published: 'page-1'));
    await pump(t);
    await scan(t);
    await settle(t);
    expect(find.text('This is your own collection'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Add another copy'));
    await settle(t);
    expect(added, ['page-1']);
  });

  testWidgets('a binned own collection does not count', (t) async {
    await t.runAsync(() async => made(published: 'page-1', binned: true));
    await pump(t);
    await scan(t);
    await settle(t);
    expect(find.text('This is your own collection'), findsNothing);
    expect(added, ['page-1']);
  });

  testWidgets('a scan during a learning session waits until it is left',
      (t) async {
    location.value = '/learn/session?split=true';
    answer = () => http.Response(jsonEncode({'code': 'gone'}), 404);
    await pump(t);
    await scan(t);
    expect(reads, 0);
    expect(find.text('This word list is gone'), findsNothing);
    expect(container.read(pendingScanProvider), 'page-1');
    location.value = '/words';
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(reads, 1);
    expect(find.text('This word list is gone'), findsOneWidget);
  });
}
