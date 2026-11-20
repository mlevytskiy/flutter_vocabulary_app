import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flutter_vocabulary_app/core/models/definition_result.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_publish_service.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/dictionary_service.dart';
import 'package:flutter_vocabulary_app/core/services/photo_upload_service.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/core/words/context_backfill.dart';
import 'package:flutter_vocabulary_app/core/words/word_origin_rules.dart';
import 'package:flutter_vocabulary_app/features/collections/collection_pictures.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_notifier.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/flow_stories.dart';
import 'package:flutter_vocabulary_app/features/notes/notes_screen.dart';
import 'package:flutter_vocabulary_app/features/words/photo_panel/photos_with_words.dart';
import 'package:flutter_vocabulary_app/features/words/photo_panel/source_tile.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/words_table/include_photos.dart';

import 'photo_preview_test.dart' show MapSourcePhotoStore, kPng;
import 'seed_collections.dart';

/// words-from-link L4 (AC-12, AC-14, AC-16, ADR-0006): a web page is a new
/// kind of source with no picture; its tile opens the page in the browser;
/// it is never published, uploaded or counted as a photo.
const _url = 'https://www.example.org/articles/tides?utm_source=x';

SessionSource linkSource(
        {String id = 'link-1', String name = 'How tides work'}) =>
    SessionSource()
      ..id = id
      ..kind = SourceKind.link
      ..name = name
      ..url = _url
      ..takenAt = DateTime(2026, 11, 20, 10);

class _FakeWords extends WordsNotifier {
  _FakeWords(this.collection);
  final WordCollection collection;

  @override
  Future<WordCollection> build() async => collection;
}

class _FakeDictionary extends DictionaryService {
  final List<String> asked = [];

  @override
  Future<DefinitionResult> define(String word) async {
    asked.add(word);
    return DefinitionResult.found(
        ['definition: the $word meaning\nexample: The $word in use.']);
  }
}

