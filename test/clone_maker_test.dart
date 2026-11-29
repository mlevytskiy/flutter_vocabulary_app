import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/clone/clone_maker.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/clone/shared_page_client.dart';
import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/core/services/story_picture_store.dart';
import 'package:flutter_vocabulary_app/core/services/story_run_store.dart';

/// clone-shared-collection T10: the snapshot becomes a collection with no
/// progress, filed in one transaction, and its pictures are fetched.

final _page = PageSnapshot.fromJson({
  'rev': 50,
  'title': 'Phrasal verbs',
  'description': 'From the film',
  'tags': {
    'origin': ['film'],
    'topic': ['verbs']
  },
  'detail': 'both',
  'rows': [
    {
      'rowId': 'r-1',
      'position': 0,
      'sourceId': 'photo-1',
      'word': 'get over',
      'translation': 'подолати',
      'definition': 'recover',
      'context': 'She got over it.',
      'contextForm': 'got over',
      'contextTranslation': 'Вона це подолала.',
      'origin': {'film': 'Test Film', 'season': 1, 'episode': 2, 'time': '00:12:34'},
    },
    {'rowId': 'r-2', 'position': 1, 'word': '  ', 'translation': 'x'},
    {'rowId': 'r-3', 'position': 2, 'word': 'give up', 'translation': 'здатися'},
  ],
  'sources': [
    {'id': 'photo-1', 'ord': 0, 'kind': 'photo', 'arrived': true},
    {'id': 'set-1', 'ord': 1, 'kind': 'set', 'name': 'My set', 'url': 'https://q.test/1', 'arrived': true},
  ],
  'dialogues': [
    {
      'id': 'd-1',
      'position': 0,
      'lines': ['She got over it.', 'Good.'],
      'picture': {'mediaType': 'image/png', 'rev': 3},
      'words': [
        {'rowId': 'r-1', 'word': 'get over'},
        {'rowId': 'r-2', 'word': ' '}
      ],
    },
  ],
});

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
  late SourcePhotoStore photos;
  late StoryPictureStore pictures;
  late StoryRunStore runs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('clone_maker_test');
    store = await CollectionStore.open(directory: dir.path);
    runs = await StoryRunStore.open(directory: dir.path);
    photos = SourcePhotoStore(directory: dir.path);
    pictures = StoryPictureStore(
        directory: dir.path, compress: (bytes, quality) async => bytes);
  });

  tearDown(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  CloneMaker maker(http.Response Function(http.Request) h) => CloneMaker(
        store: store,
        client: SharedPageClient(
            client: MockClient((r) async => h(r)), baseUrl: 'https://w.test'),
        photos: photos,
        pictures: pictures,
        runs: runs,
      );

  http.Response allArrive(http.Request r) =>
      http.Response.bytes(Uint8List.fromList([1, 2, 3]), 200);

  test('the clone holds every copied field in page order and no progress', () {
    final c = cloneFromSnapshot('page-1', _page);
    expect(c.name, 'Phrasal verbs');
    expect(c.description, 'From the film');
    expect(c.originTags, ['film']);
    expect(c.topicTags, ['verbs']);
    expect(c.words.map((w) => w.word), ['get over', 'give up']);
    expect(c.words.map((w) => w.rowId), ['r-1', 'r-3']);
    final w = c.words.first;
    expect(w.translation, 'подолати');
    expect(w.definition, 'recover');
    expect(w.sourceId, 'photo-1');
    expect(w.context, 'She got over it.');
    expect(w.wordContext.form, 'got over');
    expect(w.wordContext.translation, 'Вона це подолала.');
    expect(w.origin.typeOfSource, SourceType.movie);
    expect(w.origin.movieName, 'Test Film');
    expect(w.origin.season, 1);
    expect(w.origin.time, '00:12:34');
    expect(c.boxes, isEmpty);
    expect(c.results, isEmpty);
    expect(c.publishedId, isNull);
    expect(c.editToken, isNull);
    expect(c.originalPageId, 'page-1');
    expect(c.originalPageRev, 50);
    final state = OriginalPageState.tryParse(c.originalPageBase)!;
    expect(state.base.order, ['r-1', 'r-3']);
    expect(state.page.order, ['r-1', 'r-3']);
    expect(c.sources.map((s) => (s.id, s.kind, s.name, s.url)), [
      ('photo-1', SourceKind.photo, null, null),
      ('set-1', SourceKind.set, 'My set', 'https://q.test/1'),
    ]);
    expect(c.dialogues.single.id, 'd-1');
    expect(c.dialogues.single.lines, ['She got over it.', 'Good.']);
    expect(c.dialogues.single.wordRowIds, ['r-1']);
  });

  test('a page with no name is called Vocabulary', () {
    final c = cloneFromSnapshot('p', const PageSnapshot(rev: 1));
    expect(c.name, 'Vocabulary');
  });

  group('filing is one transaction and the clone becomes current', () {
    test('root', () async {
      final c = (await store.createClone(cloneFromSnapshot('p', _page)))!;
      final saved = (await store.byId(c.collectionId))!;
      expect(saved.folderId, isNull);
      expect(saved.words, hasLength(2));
      expect(await store.currentCollectionId(), c.collectionId);
    });

    test('a picked folder', () async {
      final f = (await store.createFolder(name: 'Films')).folder!;
      final c = (await store.createClone(cloneFromSnapshot('p', _page),
          folderId: f.folderId))!;
      expect((await store.byId(c.collectionId))!.folderId, f.folderId);
      expect(await store.currentCollectionId(), c.collectionId);
    });

    test('a new folder in the root', () async {
      final c = (await store.createClone(cloneFromSnapshot('p', _page),
          newFolderName: 'Shared'))!;
      final saved = (await store.byId(c.collectionId))!;
      final folders = await Isar.getInstance('vocab')!.collectionFolders
          .filter()
          .nameEqualTo('Shared')
          .findAll();
      expect(folders, hasLength(1));
      expect(folders.single.parentId, isNull);
      expect(saved.folderId, folders.single.folderId);
    });

    test('a blank new folder name or a missing folder stores nothing', () async {
      expect(
          await store.createClone(cloneFromSnapshot('p', _page),
              newFolderName: '  '),
          isNull);
      expect(
          await store.createClone(cloneFromSnapshot('p', _page),
              folderId: 'nope'),
          isNull);
      expect(await store.currentCollectionId(), isNull);
      expect(
          await Isar.getInstance('vocab')!.wordCollections.count(), 0);
    });
  });

  group('pictures', () {
    test('an arrived photo and scene picture are stored and linked', () async {
      final c = (await maker(allArrive).add('page-1', _page))!;
      final saved = (await store.byId(c.collectionId))!;
      final photo = saved.sources.firstWhere((s) => s.id == 'photo-1');
      expect(await photos.read(photo), [1, 2, 3]);
      final runId = saved.dialogues.single.scenePictureRunId!;
      final run = (await runs.byId(runId))!;
      final step = run.steps.single;
      expect(await pictures.read(runId, step.attempt), [1, 2, 3]);
      expect(OriginalPageState.tryParse(saved.originalPageBase)!.missingPictures,
          isEmpty);
    });

    test('a failed photo is listed as missing and has no file', () async {
      final c = (await maker((r) => r.url.path.contains('/sources/')
              ? http.Response('x', 404)
              : allArrive(r))
          .add('page-1', _page))!;
      final saved = (await store.byId(c.collectionId))!;
      final photo = saved.sources.firstWhere((s) => s.id == 'photo-1');
      expect(await photos.read(photo), isNull);
      expect(OriginalPageState.tryParse(saved.originalPageBase)!.missingPictures,
          [const MissingPicture('photo', 'photo-1')]);
      expect(saved.dialogues.single.scenePictureRunId, isNotNull);
    });

    test('a failed scene picture is listed as missing', () async {
      final c = (await maker((r) => r.url.path.contains('/dialogues/')
              ? http.Response('x', 500)
              : allArrive(r))
          .add('page-1', _page))!;
      final saved = (await store.byId(c.collectionId))!;
      expect(saved.dialogues.single.scenePictureRunId, isNull);
      expect(OriginalPageState.tryParse(saved.originalPageBase)!.missingPictures,
          [const MissingPicture('scene', 'd-1')]);
    });

    test('fetchMissing fetches the pictures that did not arrive (AC-27)', () async {
      var up = false;
      final m = maker((r) => (r.url.path.contains('/sources/') ||
                  r.url.path.contains('/dialogues/')) &&
              !up
          ? http.Response('x', 500)
          : allArrive(r));
      final c = (await m.add('page-1', _page))!;
      final saved = (await store.byId(c.collectionId))!;
      final missing =
          OriginalPageState.tryParse(saved.originalPageBase)!.missingPictures;
      expect(missing, hasLength(2));
      final still = await m.fetchMissing(saved, missing);
      expect(still.still, hasLength(2));
      up = true;
      final done = await m.fetchMissing(saved, missing);
      expect(done.still, isEmpty);
      expect(done.sceneRuns.keys, ['d-1']);
      final photo = saved.sources.firstWhere((s) => s.id == 'photo-1');
      expect(await photos.read(photo), isNotNull);
    });
  });
}
