import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../config/vocab_api_config.dart';
import 'pdf_words_service.dart';

/// What the learner sees for a failed "Generate words with AI" (words-from-ai AC-05).
abstract final class AiWordsMessages {
  static const tooManyImports = 'Too many AI word lists. Wait a few minutes and try again.';
  static const notGenerated = "The words couldn't be generated. Try again from the + button.";
  static const tooLong = "The AI's answer didn't fit. Ask for fewer words and try again.";
  static const timedOut = 'The AI took too long. Ask for fewer words and try again.';
  static const noConnection = 'No connection. Check the internet and try again.';

  /// The message for [error], a [PdfWordsException] from [AiWordsService.generate].
  static String of(Object error) => switch (error) {
        PdfWordsException(error: PdfWordsError.tooManyImports) => tooManyImports,
        PdfWordsException(error: PdfWordsError.tooLong) => tooLong,
        PdfWordsException(error: PdfWordsError.timedOut) => timedOut,
        PdfWordsException(error: PdfWordsError.noConnection) => noConnection,
        _ => notGenerated,
      };
}

/// Asks the Worker's POST /words/generate for [generate]'s words on a topic
/// (words-from-ai AC-03). The answer has the PDF import's shape, so it comes
/// back as a [PdfWordsResult] and the PDF progress and results dialogs show
/// it; a failure is a [PdfWordsException] — never a partial list, never a retry.
class AiWordsService {
  /// The Worker answers by 110 s; the app gives up at 120 s.
  static const defaultTimeout = Duration(seconds: 120);

  final http.Client _client;
  final Duration _timeout;

  AiWordsService({http.Client? client, Duration timeout = defaultTimeout})
      : _client = client ?? http.Client(),
        _timeout = timeout;

  Future<PdfWordsResult> generate({
    required String topic,
    required int count,
    required String level,
    required List<String> collectionWords,
  }) async {
    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('${VocabApiConfig.baseUrl}/words/generate'),
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'x-app-secret': VocabApiConfig.appSecret,
            },
            body: jsonEncode({
              'topic': topic,
              'count': count,
              // The Worker accepts a1–c2 only.
              'level': level.toLowerCase(),
              'collectionWords': collectionWords,
            }),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw PdfWordsException(PdfWordsError.timedOut, 'no answer within ${_timeout.inSeconds} s');
    } catch (e) {
      throw PdfWordsException(PdfWordsError.noConnection, 'network error: $e');
    }

    if (response.statusCode != 200) {
      debugPrint('ai words: status ${response.statusCode} ${response.body}');
      throw PdfWordsException(_errorOf(response), 'status ${response.statusCode}');
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return PdfWordsResult(
        words: [
          for (final item in decoded['words'] as List<dynamic>)
            PdfPickedWord(
              word: (item as Map<String, dynamic>)['word'] as String,
              translation: item['translation'] as String,
              definition: item['definition'] as String,
              context: item['context'] as String,
              form: item['form'] is String ? item['form'] as String : null,
              highlight: false,
              inCollection: false,
            ),
        ],
        model: decoded['model'] as String,
        aiDuration: Duration(milliseconds: decoded['aiMs'] as int),
        inputTokens: decoded['inputTokens'] as int,
        outputTokens: decoded['outputTokens'] as int,
      );
    } catch (e) {
      throw PdfWordsException(PdfWordsError.notPicked, 'unexpected answer: $e');
    }
  }

  static PdfWordsError _errorOf(http.Response response) {
    String? code;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['code'] is String) code = body['code'] as String;
    } catch (_) {}
    if (response.statusCode == 429) return PdfWordsError.tooManyImports;
    if (response.statusCode == 504 || code == 'ai_timeout') return PdfWordsError.timedOut;
    if (code == 'reply_too_long') return PdfWordsError.tooLong;
    return PdfWordsError.notPicked;
  }
}
