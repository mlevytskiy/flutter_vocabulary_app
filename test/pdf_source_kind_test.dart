import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_publish_service.dart';
import 'package:flutter_vocabulary_app/core/services/photo_upload_service.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/core/words/word_origin_rules.dart';
import 'package:flutter_vocabulary_app/features/collections/collection_pictures.dart';
import 'package:flutter_vocabulary_app/features/collections/collections_notifier.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/flow_stories.dart';
import 'package:flutter_vocabulary_app/features/words/photo_panel/photos_with_words.dart';
import 'package:flutter_vocabulary_app/features/words/photo_panel/source_tile.dart';
import 'package:flutter_vocabulary_app/features/words_table/include_photos.dart';

import 'photo_preview_test.dart' show MapSourcePhotoStore, kPng;

/// words-from-pdf T8 (AC-22, AC-23, ADR-0007): a PDF is a new kind of source
/// whose picture is its kept first-page JPEG; it is never published.
SessionSource pdfSource({String id = 'pdf-1', String name = 'Biology notes'}) =>
    SessionSource()
      ..id = id
      ..fileName = '$id.jpg'
      ..kind = SourceKind.pdf
      ..name = name;

void main() {
  test(
      'SourceKind.pdf is appended last (stored by ordinal); SourceType.pdf exists',
      () {
    // words-from-link L4 appends link after pdf.
    expect(SourceKind.values.map((k) => k.name),
        ['photo', 'set', 'subtitles', 'pdf', 'link']);
    expect(SourceKind.pdf.index, 3);
    expect(SourceType.values, contains(SourceType.pdf));
    expect(SessionSource.fromJson(pdfSource().toJson()).kind, SourceKind.pdf);
  });

  group('the PDF tile (SCR-06)', () {
    Future<MapSourcePhotoStore> pumpTile(WidgetTester tester,
        {bool mini = false, int? count}) async {
      final store = MapSourcePhotoStore({'pdf-1': kPng});
      await tester.pumpWidget(ProviderScope(
        overrides: [sourcePhotoStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          home: Center(
            child: SizedBox(
                width: 96,
                height: 96,
                child: SourceTile(
                    source: pdfSource(), mini: mini, wordCount: count)),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump();
      return store;
    }

    testWidgets(
        'its first page as the picture, the PDF badge and "N words" over its name',
        (tester) async {
      final store = await pumpTile(tester, count: 7);
      expect(store.reads, contains('pdf-1'));
      final images = tester.widgetList<Image>(find.byType(Image));
      expect(
          images.any((i) =>
              i.image is MemoryImage ||
              (i.image is ResizeImage &&
                  (i.image as ResizeImage).imageProvider is MemoryImage)),
          isTrue);
      expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);
      expect(find.text('7 words'), findsOneWidget);
      final count = tester.getRect(find.text('7 words'));
      final name = tester.getRect(find.byKey(const Key('source-tile-name')));
      expect(name.top, greaterThan(count.bottom - 0.5),
          reason: 'the count is over the name');
      expect(find.text('Biology notes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mini: the picture only, no overflow', (tester) async {
      await pumpTile(tester, mini: true);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('a screen reader names it', () {
      expect(SourceTile.semanticsLabel(pdfSource()), 'PDF Biology notes');
    });
  });

  test('the photo panel lists PDF sources; a PDF is not a photo', () {
    expect(panelSourceKinds, contains(SourceKind.pdf));
    expect(panelSourceKinds,
        containsAll({SourceKind.photo, SourceKind.set, SourceKind.subtitles}));
  });

  group('Collections badge', () {
    test('a PDF source gives the pdf badge, after the others', () {
      expect(
          badgesOf([
            pdfSource(),
            SessionSource()..kind = SourceKind.photo,
            SessionSource()..kind = SourceKind.set,
          ]),
          [SourceBadge.quizlet, SourceBadge.image, SourceBadge.pdf]);
    });

    testWidgets('the pdf badge draws picture_as_pdf', (tester) async {
      await tester.pumpWidget(const MaterialApp(
          home: Center(child: SourceBadgePicture(SourceBadge.pdf))));
      expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);
      expect(
          tester.getSize(find.byType(SourceBadgePicture)), const Size(16, 16));
    });
  });

  test('originForRow gives a PDF row SourceType.pdf', () {
    final row =
        WordPair(word: 'osmosis', translation: 'осмос', sourceId: 'pdf-1');
    final origin = originForRow(row, [pdfSource()]);
    expect(origin.typeOfSource, SourceType.pdf);
    final restored = WordOrigin.fromJson(origin.toJson());
    expect(restored.typeOfSource, SourceType.pdf);
  });

  test('a flow story calls a PDF word "a PDF"', () {
    final row = WordPair(word: 'osmosis', translation: 'осмос')
      ..origin = (WordOrigin()..typeOfSource = SourceType.pdf);
    expect(storyExtras([row]).single['source'], 'a PDF');
  });

  test('publishing never declares a PDF source; its rows go as ordinary words',
      () async {
    final requests = <http.Request>[];
    final service = CollectionPublishService(client: MockClient((r) async {
      requests.add(r);
      return http.Response(
          jsonEncode({'id': 'sess-1', 'url': 'https://example.test/s/sess-1'}),
          200,
          headers: {'content-type': 'application/json'});
    }));
    expect(publishedSourceKinds, isNot(contains(SourceKind.pdf)));
    final published = await service.publish([
      WordPair(word: 'osmosis', translation: 'осмос', sourceId: 'pdf-1'),
      WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p1'),
    ], sources: [
      pdfSource(),
      SessionSource()
        ..id = 'p1'
        ..fileName = 'p1.jpg'
        ..takenAt = DateTime(2026, 1, 1),
    ]);
    final body = jsonDecode(utf8.decode(requests.single.bodyBytes)) as Map;
    expect((body['sources'] as List).map((s) => s['id']), ['p1']);
    expect((body['entries'] as List).first,
        {'word': 'osmosis', 'translation': 'осмос'});
    expect(published.declaredSources.map((s) => s.id), ['p1']);
    expect(utf8.decode(requests.single.bodyBytes),
        isNot(contains('Biology notes')));
  });

  test('photo uploads skip a PDF picture', () async {
    final tmp = await Directory.systemTemp.createTemp('pdf_kind_upload');
    addTearDown(() => tmp.delete(recursive: true));
    final store = SourcePhotoStore(directory: tmp.path);
    final kept = (await store.keep(Uint8List.fromList([1, 2])))!
      ..kind = SourceKind.pdf;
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

  test('"Include photos" does not count a PDF', () {
    expect(
        linkedPhotos([pdfSource(), SessionSource()..kind = SourceKind.photo])
            .length,
        1);
  });
}
