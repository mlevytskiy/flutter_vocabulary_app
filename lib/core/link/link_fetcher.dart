// The checked HTTP probe for a pasted web link (words-from-link L2, ADR-0002):
// Google file links rewritten to their PDF export first (ADR-0003), redirects
// followed by hand with every hop checked by name and by resolved address
// (AC-05), the body streamed and cut at 50 MB (AC-07), PDF told by its first
// bytes (AC-03), Google sign-in → not shared (AC-06), one Drive virus-scan
// confirm followed (AC-17), time limits and cancel (AC-07, AC-11). Tables
// (words-from-table W3, ADR-0001) are told before the PDF route: Sheets,
// published sheets and Drive files Google points to a spreadsheet are read
// as their CSV export, CSV answers as a table (5 MB cap), Excel refused.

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

/// A table (CSV): its [bytes], a [name] (the file name without `.csv` and,
/// for a Sheet, without its ` - <tab>` part; else the host) and the address a
/// source keeps ([keepUrl]: `https://docs.google.com/spreadsheets/d/<id>` for
/// a Sheet, the `…/pubhtml` page with its gid for a published sheet, else the
/// final address) and the response's [charset] (the
/// content-type's `charset=`, null when it names none).
final class LinkTable extends LinkProbe {
  const LinkTable(this.bytes, this.name, this.keepUrl, {this.charset});
  final Uint8List bytes;
  final String name;
  final String keepUrl;
  final String? charset;
}

/// An HTML page at [finalUrl], to be read in the hidden WebView within the
/// [remaining] page budget.
final class LinkPage extends LinkProbe {
  const LinkPage(this.finalUrl, this.remaining);
  final Uri finalUrl;
  final Duration remaining;
}

enum LinkFailureKind {
  unsafe,
  notShared,
  notPdfDrive,
  driveBlocked,
  tooLarge,
  timedOut,
  cannotOpen,
  cancelled,

  /// words-from-table AC-07: an Excel file (.xlsx / .xls).
  excel,

  /// words-from-table AC-06: a Sheet not shared, or a published sheet gone.
  sheetNotShared,

