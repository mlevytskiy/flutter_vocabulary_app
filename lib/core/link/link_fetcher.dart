// The checked HTTP probe for a pasted web link (words-from-link L2, ADR-0002):
// Google file links rewritten to their PDF export first (ADR-0003), redirects
// followed by hand with every hop checked by name and by resolved address
// (AC-05), the body streamed and cut at 50 MB (AC-07), PDF told by its first
// bytes (AC-03), Google sign-in → not shared (AC-06), one Drive virus-scan
// confirm followed (AC-17), time limits and cancel (AC-07, AC-11).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'link_rules.dart';

/// Stops a running [LinkFetcher.probe] (AC-11).
class CancelToken {
  final _done = Completer<void>();

  bool get isCancelled => _done.isCompleted;
  Future<void> get whenCancelled => _done.future;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// What a link sends.
sealed class LinkProbe {
  const LinkProbe();
}

/// A PDF: its [bytes], a file [name] and the address a source keeps
/// ([keepUrl], ADR-0006: canonical for Google files, else the final address).
final class LinkPdf extends LinkProbe {
  const LinkPdf(this.bytes, this.name, this.keepUrl);
  final Uint8List bytes;
  final String name;
  final String keepUrl;
}

/// An HTML page at [finalUrl], to be read in the hidden WebView within the
/// [remaining] page budget.
final class LinkPage extends LinkProbe {
  const LinkPage(this.finalUrl, this.remaining);
  final Uri finalUrl;
  final Duration remaining;
}

enum LinkFailureKind { unsafe, notShared, notPdfDrive, driveBlocked, tooLarge, timedOut, cannotOpen, cancelled }

final class LinkFailure extends LinkProbe {
  const LinkFailure(this.kind);
  final LinkFailureKind kind;
}

/// Most redirects one probe follows.
const linkMaxRedirects = 10;

/// Most bytes of a Google HTML answer read to look for a confirm step.
const _maxHtmlBytes = 2 * 1024 * 1024;

class _Stopped implements Exception {
  const _Stopped(this.kind);
  final LinkFailureKind kind;
}

class LinkFetcher {
  LinkFetcher({
    http.Client? client,
    Future<List<InternetAddress>> Function(String host)? resolve,
    this.downloadLimit = const Duration(seconds: 60),
    this.pageLimit = const Duration(seconds: 30),
    this.maxBytes = 50 * 1024 * 1024,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _resolve = resolve ?? InternetAddress.lookup;

  final http.Client _client;
  final bool _ownsClient;
  final Future<List<InternetAddress>> Function(String host) _resolve;
  final Duration downloadLimit;
  final Duration pageLimit;
  final int maxBytes;

  /// Closes the HTTP client when this fetcher created it; a passed client
  /// stays open (its owner closes it).
  void close() {
    if (_ownsClient) _client.close();
  }

  /// Opens [link] and says what it sends. Never throws.
  Future<LinkProbe> probe(Uri link, {CancelToken? cancel}) async {
    if (cancel?.isCancelled ?? false) return const LinkFailure(LinkFailureKind.cancelled);
    final run = _Run(this, cancel);
    try {
      return await run.go(link);
    } on _Stopped catch (e) {
      return LinkFailure(e.kind);
    } on http.RequestAbortedException {
      return LinkFailure(run.stopReason ?? LinkFailureKind.cannotOpen);
    } catch (_) {
      return LinkFailure(run.stopReason ?? LinkFailureKind.cannotOpen);
    } finally {
      run.dispose();
    }
  }
}

class _Run {
  _Run(this.f, CancelToken? cancel) {
    _pageTimer = Timer(f.pageLimit, () => _stop(LinkFailureKind.timedOut));
    _downloadTimer = Timer(f.downloadLimit, () => _stop(LinkFailureKind.timedOut));
    cancel?.whenCancelled.then((_) => _stop(LinkFailureKind.cancelled));
  }

  final LinkFetcher f;
  final _abort = Completer<void>();
  final _clock = Stopwatch()..start();
  late final Timer _pageTimer;
  late final Timer _downloadTimer;
  LinkFailureKind? stopReason;
  StreamIterator<List<int>>? _body;

  void _stop(LinkFailureKind kind) {
    if (_abort.isCompleted) return;
    stopReason = kind;
    _abort.complete();
  }

  void dispose() {
    _pageTimer.cancel();
    _downloadTimer.cancel();
    _closeBody();
    if (!_abort.isCompleted) _abort.complete(); // aborts any request still open
  }

  void _closeBody() {
    final b = _body;
    _body = null;
    if (b != null) unawaited(b.cancel());
  }

  /// [future], or [_Stopped] as soon as the run is cancelled or out of time.
  Future<T> _race<T>(Future<T> future) {
    if (_abort.isCompleted) throw _Stopped(stopReason!);
    return Future.any<T>([
      future,
      _abort.future.then<T>((_) => throw _Stopped(stopReason ?? LinkFailureKind.cancelled)),
    ]);
  }

  Future<bool> _isSafe(Uri url) async {
    if (!isPublicWebAddress(url.toString())) return false;
    var host = url.host;
    if (host.startsWith('[') && host.endsWith(']')) host = host.substring(1, host.length - 1);
    final List<InternetAddress> addresses;
    try {
      addresses = await _race(f._resolve(host));
    } on _Stopped {
      rethrow;
    } catch (_) {
      throw const _Stopped(LinkFailureKind.cannotOpen);
    }
    if (addresses.isEmpty) throw const _Stopped(LinkFailureKind.cannotOpen);
    return addresses.every((a) => isPublicIp(a.rawAddress));
  }

  static bool _isSignIn(Uri u) => u.host.toLowerCase() == 'accounts.google.com' || u.path.contains('ServiceLogin');

  Future<LinkProbe> go(Uri link) async {
    final googleId = googleFileId(link);
    final googleKind = googleFileKind(link);
    final keepGoogle = googleId == null ? null : canonicalGoogleUrl(googleId, googleKind!);
    var url = googleExportUri(link) ?? link;
    var redirects = 0;
    var confirms = 0;

    while (true) {
      if (!await _isSafe(url)) return const LinkFailure(LinkFailureKind.unsafe);
      final req = http.AbortableRequest('GET', url, abortTrigger: _abort.future)..followRedirects = false;
      final res = await _race(f._client.send(req));
      _body = StreamIterator(res.stream);

      if (res.isRedirect || const {301, 302, 303, 307, 308}.contains(res.statusCode)) {
        _closeBody();
        final location = res.headers['location'];
        if (location == null || location.isEmpty) return const LinkFailure(LinkFailureKind.cannotOpen);
        final next = url.resolve(location);
        // A sign-in page means "not shared" only for a Google file (AC-06).
        if (_isSignIn(next)) {
          return LinkFailure(googleId != null ? LinkFailureKind.notShared : LinkFailureKind.cannotOpen);
        }
        if (++redirects > linkMaxRedirects) return const LinkFailure(LinkFailureKind.cannotOpen);
        url = next;
        continue;
      }
      if (res.statusCode < 200 || res.statusCode > 299) {
        final private = googleId != null && (res.statusCode == 401 || res.statusCode == 403);
        return LinkFailure(private ? LinkFailureKind.notShared : LinkFailureKind.cannotOpen);
      }

      final type = (res.headers['content-type'] ?? '').toLowerCase();
      final bytes = BytesBuilder(copy: false);
      // Read until there are enough bytes to tell a PDF.
      while (bytes.length < 5 && await _race(_body!.moveNext())) {
        bytes.add(_body!.current);
        if (bytes.length > f.maxBytes) return const LinkFailure(LinkFailureKind.tooLarge);
      }
      final head = bytes.toBytes();
      final isPdf = head.length >= 5 && ascii.decode(head.sublist(0, 5), allowInvalid: true) == '%PDF-';

      if (isPdf) {
        _pageTimer.cancel(); // a download has the download limit
        final all = await _readAll(bytes);
        if (all == null) return const LinkFailure(LinkFailureKind.tooLarge);
        return LinkPdf(all, _name(res.headers['content-disposition'], url), keepGoogle ?? url.toString());
      }
      final isHtml = type.contains('text/html') || type.contains('application/xhtml');
      if (isHtml && googleId == null) {
        _closeBody();
        final left = f.pageLimit - _clock.elapsed;
        return LinkPage(url, left.isNegative ? Duration.zero : left);
      }
      if (isHtml) {
        // Past one confirm, any HTML answer is Drive refusing (AC-17).
        if (confirms > 0) return const LinkFailure(LinkFailureKind.driveBlocked);
        final html = await _readHtml(bytes);
        final confirm = googleKind == GoogleFileKind.drive ? driveConfirmUri(html, url) : null;
        if (confirm == null) return const LinkFailure(LinkFailureKind.notShared);
        confirms++;
        _closeBody();
        url = confirm;
        continue;
      }
      if (googleKind == GoogleFileKind.drive) return const LinkFailure(LinkFailureKind.notPdfDrive);
      return const LinkFailure(LinkFailureKind.cannotOpen);
    }
  }

  /// The rest of the body after [bytes], or null past maxBytes.
  Future<Uint8List?> _readAll(BytesBuilder bytes) async {
    if (bytes.length > f.maxBytes) return null;
    while (await _race(_body!.moveNext())) {
      bytes.add(_body!.current);
      if (bytes.length > f.maxBytes) return null;
    }
    return bytes.takeBytes();
  }

  /// At most 2 MB of an HTML answer, as text.
  Future<String> _readHtml(BytesBuilder bytes) async {
    while (bytes.length < _maxHtmlBytes && await _race(_body!.moveNext())) {
      bytes.add(_body!.current);
    }
    final b = bytes.takeBytes();
    return utf8.decode(b.length > _maxHtmlBytes ? b.sublist(0, _maxHtmlBytes) : b, allowMalformed: true);
  }
}

final _filenameStar = RegExp(r"""filename\*\s*=\s*([^']*)'[^']*'([^;]+)""", caseSensitive: false);
final _filename = RegExp(r'''filename\s*=\s*(?:"([^"]*)"|([^;]+))''', caseSensitive: false);

/// A download's file name: content-disposition filename, else the last path
/// segment, else the host.
String _name(String? disposition, Uri url) {
  if (disposition != null) {
    final star = _filenameStar.firstMatch(disposition);
    if (star != null) {
      try {
        final n = Uri.decodeComponent(star.group(2)!.trim()).trim();
        if (n.isNotEmpty) return n;
      } on ArgumentError {
        // fall through to the plain filename
      }
    }
    final m = _filename.firstMatch(disposition);
    final n = (m?.group(1) ?? m?.group(2))?.trim();
    if (n != null && n.isNotEmpty) return n;
  }
  final segs = url.pathSegments.where((s) => s.isNotEmpty);
  if (segs.isNotEmpty) return segs.last;
  return url.host;
}
