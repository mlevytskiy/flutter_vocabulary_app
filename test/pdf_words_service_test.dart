import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_vocabulary_app/config/vocab_api_config.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';

/// words-from-pdf T9: POST /pdf/words from the app, every answer mapped to one
/// outcome (contracts/openapi.yaml; AC-13, AC-16, AC-17).
void main() {
  late http.Request sent;

  PdfWordsService serviceAnswering(int status, Object body, {Duration timeout = const Duration(seconds: 5)}) =>
      PdfWordsService(
        client: MockClient((request) async {
          sent = request;
          return http.Response(body is String ? body : jsonEncode(body), status,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }),
        timeout: timeout,
      );

  Future<PdfWordsResult> pick(PdfWordsService service) => service.pickWords(
        text: 'The tide was reluctant to leave.',
        highlights: const [(text: 'tide', sentence: 'The tide was reluctant to leave.')],
        rules: 'Pick useful words.',
        level: 'b1',
        maximum: 30,
        collectionWords: const ['moon'],
      );

  Future<PdfWordsError> failureOf(PdfWordsService service) async {
    try {
      await pick(service);
    } on PdfWordsException catch (e) {
      return e.error;
    }
    fail('expected a PdfWordsException');
  }

  test('sends the contract body with the app secret', () async {
    await pick(serviceAnswering(
        200, {'words': [], 'model': 'm', 'aiMs': 1, 'inputTokens': 1, 'outputTokens': 1}));
    expect(sent.method, 'POST');
    expect(sent.url.toString(), '${VocabApiConfig.baseUrl}/pdf/words');
    expect(sent.headers['x-app-secret'], VocabApiConfig.appSecret);
    expect(sent.headers['content-type'], startsWith('application/json'));
    expect(jsonDecode(sent.body), {
      'text': 'The tide was reluctant to leave.',
      'highlights': [
        {'text': 'tide', 'sentence': 'The tide was reluctant to leave.'},
      ],
      'rules': 'Pick useful words.',
      'level': 'b1',
      'maximum': 30,
      'collectionWords': ['moon'],
    });
  });

  test('review-1: the level arrives lowercase, as the Worker accepts it', () async {
    final service = serviceAnswering(
        200, {'words': [], 'model': 'm', 'aiMs': 1, 'inputTokens': 1, 'outputTokens': 1});
    await service.pickWords(
        text: 't', highlights: const [], rules: 'r', level: 'B2', maximum: 1, collectionWords: const []);
    expect((jsonDecode(sent.body) as Map)['level'], 'b2');
  });

  test('200 becomes the words with flags, the model, the AI time and the tokens', () async {
    final result = await pick(serviceAnswering(200, {
      'words': [
        {
          'word': 'tide',
          'translation': 'приплив',
          'definition': 'the sea rising',
          'context': 'The tide was reluctant to leave.',
          'highlight': true,
          'inCollection': false,
        },
        {
          'word': 'moon',
          'translation': 'місяць',
          'definition': '',
          'context': '',
          'highlight': true,
          'inCollection': true,
        },
      ],
      'model': 'claude-haiku-4-5',
      'aiMs': 18450,
      'inputTokens': 31250,
      'outputTokens': 2140,
    }));
    expect(result.words, hasLength(2));
    expect(result.words[0].word, 'tide');
    expect(result.words[0].translation, 'приплив');
    expect(result.words[0].definition, 'the sea rising');
    expect(result.words[0].context, 'The tide was reluctant to leave.');
    expect(result.words[0].highlight, isTrue);
    expect(result.words[0].inCollection, isFalse);
    expect(result.words[1].inCollection, isTrue);
    expect(result.model, 'claude-haiku-4-5');
    expect(result.aiDuration, const Duration(milliseconds: 18450));
    expect(result.inputTokens, 31250);
    expect(result.outputTokens, 2140);
  });

  test('each error status maps to its outcome', () async {
    Future<PdfWordsError> at(int status, String code, [String error = 'x']) =>
        failureOf(serviceAnswering(status, {'error': error, 'code': code}));
    expect(await at(422, 'no_english_text'), PdfWordsError.noEnglish);
    expect(await at(429, 'too_many_imports'), PdfWordsError.tooManyImports);
    expect(await at(502, 'words_not_picked'), PdfWordsError.notPicked);
    expect(await at(502, 'reply_too_long'), PdfWordsError.tooLong);
    expect(await at(504, 'ai_timeout'), PdfWordsError.timedOut);
    expect(await at(413, 'too_large'), PdfWordsError.tooMuchText);
    expect(await at(400, 'bad_request', 'text must hold 1 to 150000 characters'), PdfWordsError.tooMuchText);
    expect(await at(400, 'bad_request', 'highlights must be at most 100 objects of a text of 1 to 100 characters'),
        PdfWordsError.tooMuchText);
    expect(await at(400, 'bad_request', 'maximum must be a whole number from 1 to 100'), PdfWordsError.notPicked);
    expect(await at(400, 'bad_request'), PdfWordsError.notPicked);
    expect(await at(401, 'x'), PdfWordsError.notPicked);
    expect(await at(500, 'x'), PdfWordsError.notPicked);
  });

  test('a 504 without a readable body is timedOut, a 502 without one is notPicked', () async {
    expect(await failureOf(serviceAnswering(504, 'gateway timeout')), PdfWordsError.timedOut);
    expect(await failureOf(serviceAnswering(502, 'bad gateway')), PdfWordsError.notPicked);
  });

  test('an unreadable 200 is notPicked', () async {
    expect(await failureOf(serviceAnswering(200, '{"words": 5}')), PdfWordsError.notPicked);
  });

  test('no answer in time is timedOut', () async {
    final service = PdfWordsService(
      client: MockClient((_) => Future.delayed(const Duration(seconds: 2), () => http.Response('{}', 200))),
      timeout: const Duration(milliseconds: 50),
    );
    expect(await failureOf(service), PdfWordsError.timedOut);
  });

  test('no connection is noConnection', () async {
    final service = PdfWordsService(client: MockClient((_) async => throw http.ClientException('offline')));
    expect(await failureOf(service), PdfWordsError.noConnection);
  });

  test('default timeout is 120 s and the messages are fixed', () {
    expect(PdfWordsService.defaultTimeout, const Duration(seconds: 120));
    expect(PdfImportMessages.noEnglish, 'No English text found on these pages.');
    expect(PdfImportMessages.tooManyImports, 'Too many PDF imports. Wait a few minutes and try again.');
    expect(PdfImportMessages.notPicked, "The words couldn't be picked. Try again from the + button.");
    expect(PdfImportMessages.tooLarge, 'This file is too large. The largest PDF accepted is 50 MB.');
    expect(PdfImportMessages.cannotOpen, "Can't open this PDF.");
    expect(PdfImportMessages.passwordProtected, 'This PDF is password-protected.');
    expect(PdfImportMessages.noText,
        'This PDF has no text to read — for paper pages use Get words from photo.');
    expect(PdfImportMessages.tooLong,
        "The AI's answer didn't fit. Lower the maximum or choose fewer pages and try again.");
    expect(PdfImportMessages.timedOut, 'The AI took too long. Choose fewer pages or a lower maximum and try again.');
    expect(PdfImportMessages.tooMuchText, 'These pages hold too much for one import. Choose fewer pages.');
    expect(PdfImportMessages.noConnection, 'No connection. Check the internet and try again.');
  });
}