  /// words-from-table AC-07: a table download over [LinkFetcher.maxTableBytes].
  tableTooLarge,
}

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
    this.maxTableBytes = 5 * 1024 * 1024,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _resolve = resolve ?? InternetAddress.lookup;

  final http.Client _client;
  final bool _ownsClient;
  final Future<List<InternetAddress>> Function(String host) _resolve;
  final Duration downloadLimit;
  final Duration pageLimit;
  final int maxBytes;

  /// Most bytes of a table download (words-from-table AC-07).
  final int maxTableBytes;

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
    final published = googleTableUri(link) != null && googleId == null;
    var keepGoogle = googleId == null ? null : canonicalGoogleUrl(googleId, googleKind!);
    if (published) keepGoogle = publishedSheetPage(link).toString();
    // A Sheet (or published sheet) is fetched as CSV; a Drive file becomes one
    // when Google points it to a spreadsheet (ADR-0001).
    var sheet = googleKind == GoogleFileKind.spreadsheets || published;
    var url = googleTableUri(link) ?? googleExportUri(link) ?? link;
    var redirects = 0;
    var confirms = 0;

    // Point the run at the CSV export of Sheet [id] (a Drive file Google
    // points to a spreadsheet).
    void toSheet(String id, Uri pointer) {
      sheet = true;
      keepGoogle = canonicalGoogleUrl(id, GoogleFileKind.spreadsheets);
      url = googleTableUri(pointer) ?? googleTableUri(Uri.parse(keepGoogle!))!;
    }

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
          if (sheet) return const LinkFailure(LinkFailureKind.sheetNotShared);
          return LinkFailure(googleId != null ? LinkFailureKind.notShared : LinkFailureKind.cannotOpen);
        }
        if (++redirects > linkMaxRedirects) return const LinkFailure(LinkFailureKind.cannotOpen);
        if (googleKind == GoogleFileKind.drive && !sheet && googleFileKind(next) == GoogleFileKind.spreadsheets) {
          toSheet(googleFileId(next)!, next);
          continue;
        }
        url = next;
        continue;
      }
      if (res.statusCode < 200 || res.statusCode > 299) {
        if (sheet && res.statusCode >= 400 && res.statusCode <= 499) {
          return const LinkFailure(LinkFailureKind.sheetNotShared);
        }
        final private = googleId != null && (res.statusCode == 401 || res.statusCode == 403);
        return LinkFailure(private ? LinkFailureKind.notShared : LinkFailureKind.cannotOpen);
      }

      final type = (res.headers['content-type'] ?? '').toLowerCase();
      final disposition = res.headers['content-disposition'];
      final fileName = _name(disposition, url).toLowerCase();
      // Tables before the PDF route (ADR-0001). A .csv name or a CSV type
      // wins: servers often send CSV as vnd.ms-excel. An Excel type is
      // Excel under any other name, or with no name when the bytes are not
      // text.
      final csv = type.contains('text/csv') || type.contains('application/csv') || fileName.endsWith('.csv');
      final excelType = type.contains('spreadsheetml.sheet') || type.contains('vnd.ms-excel');
      final table = BytesBuilder(copy: false);
      if (!csv) {
        if (fileName.endsWith('.xlsx') || fileName.endsWith('.xls')) return const LinkFailure(LinkFailureKind.excel);
        if (excelType) {
          final segs = url.pathSegments.where((s) => s.isNotEmpty);
          final named = _dispositionName(disposition) != null || (segs.isNotEmpty && segs.last.contains('.'));
          if (named) return const LinkFailure(LinkFailureKind.excel);
          while (table.length < 512 && await _race(_body!.moveNext())) {
            table.add(_body!.current);
          }
          if (!_looksLikeText(table.toBytes())) return const LinkFailure(LinkFailureKind.excel);
        }
      }
      if (csv || excelType) {
        _pageTimer.cancel(); // a download has the download limit
        final all = await _readAll(table, f.maxTableBytes);
        if (all == null) return const LinkFailure(LinkFailureKind.tableTooLarge);
        return LinkTable(all, _tableName(disposition, link, sheet: sheet), keepGoogle ?? url.toString(),
            charset: _charset.firstMatch(type)?.group(1)?.trim());
      }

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
        final all = await _readAll(bytes, f.maxBytes);
        if (all == null) return const LinkFailure(LinkFailureKind.tooLarge);
        return LinkPdf(all, _name(disposition, url), keepGoogle ?? url.toString());
      }
      final isHtml = type.contains('text/html') || type.contains('application/xhtml');
      // A Sheet's export that answers with a page is not shared (AC-06).
      if (isHtml && sheet) return const LinkFailure(LinkFailureKind.sheetNotShared);
      if (isHtml && googleId == null) {
        _closeBody();
        final left = f.pageLimit - _clock.elapsed;
        return LinkPage(url, left.isNegative ? Duration.zero : left);
      }
      if (isHtml) {
        // Past one confirm, any HTML answer is Drive refusing (AC-17).
        if (confirms > 0) return const LinkFailure(LinkFailureKind.driveBlocked);
        final html = await _readHtml(bytes);
        final sheetId = googleKind == GoogleFileKind.drive ? driveSheetIdIn(html, googleId!) : null;
        if (sheetId != null) {
          _closeBody();
          toSheet(sheetId, Uri.parse(canonicalGoogleUrl(sheetId, GoogleFileKind.spreadsheets)));
          continue;
        }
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

  /// The rest of the body after [bytes], or null past [limit] bytes.
  Future<Uint8List?> _readAll(BytesBuilder bytes, int limit) async {
    if (bytes.length > limit) return null;
    while (await _race(_body!.moveNext())) {
      bytes.add(_body!.current);
      if (bytes.length > limit) return null;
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

/// The file name in a content-disposition header (RFC 5987 `filename*`
/// first), or null.
String? _dispositionName(String? disposition) {
  if (disposition == null) return null;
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
  return n != null && n.isNotEmpty ? n : null;
}

/// A download's file name: content-disposition filename, else the last path
/// segment, else the host.
String _name(String? disposition, Uri url) {
  final n = _dispositionName(disposition);
  if (n != null) return n;
  final segs = url.pathSegments.where((s) => s.isNotEmpty);
  if (segs.isNotEmpty) return segs.last;
  return url.host;
}

/// False for an Excel file's start (a zip or an OLE file) or bytes with a
/// NUL outside UTF-16 text; else true.
bool _looksLikeText(Uint8List b) {
  bool starts(List<int> magic) {
    if (b.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (b[i] != magic[i]) return false;
    }
    return true;
  }

  if (starts(const [0x50, 0x4B, 0x03, 0x04]) || starts(const [0xD0, 0xCF, 0x11, 0xE0])) return false;
  if (starts(const [0xFF, 0xFE]) || starts(const [0xFE, 0xFF])) return true;
  return !b.contains(0);
}

final _charset = RegExp(r'charset\s*=\s*([^;]+)');

final _csvEnd = RegExp(r'\.csv$', caseSensitive: false);

/// A table's name: the content-disposition file name without `.csv` and, for
/// a Sheet ([sheet]), without the ` - <tab>` Google adds; else [link]'s host.
String _tableName(String? disposition, Uri link, {required bool sheet}) {
  var n = (_dispositionName(disposition) ?? '').replaceFirst(_csvEnd, '').trim();
  if (sheet) {
    final cut = n.lastIndexOf(' - ');
    if (cut > 0) n = n.substring(0, cut).trim();
  }
  return n.isEmpty ? link.host : n;
}
