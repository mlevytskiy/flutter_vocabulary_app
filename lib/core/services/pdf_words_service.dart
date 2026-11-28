import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../config/vocab_api_config.dart';

/// The ways a PDF import can fail, each with its own message
/// (words-from-pdf contracts/openapi.yaml).
enum PdfWordsError {
  /// 422: the chosen pages hold no English running text (AC-13).
  noEnglish,

  /// 429: over the import allowance or the rate limit (AC-16).
  tooManyImports,

  /// 502 `reply_too_long`: the AI's answer was cut off at its token budget.
  tooLong,

  /// 504 `ai_timeout`, a 504 from the way there, or no answer within the app's 120 s.
  timedOut,

  /// 413 `too_large`, or a 400 `bad_request` about the size of the text or the highlights.
  tooMuchText,

  /// The request never got an answer: no network, a dropped connection.
  noConnection,

  /// Everything else: 502 `words_not_picked`, another bad request, an unreadable answer (AC-17).
  notPicked,
}

class PdfWordsException implements Exception {
  final PdfWordsError error;
  final String detail;
  PdfWordsException(this.error, this.detail);

  @override
  String toString() => 'PdfWordsException(${error.name}): $detail';
}

/// What the learner sees for a failed PDF import (AC-13, AC-16, AC-17), plus
/// the file messages the import flow shows before the Worker is asked (T15).
abstract final class PdfImportMessages {
  static const noEnglish = 'No English text found on these pages.';
  static const tooManyImports = 'Too many PDF imports. Wait a few minutes and try again.';
  static const notPicked = "The words couldn't be picked. Try again from the + button.";
  static const tooLong = "The AI's answer didn't fit. Lower the maximum or choose fewer pages and try again.";
  static const timedOut = 'The AI took too long. Choose fewer pages or a lower maximum and try again.';
  static const tooMuchText = 'These pages hold too much for one import. Choose fewer pages.';
  static const noConnection = 'No connection. Check the internet and try again.';
  static const tooLarge = 'This file is too large. The largest PDF accepted is 50 MB.';
  static const cannotOpen = "Can't open this PDF.";
  static const passwordProtected = 'This PDF is password-protected.';
  static const noText = 'This PDF has no text to read — for paper pages use Get words from photo.';
}

/// One word of the Worker's answer; [highlight] marks the learner's own,
/// [inCollection] a highlight already in the collection (AC-21).
class PdfPickedWord {
  final String word;
  final String translation;
  final String definition;
  final String context;

  /// The word as [context] writes it, when the Worker knew it (gap-read
  /// word forms, owner 2026-11-28).
  final String? form;
  final bool highlight;
  final bool inCollection;

  const PdfPickedWord({
    required this.word,
    required this.translation,
    required this.definition,
    required this.context,
    this.form,
    required this.highlight,
    required this.inCollection,
  });
}

class PdfWordsResult {
  final List<PdfPickedWord> words;
  final String model;
  final Duration aiDuration;
  final int inputTokens;
  final int outputTokens;

  const PdfWordsResult({
    required this.words,
    required this.model,
    required this.aiDuration,
    required this.inputTokens,
    required this.outputTokens,
  });
}

/// Asks the Worker's POST /pdf/words to pick words from the text of the chosen
/// PDF pages and the learner's highlights. A response is complete or a
/// [PdfWordsException] — never a partial list, never a retry.
class PdfWordsService {
  /// The Worker answers by 110 s; the app gives up at 120 s.
  static const defaultTimeout = Duration(seconds: 120);

  final http.Client _client;
  final Duration _timeout;

  PdfWordsService({http.Client? client, Duration timeout = defaultTimeout})
      : _client = client ?? http.Client(),
        _timeout = timeout;

  Future<PdfWordsResult> pickWords({
    required String text,
    required List<({String text, String sentence})> highlights,
    required String rules,
    required String level,
    required int maximum,
    required List<String> collectionWords,
  }) async {
    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('${VocabApiConfig.baseUrl}/pdf/words'),
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'x-app-secret': VocabApiConfig.appSecret,
            },
            body: jsonEncode({
              'text': text,
              'highlights': [
                for (final h in highlights) {'text': h.text, 'sentence': h.sentence},
              ],
              'rules': rules,
              // The Worker accepts a1–c2 only.
              'level': level.toLowerCase(),
              'maximum': maximum,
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
      debugPrint('pdf words: status ${response.statusCode} ${response.body}');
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
              highlight: item['highlight'] as bool,
              inCollection: item['inCollection'] as bool,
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

  /// The outcome of a non-200 answer, by its status and the contract's `code`.
  static PdfWordsError _errorOf(http.Response response) {
    String? code;
    var error = '';
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map) {
        code = body['code'] is String ? body['code'] as String : null;
        error = body['error'] is String ? body['error'] as String : '';
      }
    } catch (_) {}
    switch (response.statusCode) {
      case 422:
        return PdfWordsError.noEnglish;
      case 429:
        return PdfWordsError.tooManyImports;
      case 413:
        return PdfWordsError.tooMuchText;
      case 504:
        return PdfWordsError.timedOut;
    }
    if (code == 'reply_too_long') return PdfWordsError.tooLong;
    if (code == 'ai_timeout') return PdfWordsError.timedOut;
    // The Worker's size bounds (vocab-photo-api/src/pdf/prompt.ts validatePdfRequest).
    if (code == 'bad_request' && (error.startsWith('text must') || error.startsWith('highlights must'))) {
      return PdfWordsError.tooMuchText;
    }
    return PdfWordsError.notPicked;
  }
}
