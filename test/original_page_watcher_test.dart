import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_vocabulary_app/core/clone/original_page_watcher.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/clone/shared_page_client.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';

/// clone-shared-collection T13: the watcher checks the current clone's
/// original page about every 10 s, one check at a time, on a fake clock.

http.Response _json(Object body, [int code = 200]) =>
    http.Response(jsonEncode(body), code,
        headers: {'content-type': 'application/json; charset=utf-8'});

/// A scheduler the test fires by hand: no real waiting.
class FakeClock {
  Duration? delay;
  void Function()? _callback;
  final delays = <Duration>[];

  void Function() schedule(Duration d, void Function() f) {
    delay = d;
    delays.add(d);
    _callback = f;
    return () {
      if (_callback == f) {
        _callback = null;
        delay = null;
      }
    };
  }

  bool get pending => _callback != null;

  void fire() {
    final f = _callback!;
    _callback = null;
    delay = null;
    f();
  }
}

PageBase _page(Map<String, BaseRow> rows) =>
    PageBase(title: 'T', description: 'D', order: rows.keys.toList(), rows: rows);

BaseRow _r(String word, [String tr = 'tr']) =>
    BaseRow(word: word, translation: tr);

WordCollection _clone({
  String? pageId = 'page-1',
  int rev = 10,
  List<MissingPicture> missing = const [],
}) {
  final base = _page({'a': _r('alpha'), 'b': _r('beta')});
  return WordCollection.create()
    ..name = 'T'
    ..description = 'D'
    ..words = [
      WordPair(word: 'alpha', translation: 'tr')..rowId = 'a',
      WordPair(word: 'beta', translation: 'tr')..rowId = 'b',
    ]
    ..originalPageId = pageId
    ..originalPageRev = rev
    ..originalPageBase = OriginalPageState(
            base: base, page: base, missingPictures: missing)
        .toJsonString();
}

