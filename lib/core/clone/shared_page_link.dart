import '../../config/vocab_api_config.dart';

final RegExp _idPattern = RegExp(r'^[A-Za-z0-9-]{1,64}$');

/// Maps a string or [Uri] to a shared page id, or null when it is not a
/// shared page of this app. Accepts `https://<worker host>/s/<id>` (host in
/// any case, trailing slash, query, fragment) and `vocabapp://open/s/<id>`.
String? sharedPageIdFromLink(Object? link, {String? baseUrl}) {
  final Uri? uri;
  if (link is Uri) {
    uri = link;
  } else if (link is String) {
    uri = Uri.tryParse(link.trim());
  } else {
    return null;
  }
  if (uri == null) return null;

  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase();
  if (scheme == 'vocabapp') {
    if (host != 'open') return null;
  } else if (scheme == 'https') {
    final worker = Uri.tryParse(baseUrl ?? VocabApiConfig.baseUrl);
    if (worker == null || worker.host.isEmpty) return null;
    if (host != worker.host.toLowerCase()) return null;
    if (uri.hasPort && uri.port != 443) return null;
  } else {
    return null;
  }

  final segments = uri.pathSegments;
  final parts = segments.isNotEmpty && segments.last.isEmpty
      ? segments.sublist(0, segments.length - 1)
      : segments;
  if (parts.length != 2 || parts[0] != 's') return null;
  final id = parts[1];
  return _idPattern.hasMatch(id) ? id : null;
}
