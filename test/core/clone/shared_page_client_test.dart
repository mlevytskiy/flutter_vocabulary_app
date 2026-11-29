import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/clone/shared_page_client.dart';

const _base = 'https://worker.test';

http.Response _json(Object body, [int code = 200]) =>
    http.Response(jsonEncode(body), code,
        headers: {'content-type': 'application/json; charset=utf-8'});

SharedPageClient _client(http.Response Function(http.Request) h) =>
    SharedPageClient(client: MockClient((r) async => h(r)), baseUrl: _base);

final _full = {
  'full': true,
  'rev': 50,
  'title': null,
  'description': 'Phrasal verbs',
  'tags': {
    'origin': ['film'],
    'topic': ['phrasal verbs']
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
      'origin': {
        'film': 'Test Film',
        'season': 1,
        'episode': 2,
        'time': '00:12:34'
      },
    },
    {
      'rowId': 'r-2',
      'position': 1,
      'sourceId': null,
      'word': 'a',
      'translation': 'b',
      'definition': '',
      'context': null,
      'contextForm': null,
      'contextTranslation': null,
      'origin': null,
    },
  ],
  'sources': [
    {'id': 'photo-1', 'ord': 0, 'kind': 'photo', 'arrived': false},
    {
      'id': 'set-1',
      'ord': 1,
      'kind': 'set',
      'name': 'Set',
      'url': 'https://q.test/1',
      'arrived': true
    },
  ],
  'dialogues': [
    {
      'id': 'd-1',
      'position': 0,
      'lines': [],
      'picture': {'mediaType': 'image/png', 'rev': 3},
      'words': []
    },
    {'id': 'd-2', 'position': 1, 'lines': [], 'picture': null, 'words': []},
  ],
};

