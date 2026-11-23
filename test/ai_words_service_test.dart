import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_vocabulary_app/config/vocab_api_config.dart';
import 'package:flutter_vocabulary_app/core/services/ai_words_service.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';

/// words-from-ai AC-03, AC-05: POST /words/generate from the app.
void main() {
  http.Response json(Object body, int status) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  test('sends the topic, count, lower-case level and collection words; reads the words', () async {
    late http.Request sent;
    final service = AiWordsService(client: MockClient((request) async {
      sent = request;
      return json({
        'words': [
          {'word': 'gate', 'translation': 'вихід', 'definition': 'A door.', 'context': 'Go to gate 5.', 'highlight': false, 'inCollection': false},
        ],
        'model': 'claude-sonnet-5',
        'aiMs': 1500,
        'inputTokens': 300,
        'outputTokens': 700,
      }, 200);
    }));
    final result = await service.generate(topic: 'Airport', count: 5, level: 'B1', collectionWords: ['runway']);
    expect(sent.url.toString(), '${VocabApiConfig.baseUrl}/words/generate');
    expect(sent.headers['x-app-secret'], VocabApiConfig.appSecret);
    expect(jsonDecode(sent.body), {'topic': 'Airport', 'count': 5, 'level': 'b1', 'collectionWords': ['runway']});
    expect(result.words.single.word, 'gate');
    expect(result.words.single.context, 'Go to gate 5.');
    expect(result.aiDuration, const Duration(milliseconds: 1500));
    expect(result.outputTokens, 700);
  });

  for (final c in [
    (429, 'too_many_imports', PdfWordsError.tooManyImports),
    (504, 'ai_timeout', PdfWordsError.timedOut),
    (502, 'reply_too_long', PdfWordsError.tooLong),
    (502, 'words_not_generated', PdfWordsError.notPicked),
    (400, 'bad_request', PdfWordsError.notPicked),
  ]) {
    test('${c.$1} ${c.$2} is ${c.$3.name}', () async {
      final service = AiWordsService(client: MockClient((_) async => json({'error': 'x', 'code': c.$2}, c.$1)));
      await expectLater(
        service.generate(topic: 't', count: 1, level: 'b1', collectionWords: const []),
        throwsA(isA<PdfWordsException>().having((e) => e.error, 'error', c.$3)),
      );
    });
  }

  test('no connection and an unreadable answer', () async {
    final offline = AiWordsService(client: MockClient((_) async => throw http.ClientException('down')));
    await expectLater(offline.generate(topic: 't', count: 1, level: 'b1', collectionWords: const []),
        throwsA(isA<PdfWordsException>().having((e) => e.error, 'error', PdfWordsError.noConnection)));
    final garbled = AiWordsService(client: MockClient((_) async => http.Response('nope', 200)));
    await expectLater(garbled.generate(topic: 't', count: 1, level: 'b1', collectionWords: const []),
        throwsA(isA<PdfWordsException>().having((e) => e.error, 'error', PdfWordsError.notPicked)));
  });

  test('every error has its own message', () {
    expect(AiWordsMessages.of(PdfWordsException(PdfWordsError.tooManyImports, '')), AiWordsMessages.tooManyImports);
    expect(AiWordsMessages.of(StateError('x')), AiWordsMessages.notGenerated);
  });
}
