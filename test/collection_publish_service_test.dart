@Tags(['smoke'])
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_vocabulary_app/core/models/film_dialogue.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_publish_service.dart';
import 'package:flutter_vocabulary_app/core/dialogues/dialogue_push.dart';
import 'dart:typed_data';

void main() {
  late List<http.Request> requests;

  CollectionPublishService serviceAnswering(int status, Object body) {
    requests = [];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json'},
      );
    });
    return CollectionPublishService(client: client);
  }

  const answer = {
    'id': '35ffe55d-907d-4540-a5bb-5bda856dc6f5',
    'url': 'https://example.workers.dev/s/35ffe55d-907d-4540-a5bb-5bda856dc6f5',
    'expiresAt': '2026-10-21T07:32:30.434Z',
  };

  group('row ids and the new fields (clone-shared-collection T11)', () {
    WordPair film() => WordPair(word: 'come up', translation: 'виникати')
      ..rowId = '0b7c2f1e-5d1a'
      ..context = 'Something came up.'
      ..contextForm = 'came up'
      ..sentenceTranslation = 'Щось виникло.'
      ..sentenceTranslationOf = 'Something came up.'
      ..origin = (WordOrigin()
        ..typeOfSource = SourceType.movie
        ..movieName = 'Test Film'
        ..season = 1
        ..episode = 2
        ..time = '00:12:34');

    test('an entry carries its row id, sentence, form, translation and origin',
        () async {
      final service = serviceAnswering(200, answer);
      await service.publish([film(), WordPair(word: 'shelf', translation: 'полиця')]);

      final entries = (jsonDecode(requests.single.body)
          as Map<String, dynamic>)['entries'] as List;
      expect(entries[0], {
        'word': 'come up',
        'translation': 'виникати',
        'rowId': '0b7c2f1e-5d1a',
        'context': 'Something came up.',
        'contextForm': 'came up',
        'contextTranslation': 'Щось виникло.',
        'origin': {'film': 'Test Film', 'season': 1, 'episode': 2, 'time': '00:12:34'},
      });
      expect(entries[1], {'word': 'shelf', 'translation': 'полиця'});
    });

    test('the description and the typed tags go with the body', () async {
      final service = serviceAnswering(200, answer);
      await service.publish([film()],
          description: 'From the film night',
          originTags: ['film'],
          topicTags: ['phrasal verbs']);

      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body['description'], 'From the film night');
      expect(body['tags'], {'origin': ['film'], 'topic': ['phrasal verbs']});
    });

    test('no description and no tags send neither key', () async {
      final service = serviceAnswering(200, answer);
      await service.publish([film()], description: ' ');
      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body.containsKey('description'), isFalse);
      expect(body.containsKey('tags'), isFalse);
    });

    test('a clone publishes with no publish id or edit token (AC-15)', () async {
      final service = serviceAnswering(200, answer);
      final clone = WordCollection()
        ..originalPageId = 'orig-page'
        ..words = [film()];
      await service.publish(clone.words,
          publishedId: clone.publishedId, editToken: clone.editToken);

      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body.containsKey('publishedId'), isFalse);
      expect(body.containsKey('editToken'), isFalse);
    });

    test('append entries carry their row ids and details', () {
      final collection = WordCollection()
        ..words = [film()]
        ..dialogues = [
          FilmDialogue()
            ..id = 'd1'
            ..importId = 'imp'
            ..lines = ['A line.']
            ..wordRowIds = ['0b7c2f1e-5d1a']
            ..importRowIds = ['0b7c2f1e-5d1a'],
        ];
      final body = appendBody(collection, 'imp')!;
      final entry = (body['entries'] as List).single as Map;
      expect(entry['rowId'], '0b7c2f1e-5d1a');
      expect(entry['contextForm'], 'came up');
      expect((entry['origin'] as Map)['film'], 'Test Film');
    });
  });

  group('the request', () {
    test('posts the pairs as entries with the shared secret', () async {
      final service = serviceAnswering(200, answer);

      await service.publish([
        WordPair(word: 'receipt', translation: 'квитанція'),
        WordPair(word: 'shelf', translation: 'полиця'),
      ]);

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/sessions');
      expect(request.headers['x-app-secret'], isNotEmpty);
      expect(request.headers['content-type'], startsWith('application/json'));
      final body = jsonDecode(utf8.decode(request.bodyBytes));
      expect(body, {
        'detail': 'translation',
        'entries': [
          {'word': 'receipt', 'translation': 'квитанція'},
          {'word': 'shelf', 'translation': 'полиця'},
        ],
      });
    });

    test('drops blank pairs — the trailing empty row never reaches the page',
        () async {
      final service = serviceAnswering(200, answer);

      await service.publish([
        WordPair(word: ' cup ', translation: 'чашка'),
        WordPair(),
        WordPair(word: '  ', translation: ''),
      ]);

      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['entries'], [
        {'word': 'cup', 'translation': 'чашка'},
      ]);
    });

    test('refuses to publish when only blank pairs are left, without a request',
        () async {
      final service = serviceAnswering(200, answer);

      expect(
        () => service.publish([WordPair(), WordPair(word: ' ')]),
        throwsA(isA<CollectionPublishException>()),
      );
      expect(requests, isEmpty);
    });
  });

  group('the answer', () {
    test('carries the id, the public url and the expiry', () async {
      final service = serviceAnswering(200, answer);

      final published = await service.publish([
        WordPair(word: 'tea', translation: 'чай'),
      ]);

      expect(published.id, '35ffe55d-907d-4540-a5bb-5bda856dc6f5');
      expect(published.url, answer['url']);
      expect(published.expiresAt, DateTime.parse('2026-10-21T07:32:30.434Z'));
    });

    test("surfaces the Worker's error message on a non-200", () async {
      final service = serviceAnswering(401, {'error': 'Unauthorized'});

      expect(
        () => service.publish([WordPair(word: 'tea', translation: 'чай')]),
        throwsA(
          isA<CollectionPublishException>()
              .having((e) => e.message, 'message', 'Unauthorized'),
        ),
      );
    });

    test('reports a non-JSON body as an unexpected response', () async {
      final client = MockClient(
        (_) async => http.Response('<html>502</html>', 502),
      );
      final service = CollectionPublishService(client: client);

      expect(
        () => service.publish([WordPair(word: 'tea', translation: 'чай')]),
        throwsA(
          isA<CollectionPublishException>()
              .having((e) => e.message, 'message', contains('502')),
        ),
      );
    });
  });

  // definition-mode T16 (ADR-0004, spec AC-16, AC-19); since good-looking-web
  // T18 every stored translation and definition goes, whatever the mode (AC-27).
  group('definitions and the detail mode', () {
    final pairs = [
      WordPair(word: 'claim', translation: 'заява', definition: 'to ask for'),
      WordPair(word: 'gated', definition: 'having a gate'),
    ];

    test('definition mode still sends the stored translations', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(pairs, detail: WordDetailMode.definition);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body, {
        'detail': 'definition',
        'entries': [
          {'word': 'claim', 'translation': 'заява', 'definition': 'to ask for'},
          {'word': 'gated', 'translation': '', 'definition': 'having a gate'},
        ],
      });
    });

    // AC-27
    test('a translation-mode session with stored definitions sends them',
        () async {
      final service = serviceAnswering(200, answer);
      await service.publish(pairs, detail: WordDetailMode.translation);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body, {
        'detail': 'translation',
        'entries': [
          {'word': 'claim', 'translation': 'заява', 'definition': 'to ask for'},
          {'word': 'gated', 'translation': '', 'definition': 'having a gate'},
        ],
      });
    });

    test('both sends translations and definitions', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(pairs, detail: WordDetailMode.both);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['detail'], 'both');
      expect(body['entries'][0], {
        'word': 'claim',
        'translation': 'заява',
        'definition': 'to ask for'
      });
    });

    test('a too-long definition surfaces the Worker message naming the word',
        () async {
      final service = serviceAnswering(400, {
        'error':
            'The definition of "gated" is too long (at most 500 characters)',
      });
      expect(
        () => service.publish(pairs, detail: WordDetailMode.definition),
        throwsA(isA<CollectionPublishException>()
            .having((e) => e.message, 'message', contains('"gated"'))),
      );
    });
  });
  // good-looking-web T18 (ADR-0006, spec AC-24, AC-25, OQ-3).
  group('source photos', () {
    SessionSource photo(String id, int minute) => SessionSource()
      ..id = id
      ..fileName = '$id.jpg'
      ..takenAt = DateTime.utc(2026, 9, 28, 10, minute);

    // AC-24
    test('with photos off the payload has no sources and no sourceId',
        () async {
      final service = serviceAnswering(200, answer);
      await service.publish([
        WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p1'),
        WordPair(word: 'cup', translation: 'чашка'),
      ]);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body.containsKey('sources'), isFalse);
      for (final entry in body['entries'] as List) {
        expect((entry as Map).containsKey('sourceId'), isFalse);
      }
    });

    // AC-25
    test('declares the linked photos by taken time and links their rows',
        () async {
      final service = serviceAnswering(200, answer);
      final published = await service.publish(
        [
          WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p2'),
          WordPair(word: 'cup', translation: 'чашка'),
          WordPair(word: 'tea', translation: 'чай', sourceId: 'p1'),
          WordPair(sourceId: 'unused'), // blank: dropped, links nothing
        ],
        sources: [photo('p2', 5), photo('p1', 1), photo('unused', 0)],
      );
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['sources'], [
        {'id': 'p1', 'order': 0, 'kind': 'photo'},
        {'id': 'p2', 'order': 1, 'kind': 'photo'},
      ]);
      expect(body['entries'], [
        {'word': 'shelf', 'translation': 'полиця', 'sourceId': 'p2'},
        {'word': 'cup', 'translation': 'чашка'},
        {'word': 'tea', 'translation': 'чай', 'sourceId': 'p1'},
      ]);
      expect(published.declaredSources.map((p) => p.id), ['p1', 'p2']);
    });

    // AC-15, ADR-0006: no cap; a set is sent with its kind, name and link
    test('12 photos and 3 sets are all sent in order, with their kinds',
        () async {
      final service = serviceAnswering(200, answer);
      SessionSource set(String id, int minute) => SessionSource()
        ..id = 'quizlet-$id'
        ..kind = SourceKind.set
        ..name = ' Set $id '.trim()
        ..url = 'https://quizlet.com/$id/set-$id/'
        ..takenAt = DateTime.utc(2026, 9, 28, 11, minute);
      final sources = [
        for (var i = 11; i >= 0; i--) photo('p$i', i),
        set('3', 3),
        set('1', 1),
        set('2', 2),
      ];
      final ids = [
        for (var i = 0; i < 12; i++) 'p$i',
        'quizlet-1',
        'quizlet-2',
        'quizlet-3',
      ];
      final published = await service.publish(
        [
          for (final id in ids)
            WordPair(word: 'w$id', translation: 't', sourceId: id)
        ],
        sources: sources,
      );
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['sources'], [
        for (var i = 0; i < 12; i++) {'id': 'p$i', 'order': i, 'kind': 'photo'},
        for (var i = 1; i <= 3; i++)
          {
            'id': 'quizlet-$i',
            'order': 11 + i,
            'kind': 'set',
            'name': 'Set $i',
            'url': 'https://quizlet.com/$i/set-$i/',
          },
      ]);
      expect(published.declaredSources, hasLength(15));
    });

    test('a set none of whose words remain is not sent', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(
        [WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p1')],
        sources: [
          photo('p1', 1),
          SessionSource()
            ..id = 'quizlet-9'
            ..kind = SourceKind.set
            ..name = 'Gone'
            ..url = 'https://quizlet.com/9/gone/',
        ],
      );
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect((body['sources'] as List).map((s) => s['id']), ['p1']);
    });

    test('a photo is sent with no name and no url', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(
        [WordPair(word: 'shelf', translation: 'полиця', sourceId: 'p1')],
        sources: [photo('p1', 1)],
      );
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['sources'].single, {'id': 'p1', 'order': 0, 'kind': 'photo'});
    });
  });

  // good-looking-web T18 (ADR-0008).
  group('republish', () {
    const withToken = {...answer, 'editToken': 'tok-1'};

    test('a first publish sends no token and returns the one it gets',
        () async {
      final service = serviceAnswering(200, withToken);
      final published =
          await service.publish([WordPair(word: 'tea', translation: 'чай')]);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body.containsKey('publishedId'), isFalse);
      expect(body.containsKey('editToken'), isFalse);
      expect(published.editToken, 'tok-1');
    });

    test('sends the published id and token when the session has them',
        () async {
      final service = serviceAnswering(200, withToken);
      await service.publish(
        [WordPair(word: 'tea', translation: 'чай')],
        publishedId: 'old-id',
        editToken: 'old-token',
      );
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['publishedId'], 'old-id');
      expect(body['editToken'], 'old-token');
    });

    test('an answer without a token (an older Worker) still publishes',
        () async {
      final service = serviceAnswering(200, answer);
      final published =
          await service.publish([WordPair(word: 'tea', translation: 'чай')]);
      expect(published.editToken, isNull);
    });
  });

  group('dialogues (get-words-from-subtitles-improvment T23)', () {
    WordPair pair(String id, String word) =>
        WordPair(word: word, translation: 'т', rowId: id);
    FilmDialogue dialogue(String id, List<String> rowIds) => FilmDialogue()
      ..id = id
      ..lines = ['$id line']
      ..wordRowIds = rowIds;

    test('a session without dialogues publishes the same body as before',
        () async {
      final service = serviceAnswering(200, answer);
      final published =
          await service.publish([pair('r1', 'fog')], dialogues: const []);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes)) as Map;
      expect(body.keys, ['detail', 'entries']);
      expect(published.declaredDialogues, isEmpty);
    });

    test(
        'sends visible dialogues with their rows\' positions in entries and declared pictures',
        () async {
      final service = serviceAnswering(200, answer);
      final published = await service.publish([
        pair('r1', 'fog'),
        WordPair(word: '', translation: ''),
        pair('r2', 'attic'),
        pair('r3', 'dusty'),
      ], dialogues: [
        dialogue('d1', ['r3', 'r1'])
          ..importId = 'imp-1'
          ..scenePictureRunId = 'run-1',
        dialogue('d2', ['r2']),
        dialogue('d3', [])..hidden = true,
        dialogue('d4', ['gone']),
      ]);

      final body = jsonDecode(utf8.decode(requests.single.bodyBytes)) as Map;
      expect(body['dialogues'], [
        {
          'id': 'd1',
          'lines': ['d1 line'],
          'entries': [2, 0],
          'importId': 'imp-1',
          'picture': {'mediaType': 'image/jpeg'},
        },
        {
          'id': 'd2',
          'lines': ['d2 line'],
          'entries': [1],
        },
      ]);
      expect(published.declaredDialogues.map((d) => d.id), ['d1', 'd2']);
    });
  });

  // collections-screen T24: the collection's name is the page's title on a
  // create and a republish; deliveries never send it (AC-29).
  group('the title (collections-screen T24)', () {
    test('a first publish sends the name as title', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(
          [WordPair(word: 'get over', translation: 'подолати')],
          title: 'Speaking club 12');
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['title'], 'Speaking club 12');
    });

    test('a republish sends the renamed title with the id and token', () async {
      final service = serviceAnswering(200, answer);
      await service.publish(
          [WordPair(word: 'get over', translation: 'подолати')],
          title: 'Speaking club 12 — idioms',
          publishedId: 'k3v9q2m8x1',
          editToken: 'tok');
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
      expect(body['title'], 'Speaking club 12 — idioms');
      expect(body['publishedId'], 'k3v9q2m8x1');
      expect(body['editToken'], 'tok');
    });

    test('no name sends no title key', () async {
      final service = serviceAnswering(200, answer);
      await service.publish([WordPair(word: 'cup', translation: 'чашка')]);
      final body = jsonDecode(utf8.decode(requests.single.bodyBytes)) as Map;
      expect(body.containsKey('title'), isFalse);
    });

    test('dialogue and picture deliveries never send a title', () async {
      final sent = <http.Request>[];
      final push = DialoguePushService(client: MockClient((request) async {
        sent.add(request);
        return http.Response('{}', 200);
      }));
      await push.append('k3v9q2m8x1', 'tok', {
        'entries': [
          {'word': 'cup', 'translation': 'чашка'}
        ],
      });
      await push.uploadPicture(
          'k3v9q2m8x1', 'tok', 'd1', Uint8List.fromList([0xFF, 0xD8]));
      final appended = jsonDecode(utf8.decode(sent[0].bodyBytes)) as Map;
      expect(appended.containsKey('title'), isFalse);
      expect(sent[1].bodyBytes, [0xFF, 0xD8]);
      expect(utf8.decode(sent[1].bodyBytes, allowMalformed: true),
          isNot(contains('title')));
    });
  });
}