void main() {
  test('full read parses every field, a null title included', () async {
    Uri? seen;
    final r = await _client((req) {
      seen = req.url;
      return _json(_full);
    }).readPage('abc');
    expect(seen.toString(), '$_base/s/abc/changes');
    final s = (r as Read<PageSnapshot>).value;
    expect(s.rev, 50);
    expect(s.title, isNull);
    expect(s.description, 'Phrasal verbs');
    expect(s.originTags, ['film']);
    expect(s.topicTags, ['phrasal verbs']);
    expect(s.detail, 'both');
    expect(s.rows, hasLength(2));
    expect(s.rows[0].sourceId, 'photo-1');
    expect(s.rows[0].contextForm, 'got over');
    expect(
        s.rows[0].origin,
        const PageOrigin(
            film: 'Test Film', season: 1, episode: 2, time: '00:12:34'));
    expect(s.rows[1].origin, isNull);
    expect(s.rows[1].context, isNull);
    expect(s.sources[0].arrived, isFalse);
    expect(s.sources[0].isPhoto, isTrue);
    expect(s.sources[1].url, 'https://q.test/1');
    expect(s.dialogues.map((d) => d.hasPicture), [true, false]);
  });

  test('404 gone is Gone; other failures are Failed with their kind', () async {
    Future<PageResult<PageSnapshot>> read(
            http.Response Function(http.Request) h) =>
        _client(h).readPage('abc');
    expect(await read((_) => _json({'error': 'x', 'code': 'gone'}, 404)),
        isA<Gone<PageSnapshot>>());
    expect(
        await read((_) => http.Response('<html>nope</html>', 404)),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.offline));
    expect(
        await read((_) => _json({'error': 'x', 'code': 'other'}, 404)),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.offline));
    expect(
        await read((_) => _json({'error': 'slow down'}, 429)),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.refused));
    expect(
        await read((_) => _json({'error': 'boom'}, 500)),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.refused));
    expect(
        await read((_) => throw const SocketException('offline')),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.offline));
    expect(
        await read((_) => http.Response('not json', 200)),
        isA<Failed<PageSnapshot>>()
            .having((f) => f.kind, 'kind', FailKind.offline));
  });

  test('delta and reload answers parse', () async {
    Uri? seen;
    final delta = await _client((req) {
      seen = req.url;
      return _json({
        'rev': 43,
        'cells': [
          {'rowId': 'r-1', 'field': 'translation', 'value': 'x', 'rev': 43}
        ],
        'rows': [
          {'rowId': 'r-9', 'word': 'w', 'translation': 't'}
        ],
        'deleted': [
          {'rowId': 'r-2', 'rev': 43}
        ],
        'sources': [
          {'id': 'photo-1', 'ord': 0, 'mediaType': 'image/jpeg', 'rev': 43}
        ],
        'dialogues': [
          {'id': 'd-1', 'position': 0, 'picture': null}
        ],
        'removedDialogues': ['d-0'],
      });
    }).readFeed('abc', 42);
    expect(seen.toString(), '$_base/s/abc/changes?since=42');
    final d = (delta as Read<FeedAnswer>).value as FeedDelta;
    expect(d.rev, 43);
    expect(d.cells.single.value, 'x');
    expect(d.rows.single['rowId'], 'r-9');
    expect(d.deleted, ['r-2']);
    expect(d.sources.single.arrived, isTrue);
    expect(d.dialogues.single.id, 'd-1');
    expect(d.removedDialogues, ['d-0']);
    expect(d.isEmpty, isFalse);

    final empty = await _client((_) => _json(
            {'rev': 42, 'cells': [], 'rows': [], 'deleted': [], 'sources': []}))
        .readFeed('abc', 42);
    expect(((empty as Read<FeedAnswer>).value as FeedDelta).isEmpty, isTrue);

    final reload = await _client((_) => _json({'rev': 50, 'reload': true}))
        .readFeed('abc', 3);
    expect(((reload as Read<FeedAnswer>).value as FeedReload).rev, 50);

    expect(
        await _client((_) => _json({'code': 'gone', 'error': 'x'}, 404))
            .readFeed('a', 1),
        isA<Gone<FeedAnswer>>());
  });

  test('picture bytes are returned or Failed', () async {
    final paths = <String>[];
    final c = _client((req) {
      paths.add(req.url.path);
      return http.Response.bytes([1, 2, 3], 200);
    });
    expect(((await c.photoBytes('abc', 'p1')) as Read).value, [1, 2, 3]);
    expect(((await c.scenePictureBytes('abc', 'd1')) as Read).value, [1, 2, 3]);
    expect(paths, ['/s/abc/sources/p1', '/s/abc/dialogues/d1/picture']);

    final bad = _client((_) => http.Response('<html>gone</html>', 404));
    expect(await bad.photoBytes('abc', 'p1'), isA<Failed>());
    final srv = _client((_) => http.Response('', 503));
    expect(await srv.scenePictureBytes('abc', 'd1'),
        isA<Failed>().having((f) => f.kind, 'kind', FailKind.refused));
  });

  group('original page state JSON', () {
    test('round-trips', () {
      final snap = PageSnapshot.fromJson(_full);
      final page = PageBase.fromSnapshot(snap);
      final state = OriginalPageState(
        base: page,
        page: page,
        notified: ['r-1|translation|abc'],
        missingPictures: [const MissingPicture('photo', 'photo-1')],
      );
      final back = OriginalPageState.tryParse(state.toJsonString())!;
      expect(back.toJsonString(), state.toJsonString());
      expect(back.base.order, ['r-1', 'r-2']);
      expect(back.base.rows['r-1']!.contextForm, 'got over');
      expect(back.base.rows['r-2']!.context, '');
      expect(back.base.title, '');
      expect(back.base.originTags, ['film']);
      expect(back.notified, ['r-1|translation|abc']);
      expect(back.missingPictures, [const MissingPicture('photo', 'photo-1')]);
    });

    test('a broken one is no base', () {
      expect(OriginalPageState.tryParse(null), isNull);
      expect(OriginalPageState.tryParse(''), isNull);
      expect(OriginalPageState.tryParse('{nope'), isNull);
      expect(OriginalPageState.tryParse('{"v":2}'), isNull);
      expect(OriginalPageState.tryParse('{"v":1,"base":{}}'), isNull);
    });
  });
}
