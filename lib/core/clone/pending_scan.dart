import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../router/routes.dart';
import 'shared_page_link.dart';

part 'pending_scan.g.dart';

/// The shared page id a link or a scan handed in, until the notice host has
/// shown it (clone-shared-collection ADR-0005, sad §5). The camera path and
/// the scanner path end here.
@Riverpod(keepAlive: true)
class PendingScan extends _$PendingScan {
  @override
  String? build() => null;

  /// Stores [id] (already checked with [sharedPageIdFromLink]).
  void set(String id) => state = id;

  void clear() => state = null;
}

/// Where a handed-in id is stored; `App` points it at [pendingScanProvider]
/// before the router sees its first link.
void Function(String id) pendingScanSink = (_) {};

/// The location the learner was on, or Words on a cold start.
String Function() pendingScanEarlier = defaultPendingScanEarlier;

String defaultPendingScanEarlier() {
  try {
    final uri = appRouter.routerDelegate.currentConfiguration.uri;
    final path = uri.toString();
    if (path.isEmpty) return _words;
    if (path.startsWith('/s/') || uri.hasScheme) return _words;
    return path;
  } catch (_) {
    return _words;
  }
}

String get _words => const WordsRoute().location;

/// The `/s/:id` route's redirect: stores a valid [id] and sends the learner
/// back; a bad id sets nothing.
String pendingScanHandOff(String id) {
  final checked = sharedPageIdFromLink('vocabapp://open/s/${Uri.encodeComponent(id)}');
  if (checked != null) pendingScanSink(checked);
  return pendingScanEarlier();
}

/// The router's top-level redirect for links that arrive as whole URIs
/// (`vocabapp://open/s/<id>`, `https://<worker>/s/<id>`). Null for anything
/// else, so paths go on to their own routes.
String? pendingScanLinkRedirect(Uri uri) {
  if (!uri.hasScheme) return null;
  final id = sharedPageIdFromLink(uri);
  if (id == null) return null;
  pendingScanSink(id);
  return pendingScanEarlier();
}
