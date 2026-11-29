import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/vocab_api_config.dart';
import 'page_snapshot.dart';

/// Why a read failed: the Worker refused (429/5xx) or could not be reached
/// or understood (offline). Only [Gone] means the page is gone (sad section 8).
enum FailKind { refused, offline }

sealed class PageResult<T> {
  const PageResult();
}

class Read<T> extends PageResult<T> {
  final T value;
  const Read(this.value);
}

/// 404 with `code: "gone"`, and nothing else.
class Gone<T> extends PageResult<T> {
  const Gone();
}

class Failed<T> extends PageResult<T> {
  final FailKind kind;
  const Failed(this.kind);
}

/// What the feed answers with a cursor.
sealed class FeedAnswer {
  const FeedAnswer();
}

class FeedDelta extends FeedAnswer {
  final int rev;
  final List<FeedCell> cells;
  final List<Map<String, dynamic>> rows;
  final List<String> deleted;
  final List<PageSource> sources;
  final List<PageDialogue> dialogues;
  final List<String> removedDialogues;
  const FeedDelta({
    required this.rev,
    this.cells = const [],
    this.rows = const [],
    this.deleted = const [],
    this.sources = const [],
    this.dialogues = const [],
    this.removedDialogues = const [],
  });

  bool get isEmpty =>
      cells.isEmpty &&
      rows.isEmpty &&
      deleted.isEmpty &&
      sources.isEmpty &&
      dialogues.isEmpty &&
      removedDialogues.isEmpty;
}

class FeedCell {
  final String rowId;
  final String field;
  final String value;
  final int rev;
  const FeedCell(this.rowId, this.field, this.value, this.rev);
}

/// The cursor is from before a republish: read the whole page again.
class FeedReload extends FeedAnswer {
  final int rev;
  const FeedReload(this.rev);
}

/// Reads a shared page: the whole page, its change feed and its pictures.
/// All routes are public (the link is the credential).
class SharedPageClient {
  SharedPageClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl =
            (baseUrl ?? VocabApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);

  Future<PageResult<PageSnapshot>> readPage(String id) => _getJson(
        '/s/$id/changes',
        (j) => j['full'] == true ? PageSnapshot.fromJson(j) : null,
      );

  Future<PageResult<FeedAnswer>> readFeed(String id, int since) => _getJson(
        '/s/$id/changes?since=$since',
        (j) {
          if (j['reload'] == true) return FeedReload((j['rev'] as num).toInt());
          List<Map<String, dynamic>> maps(String key) => [
                for (final e in (j[key] as List? ?? const []))
                  Map<String, dynamic>.from(e as Map)
              ];
          return FeedDelta(
            rev: (j['rev'] as num).toInt(),
            cells: [
              for (final c in maps('cells'))
                FeedCell(c['rowId'] as String, c['field'] as String,
                    c['value'] as String, (c['rev'] as num).toInt()),
            ],
            rows: maps('rows'),
            deleted: [for (final d in maps('deleted')) d['rowId'] as String],
            sources: [
              for (final s in maps('sources'))
                PageSource.fromJson({'kind': 'photo', 'arrived': true, ...s}),
            ],
            dialogues: [
              for (final d in maps('dialogues')) PageDialogue.fromJson(d)
            ],
            removedDialogues: [
              for (final d in (j['removedDialogues'] as List? ?? const []))
                d as String
            ],
          );
        },
      );

  Future<PageResult<Uint8List>> photoBytes(String id, String sourceId) =>
      _getBytes('/s/$id/sources/$sourceId');

  Future<PageResult<Uint8List>> scenePictureBytes(
          String id, String dialogueId) =>
      _getBytes('/s/$id/dialogues/$dialogueId/picture');

  Future<PageResult<T>> _getJson<T>(
    String path,
    T? Function(Map<String, dynamic>) parse,
  ) async {
    final res = await _get<T>(path);
    if (res.failure != null) return res.failure!;
    try {
      final j = jsonDecode(utf8.decode(res.response!.bodyBytes));
      final value = parse(Map<String, dynamic>.from(j as Map));
      if (value == null) return Failed<T>(FailKind.offline);
      return Read<T>(value);
    } catch (_) {
      return Failed<T>(FailKind.offline);
    }
  }

  Future<PageResult<Uint8List>> _getBytes(String path) async {
    final res = await _get<Uint8List>(path);
    if (res.failure != null) return res.failure!;
    return Read<Uint8List>(res.response!.bodyBytes);
  }

  Future<({http.Response? response, PageResult<T>? failure})> _get<T>(
      String path) async {
    final http.Response response;
    try {
      response =
          await _client.get(Uri.parse('$_baseUrl$path')).timeout(_timeout);
    } catch (_) {
      return (response: null, failure: Failed<T>(FailKind.offline));
    }
    final code = response.statusCode;
    if (code == 200) return (response: response, failure: null);
    if (code == 404 && _isGone(response)) {
      return (response: null, failure: Gone<T>());
    }
    if (code == 429 || code >= 500) {
      return (response: null, failure: Failed<T>(FailKind.refused));
    }
    return (response: null, failure: Failed<T>(FailKind.offline));
  }

  bool _isGone(http.Response r) {
    try {
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      return j is Map && j['code'] == 'gone';
    } catch (_) {
      return false;
    }
  }
}