void main() {
  late WordCollection stored;
  late FakeClock clock;
  late List<String> requests;
  late http.Response Function(http.Request) handler;
  late OriginalPageWatcher watcher;
  late List<PageNotice> notices;
  late List<MissingPicture> fetchAsked;
  late Set<String> arrived;

  Future<void> settle() async {
    await watcher.idle;
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> fire() async {
    clock.fire();
    await settle();
  }

  setUp(() {
    stored = _clone();
    clock = FakeClock();
    requests = [];
    fetchAsked = [];
    arrived = {};
    notices = [];
    handler = (_) => _json({'rev': 10, 'cells': [], 'rows': [], 'deleted': []});
    watcher = OriginalPageWatcher(
      client: SharedPageClient(
          client: MockClient((r) async {
            requests.add(r.url.path + (r.url.hasQuery ? '?${r.url.query}' : ''));
            return handler(r);
          }),
          baseUrl: 'https://w.test'),
      readCurrent: () async => stored,
      update: (id, change) async {
        if (id != stored.collectionId) return false;
        change(stored);
        return true;
      },
      fetchPictures: (c, missing) async {
        fetchAsked = [...missing];
        final still = [
          for (final m in missing)
            if (!arrived.contains(m.id)) m
        ];
        return (still: still, sceneRuns: <String, String>{});
      },
      schedule: clock.schedule,
    );
    watcher.notices.listen(notices.add);
  });

  tearDown(() => watcher.dispose());

  group('cadence (AC-17)', () {
    test('checks at once, then every 10 s while resumed', () async {
      watcher.start();
      await settle();
      expect(requests, hasLength(1));
      expect(requests.single, '/s/page-1/changes?since=10');
      expect(clock.delay, const Duration(seconds: 10));
      await fire();
      await fire();
      expect(requests, hasLength(3));
    });

    test('paused: no checks; resume checks at once', () async {
      watcher.start();
      await settle();
      watcher.setResumed(false);
      await settle();
      expect(clock.pending, isFalse);
      expect(requests, hasLength(1));
      watcher.setResumed(true);
      await settle();
      expect(requests, hasLength(2));
      expect(clock.delay, const Duration(seconds: 10));
    });

    test('a check that ends while paused schedules nothing', () async {
      watcher.start();
      watcher.setResumed(false);
      await settle();
      expect(clock.pending, isFalse);
    });

    test('becoming current checks at once (nudge)', () async {
      stored = _clone(pageId: null);
      watcher.start();
      await settle();
      expect(requests, isEmpty);
      expect(clock.delay, const Duration(seconds: 10));
      stored = _clone();
      watcher.nudge();
      await settle();
      expect(requests, hasLength(1));
    });

    test('another collection current, binned or gone: no checks', () async {
      stored = _clone(pageId: null);
      watcher.start();
      await settle();
      await fire();
      stored = _clone()..binnedAt = DateTime.now();
      await fire();
      stored = _clone()..originalPageGoneAt = DateTime.now();
      await fire();
      expect(requests, isEmpty);
      expect(clock.delay, const Duration(seconds: 10));
    });
  });

  group('failures (AC-21)', () {
    test('429 then 500 wait 30 s then 60 s, then 10 s after a success, silently',
        () async {
      handler = (_) => http.Response('', 429);
      watcher.start();
      await settle();
      expect(clock.delay, const Duration(seconds: 30));
      handler = (_) => http.Response('', 500);
      await fire();
      expect(clock.delay, const Duration(seconds: 60));
      await fire();
      expect(clock.delay, const Duration(seconds: 120));
      await fire();
      expect(clock.delay, const Duration(seconds: 120));
      handler = (_) => _json({'rev': 10, 'cells': [], 'rows': [], 'deleted': []});
      await fire();
      expect(clock.delay, const Duration(seconds: 10));
      handler = (_) => http.Response('', 429);
      await fire();
      expect(clock.delay, const Duration(seconds: 30));
      expect(notices, isEmpty);
    });

    test('offline waits 10 s and shows nothing', () async {
      handler = (_) => http.Response('x', 404);
      watcher.start();
      await settle();
      expect(clock.delay, const Duration(seconds: 10));
      expect(notices, isEmpty);
    });
  });

  group('what a check stores', () {
    test('a delta updates the page as last read and the revision', () async {
      handler = (_) => _json({
            'rev': 12,
            'cells': [
              {'rowId': 'a', 'field': 'translation', 'value': 'new', 'rev': 12}
            ],
            'rows': [
              {'rowId': 'c', 'word': 'gamma', 'translation': 'g'}
            ],
            'deleted': [
              {'rowId': 'b', 'rev': 12}
            ],
          });
      watcher.start();
      await settle();
      expect(stored.originalPageRev, 12);
      final s = OriginalPageState.tryParse(stored.originalPageBase)!;
      expect(s.page.rows['a']!.translation, 'new');
      expect(s.page.rows.containsKey('b'), isFalse);
      expect(s.page.rows['c']!.word, 'gamma');
      expect(s.page.order, ['a', 'c']);
      expect(s.base.rows['a']!.translation, 'tr');
      expect(stored.words.map((w) => w.word), ['alpha', 'beta']);
    });

    test('a reload reads the whole page and replaces the page as last read',
        () async {
      handler = (r) => r.url.queryParameters.containsKey('since')
          ? _json({'rev': 30, 'reload': true})
          : _json({
              'full': true,
              'rev': 30,
              'title': 'T',
              'description': 'D',
              'rows': [
                {'rowId': 'n1', 'position': 0, 'word': 'new', 'translation': 'n'},
                {'rowId': 'n2', 'position': 1, 'word': ' ', 'translation': 'x'},
              ],
            });
      watcher.start();
      await settle();
      expect(requests, ['/s/page-1/changes?since=10', '/s/page-1/changes']);
      expect(stored.originalPageRev, 30);
      final s = OriginalPageState.tryParse(stored.originalPageBase)!;
      expect(s.page.order, ['n1']);
      expect(s.base.order, ['a', 'b']);
    });

    test('gone marks the clone once, tells once and stops', () async {
      handler = (_) => _json({'code': 'gone', 'error': 'x'}, 404);
      watcher.start();
      await settle();
      expect(stored.originalPageGoneAt, isNotNull);
      expect(notices, hasLength(1));
      expect(notices.single, isA<PageGoneNotice>());
      final marked = stored.originalPageGoneAt;
      await fire();
      await fire();
      expect(requests, hasLength(1));
      expect(stored.originalPageGoneAt, marked);
      expect(notices, hasLength(1));
    });

    test('a missing picture is fetched again on a later check', () async {
      stored = _clone(missing: const [MissingPicture('photo', 'p1')]);
      watcher.start();
      await settle();
      expect(fetchAsked, [const MissingPicture('photo', 'p1')]);
      expect(OriginalPageState.tryParse(stored.originalPageBase)!.missingPictures,
          hasLength(1));
      arrived.add('p1');
      await fire();
      expect(OriginalPageState.tryParse(stored.originalPageBase)!.missingPictures,
          isEmpty);
      fetchAsked = [];
      await fire();
      expect(fetchAsked, isEmpty);
    });
  });

  group('notices (AC-18, AC-23)', () {
    Map<String, dynamic> feed(int rev, String tr) => {
          'rev': rev,
          'cells': [
            {'rowId': 'a', 'field': 'translation', 'value': tr, 'rev': rev}
          ],
          'rows': [],
          'deleted': [],
        };

    test('the same changes raise no second notice; a new change does',
        () async {
      handler = (_) => _json(feed(11, 'one'));
      watcher.start();
      await settle();
      expect(notices, hasLength(1));
      final n = notices.single as PageChangesNotice;
      expect(n.counts.changed, 1);
      expect(n.collectionId, stored.collectionId);
      expect(OriginalPageState.tryParse(stored.originalPageBase)!.notified,
          hasLength(1));

      handler = (_) => _json({'rev': 11, 'cells': [], 'rows': [], 'deleted': []});
      await fire();
      expect(notices, hasLength(1));

      handler = (_) => _json(feed(12, 'two'));
      await fire();
      expect(notices, hasLength(2));
      expect((notices.last as PageChangesNotice).counts.changed, 1);
    });
  });
}