void main() {
  test(
      'SourceKind.link is appended after pdf (stored by ordinal); '
      'SourceType.link is appended (stored by name)', () {
    expect(SourceKind.values.map((k) => k.name),
        ['photo', 'set', 'subtitles', 'pdf', 'link']);
    expect(SourceKind.link.index, 4);
    expect(SourceType.values.map((t) => t.name),
        ['manuallyEntered', 'movie', 'image', 'set', 'pdf', 'link']);
    final back = SessionSource.fromJson(linkSource().toJson());
    expect([back.kind, back.url], [SourceKind.link, _url]);
  });

  group('the web-page tile (SCR-06)', () {
    Future<void> pumpTile(WidgetTester tester,
        {bool mini = false, int? count}) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sourcePhotoStoreProvider.overrideWithValue(MapSourcePhotoStore({}))
        ],
        child: MaterialApp(
          home: Center(
            child: SizedBox(
                width: 96,
                height: 96,
                child: SourceTile(
                    source: linkSource(), mini: mini, wordCount: count)),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('the link badge and "N words" over its name, no picture',
        (tester) async {
      await pumpTile(tester, count: 5);
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.link), findsOneWidget);
      expect(find.text('5 words'), findsOneWidget);
      final count = tester.getRect(find.text('5 words'));
      final name = tester.getRect(find.byKey(const Key('source-tile-name')));
      expect(name.top, greaterThan(count.bottom - 0.5),
          reason: 'the count is over the name');
      expect(find.text('How tides work'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mini: the link icon only', (tester) async {
      await pumpTile(tester, mini: true);
      expect(find.byIcon(Icons.link), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const Key('source-tile-name')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    test('a screen reader names it', () {
      expect(SourceTile.semanticsLabel(linkSource()), 'Web page How tides work');
    });
  });

  test('the photo panel lists web-page sources', () {
    expect(panelSourceKinds, contains(SourceKind.link));
    expect(
        panelSourceKinds,
        containsAll({
          SourceKind.photo,
          SourceKind.set,
          SourceKind.subtitles,
          SourceKind.pdf
        }));
  });

  group('Collections badge', () {
    test('a web-page source gives the link badge, after the others', () {
      expect(
          badgesOf([
            linkSource(),
            SessionSource()..kind = SourceKind.pdf,
            SessionSource()..kind = SourceKind.set,
          ]),
          [SourceBadge.quizlet, SourceBadge.pdf, SourceBadge.link]);
    });

    testWidgets('the link badge draws Icons.link in a 16x16 frame',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
          home: Center(child: SourceBadgePicture(SourceBadge.link))));
      expect(find.byIcon(Icons.link), findsOneWidget);
      expect(
          tester.getSize(find.byType(SourceBadgePicture)), const Size(16, 16));
    });
  });

  test('originForRow gives a web-page row SourceType.link and the page name',
      () {
    final row = WordPair(word: 'tide', translation: 'приплив', sourceId: 'link-1');
    final origin = originForRow(row, [linkSource()]);
    expect(origin.typeOfSource, SourceType.link);
    expect(origin.movieName, 'How tides work');
    expect(WordOrigin.fromJson(origin.toJson()).typeOfSource, SourceType.link);
  });

  test('a flow story calls a web-page word "a web page"', () {
    final row = WordPair(word: 'tide', translation: 'приплив')
      ..origin = (WordOrigin()..typeOfSource = SourceType.link);
    expect(storyExtras([row]).single['source'], 'a web page');
  });

  test(
      'AC-12: publishing never declares a web-page source; '
      'neither its link nor its name is sent', () async {
    final requests = <http.Request>[];
    final service = CollectionPublishService(client: MockClient((r) async {
      requests.add(r);
      return http.Response(
          jsonEncode({'id': 'sess-1', 'url': 'https://example.test/s/sess-1'}),
          200,
          headers: {'content-type': 'application/json'});
    }));
    expect(publishedSourceKinds, isNot(contains(SourceKind.link)));
    final published = await service.publish([
      WordPair(word: 'tide', translation: 'приплив', sourceId: 'link-1'),
      WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p1'),
    ], sources: [
      linkSource(),
      SessionSource()
        ..id = 'p1'
        ..fileName = 'p1.jpg'
        ..takenAt = DateTime(2026, 1, 1),
    ]);
    final raw = utf8.decode(requests.single.bodyBytes);
    final body = jsonDecode(raw) as Map;
    expect((body['sources'] as List).map((s) => s['id']), ['p1']);
    expect((body['entries'] as List).first,
        {'word': 'tide', 'translation': 'приплив'});
    expect(published.declaredSources.map((s) => s.id), ['p1']);
    expect(raw, isNot(contains('How tides work')));
    expect(raw, isNot(contains('example.org')));
  });

  test('photo uploads skip a web-page source', () async {
    final tmp = await Directory.systemTemp.createTemp('link_kind_upload');
    addTearDown(() => tmp.delete(recursive: true));
    final store = SourcePhotoStore(directory: tmp.path);
    final kept = (await store.keep(Uint8List.fromList([1, 2])))!
      ..kind = SourceKind.link;
    final requests = <http.Request>[];
    final service = PhotoUploadService(
      client: MockClient((r) async {
        requests.add(r);
        return http.Response('{}', 200);
      }),
      store: store,
      sleep: (_) async {},
    );
    service.enqueue('sess-1', [kept]);
    await service.idle;
    expect(requests, isEmpty);
  });

  test('"Include photos" does not count a web page', () {
    expect(
        linkedPhotos([linkSource(), SessionSource()..kind = SourceKind.photo])
            .length,
        1);
  });

  group('AC-14: the Notes page', () {
    late List<Uri> opened;
    late List<String?> pdfs;

    Future<void> pumpNotes(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.7;
      addTearDown(tester.view.reset);
      opened = [];
      pdfs = [];
      final collection = WordCollection.create()
        ..sources = [linkSource()]
        ..words = [
          WordPair(
              word: 'tide',
              translation: 'приплив',
              sourceId: 'link-1',
              rowId: 'r1'),
        ];
      final container = ProviderContainer(overrides: [
        wordsProvider.overrideWith(() => _FakeWords(collection)),
        collectionStoreProvider
            .overrideWith((ref) => Completer<CollectionStore>().future),
        sourcePhotoStoreProvider
            .overrideWithValue(MapSourcePhotoStore({'p1': kPng})),
      ]);
      addTearDown(container.dispose);
      await tester.runAsync(() => container.read(wordsProvider.future));
      final router = GoRouter(initialLocation: '/words', routes: [
        GoRoute(
          path: '/words',
          builder: (_, __) => NotesScreen(
            selectedId: 'link-1',
            openPdf: (context, {required name, fileUrl}) async =>
                pdfs.add(fileUrl),
            openLink: (url) async => opened.add(url),
          ),
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('tapping a web-page source opens its link', (tester) async {
      await pumpNotes(tester);
      expect(
          find.descendant(
              of: find.byKey(NotesScreen.pictureKey('link-1')),
              matching: find.byIcon(Icons.link)),
          findsOneWidget);
      await tester.tap(find.byKey(NotesScreen.pictureKey('link-1')));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(_url)]);
      expect(pdfs, isEmpty);
    });

    test('the default opener launches the link in the browser app', () async {
      final calls = <(Uri, LaunchMode)>[];
      await openLinkInBrowser(Uri.parse(_url),
          launch: (url, {mode = LaunchMode.platformDefault}) async {
        calls.add((url, mode));
        return true;
      });
      expect(calls, [(Uri.parse(_url), LaunchMode.externalApplication)]);
    });

    test('the default opener never throws', () async {
      await openLinkInBrowser(Uri.parse(_url),
          launch: (url, {mode = LaunchMode.platformDefault}) async =>
              throw Exception('no browser'));
    });
  });

  group('context backfill', () {
    setUpAll(() async {
      final saved = HttpOverrides.current;
      HttpOverrides.global = null;
      try {
        await Isar.initializeIsarCore(download: true);
      } finally {
        HttpOverrides.global = saved;
      }
    });

    test(
        'a web-page row with no sentence falls back to the dictionary, '
        'as a PDF row does', () async {
      SharedPreferences.setMockInitialValues({});
      final dir = Directory.systemTemp.createTempSync('link_backfill_test');
      final store = await CollectionStore.open(directory: dir.path);
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final dictionary = _FakeDictionary();
      WordPair row(String id, String word, String definition) =>
          WordPair(word: word, translation: '$word-uk', definition: definition)
            ..rowId = id
            ..sourceId = 'link-1'
            ..origin = (WordOrigin()..typeOfSource = SourceType.link);
      final c = WordCollection.create()
        ..words = [
          row('a', 'tide', 'definition: the tide meaning\nexample: x'),
          row('b', 'shore', ''),
        ]
        ..sources = [linkSource()]
        ..lastLocalModifiedAt = DateTime(2026, 10, 1);
      await seedCollection(store, c);
      var clock = DateTime(2026, 10, 30, 9);
      await ContextBackfill(
        store: () async => store,
        dictionary: dictionary,
        now: () => clock,
        sleep: (d) async => clock = clock.add(d),
      ).run();
      final words = (await store.byId(c.collectionId))!.words;
      final a = words.firstWhere((w) => w.rowId == 'a');
      expect(a.context, 'The tide in use.');
      expect(a.contextKind, ContextKind.source);
      final b = words.firstWhere((w) => w.rowId == 'b');
      expect([b.context, b.contextTried], ['', true]);
      expect(dictionary.asked, ['tide']);
    });
  });
}
