// Pure rules for importing words from a web link (words-from-link L1): which
// addresses may be opened (AC-05), Google file links and their PDF export
// addresses (AC-02, AC-17, ADR-0003), the cleaned address a link source joins
// by (AC-13, ADR-0006), wall pages (AC-08) and paragraphs (AC-10). No network
// and no Flutter here.

import '../pdf/pdf_text_rules.dart';

/// Most characters of page text one import reads (AC-10), as for a PDF.
const linkTextLimit = pdfTextLimit;

// ---------------------------------------------------------------------------
// Public addresses (AC-05, ADR-0002)
// ---------------------------------------------------------------------------

final _badChars = RegExp(r'[\s\\\x00-\x1f\x7f]');

/// True when [text] is an http or https address of a public host: not a
/// phone file or another scheme, not localhost / *.local / *.localhost /
/// *.internal or a one-label name, and not a loopback, private, link-local,
/// CGNAT, unspecified or other non-public IPv4 or IPv6 literal, in any
/// numeric form (decimal 2130706433, hex 0x7f000001, octal 0177.0.0.1,
/// short 127.1). The host checked is the real one, after any user info.
bool isPublicWebAddress(String text) {
  final s = text.trim();
  if (s.isEmpty || _badChars.hasMatch(s)) return false;
  final uri = Uri.tryParse(s);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return false;
  if (!s.toLowerCase().startsWith('${uri.scheme}://')) return false;
  return _isPublicHost(uri.host);
}

// A host as a browser reads it: percent escapes decoded, full-width letters,
// digits and dots (。．｡) written as ASCII. Null when it has a control
// character or does not decode.
String? _browserHost(String rawHost) {
  String decoded;
  try {
    decoded = Uri.decodeComponent(rawHost);
  } on ArgumentError {
    return null;
  }
  final out = StringBuffer();
  for (final r in decoded.runes) {
    if (r < 0x20 || r == 0x7f || r == 0x25) return null; // control, %
    if (r == 0x3002 || r == 0xff0e || r == 0xff61) {
      out.write('.');
    } else if (r >= 0xff01 && r <= 0xff5e) {
      out.writeCharCode(r - 0xfee0);
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString().toLowerCase();
}

bool _isPublicHost(String rawHost) {
  if (rawHost.isEmpty) return false;
  if (rawHost.contains(':')) {
    final bytes = _parseIpv6(rawHost.toLowerCase());
    return bytes != null && _isPublicV6(bytes);
  }
  final decoded = _browserHost(rawHost);
  if (decoded == null || decoded.isEmpty || decoded.contains(':')) return false;
  var host = decoded;
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  if (host.isEmpty || host.contains('..')) return false;
  final labels = host.split('.');
  if (_isNumericPart(labels.last)) {
    // Ends in a number: the browser reads it as an IPv4 address, or refuses it.
    final v4 = _parseLenientIpv4(labels);
    return v4 != null && _isPublicV4(v4);
  }
  if (labels.length < 2) return false;
  if (host == 'localhost') return false;
  for (final suffix in const ['.localhost', '.local', '.internal', '.home.arpa']) {
    if (host.endsWith(suffix)) return false;
  }
  return true;
}

final _numericPart = RegExp(r'^(0x[0-9a-f]*|[0-9]+)$');

bool _isNumericPart(String part) => _numericPart.hasMatch(part);

int? _parseIpv4Number(String part) {
  if (part.isEmpty) return null;
  if (part.startsWith('0x')) {
    final hex = part.substring(2);
    return hex.isEmpty ? 0 : (hex.length > 8 ? null : int.tryParse(hex, radix: 16));
  }
  if (part.length > 1 && part.startsWith('0')) {
    final oct = part.substring(1);
    return oct.length > 11 || !RegExp(r'^[0-7]+$').hasMatch(oct) ? null : int.tryParse(oct, radix: 8);
  }
  return part.length > 10 || !RegExp(r'^[0-9]+$').hasMatch(part) ? null : int.tryParse(part);
}

// The WHATWG IPv4 host parser: 1 to 4 parts, each decimal, 0x hex or 0 octal;
// the last part fills the remaining bytes.
List<int>? _parseLenientIpv4(List<String> parts) {
  if (parts.isEmpty || parts.length > 4) return null;
  final nums = <int>[];
  for (final p in parts) {
    final n = _parseIpv4Number(p);
    if (n == null) return null;
    nums.add(n);
  }
  for (var i = 0; i < nums.length - 1; i++) {
    if (nums[i] > 255) return null;
  }
  final restBytes = 5 - nums.length;
  if (nums.last >= 1 << (8 * restBytes)) return null;
  var value = nums.last;
  for (var i = 0; i < nums.length - 1; i++) {
    value += nums[i] << (8 * (3 - i));
  }
  return [(value >> 24) & 255, (value >> 16) & 255, (value >> 8) & 255, value & 255];
}

List<int>? _parseStrictIpv4(String s) {
  final parts = s.split('.');
  if (parts.length != 4) return null;
  final out = <int>[];
  for (final p in parts) {
    if (!RegExp(r'^[0-9]{1,3}$').hasMatch(p)) return null;
    final n = int.parse(p);
    if (n > 255) return null;
    out.add(n);
  }
  return out;
}

List<int>? _parseIpv6(String s) {
  if (s.contains('%')) return null;
  try {
    return Uri.parseIPv6Address(s);
  } on FormatException {
    return null;
  }
}

bool _inV4(List<int> b, int a0, int a1, int a2, int prefix) {
  final ip = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];
  final net = (a0 << 24) | (a1 << 16) | (a2 << 8);
  final mask = prefix == 0 ? 0 : (0xffffffff << (32 - prefix)) & 0xffffffff;
  return (ip & mask) == (net & mask);
}

bool _isPublicV4(List<int> b) {
  const blocked = [
    [0, 0, 0, 8], // this network, 0.0.0.0
    [10, 0, 0, 8], // private
    [100, 64, 0, 10], // CGNAT
    [127, 0, 0, 8], // loopback
    [169, 254, 0, 16], // link-local
    [172, 16, 0, 12], // private
    [192, 0, 0, 24], // IETF protocol
    [192, 0, 2, 24], // documentation
    [192, 88, 99, 24], // 6to4 relay
    [192, 168, 0, 16], // private
    [198, 18, 0, 15], // benchmarking
    [198, 51, 100, 24], // documentation
    [203, 0, 113, 24], // documentation
    [224, 0, 0, 4], // multicast
    [240, 0, 0, 4], // reserved, broadcast
  ];
  for (final r in blocked) {
    if (_inV4(b, r[0], r[1], r[2], r[3])) return false;
  }
  return true;
}

bool _isPublicV6(List<int> b) {
  bool zeros(int from, int to) => b.sublist(from, to).every((x) => x == 0);
  // ::ffff:a.b.c.d (mapped) is the IPv4 address it carries.
  if (zeros(0, 10) && b[10] == 0xff && b[11] == 0xff) return _isPublicV4(b.sublist(12));
  // ::, ::1 and the old ::a.b.c.d form.
  if (zeros(0, 12)) return false;
  // 64:ff9b::/96 (NAT64) carries an IPv4 address; 64:ff9b:1::/48 is local.
  if (b[0] == 0 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b) {
    return zeros(4, 12) && _isPublicV4(b.sublist(12));
  }
  // 2002::/16 (6to4) carries an IPv4 address.
  if (b[0] == 0x20 && b[1] == 0x02) return _isPublicV4(b.sublist(2, 6));
  // 2001::/32 (Teredo) and 2001:db8::/32 (documentation).
  if (b[0] == 0x20 && b[1] == 0x01 && ((b[2] == 0 && b[3] == 0) || (b[2] == 0x0d && b[3] == 0xb8))) return false;
  // Only global unicast 2000::/3 is public; that leaves out fc00::/7
  // (unique-local), fe80::/10 (link-local), ff00::/8 (multicast) and the rest.
  return (b[0] & 0xe0) == 0x20;
}

/// True when a resolved address is public: [address] is its text
/// ("8.8.8.8", "::1") or its raw bytes (4 or 16, as `InternetAddress.rawAddress`).
bool isPublicIp(Object address) {
  List<int>? bytes;
  if (address is String) {
    final s = address.trim();
    bytes = s.contains(':') ? _parseIpv6(s) : _parseStrictIpv4(s);
  } else if (address is List<int>) {
    bytes = address;
  }
  if (bytes == null || bytes.any((x) => x < 0 || x > 255)) return false;
  if (bytes.length == 4) return _isPublicV4(bytes);
  if (bytes.length == 16) return _isPublicV6(bytes);
  return false;
}

// ---------------------------------------------------------------------------
// Google files (AC-02, AC-17, ADR-0003)
// ---------------------------------------------------------------------------

/// What a Google file link points at: a Slides deck, a Doc, a Sheet or a
/// Drive file.
enum GoogleFileKind { presentation, document, spreadsheets, drive }

final _googleId = RegExp(r'^[A-Za-z0-9_-]{15,}$');

({String id, GoogleFileKind kind})? _googleFile(Uri uri) {
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  final host = uri.host.toLowerCase();
  var segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  // A signed-in account adds /u/<n>/ after the kind or at the start.
  List<String> dropAccount(List<String> s, int at) =>
      s.length > at + 1 && s[at] == 'u' ? [...s.sublist(0, at), ...s.sublist(at + 2)] : s;
  String? queryId() {
    final id = uri.queryParameters['id'];
    return id != null && _googleId.hasMatch(id) ? id : null;
  }

  ({String id, GoogleFileKind kind})? drive(String? id) => id == null ? null : (id: id, kind: GoogleFileKind.drive);

  if (host == 'docs.google.com') {
    segs = dropAccount(segs, 0);
    if (segs.isEmpty) return null;
    if (segs.length == 1 && (segs[0] == 'uc' || segs[0] == 'open')) return drive(queryId());
    final kind = switch (segs[0]) {
      'presentation' => GoogleFileKind.presentation,
      'document' => GoogleFileKind.document,
      'spreadsheets' => GoogleFileKind.spreadsheets,
      _ => null,
    };
    if (kind == null) return null;
    segs = dropAccount(segs, 1);
    if (segs.length < 3 || segs[1] != 'd' || !_googleId.hasMatch(segs[2])) return null;
    return (id: segs[2], kind: kind);
  }
  if (host == 'drive.google.com') {
    segs = dropAccount(segs, 0);
    if (segs.length == 1 && (segs[0] == 'uc' || segs[0] == 'open')) return drive(queryId());
    if (segs.isNotEmpty && segs[0] == 'file') {
      segs = dropAccount(segs, 1);
      if (segs.length >= 3 && segs[1] == 'd' && _googleId.hasMatch(segs[2])) return drive(segs[2]);
    }
    return null;
  }
  if (host == 'drive.usercontent.google.com' && segs.length == 1 && segs[0] == 'download') {
    return drive(queryId());
  }
  return null;
}

/// The Google file id in [uri], or null when it is not a Slides, Docs,
/// Sheets or Drive file link.
String? googleFileId(Uri uri) => _googleFile(uri)?.id;

/// Which kind of Google file [uri] points at, or null.
GoogleFileKind? googleFileKind(Uri uri) => _googleFile(uri)?.kind;

/// Google's download-as-PDF address for a Google file link (Drive: the
/// download address; a Sheet: its CSV export), or null when [uri] is not one.
Uri? googleExportUri(Uri uri) {
  final f = _googleFile(uri);
  if (f == null) return null;
  return Uri.parse(switch (f.kind) {
    GoogleFileKind.presentation => 'https://docs.google.com/presentation/d/${f.id}/export/pdf',
    GoogleFileKind.document => 'https://docs.google.com/document/d/${f.id}/export?format=pdf',
    // A Sheet is a table: its CSV export, never PDF (words-from-table ADR-0001).
    GoogleFileKind.spreadsheets => googleTableUri(uri).toString(),
    GoogleFileKind.drive => 'https://drive.google.com/uc?export=download&id=${f.id}',
  });
}

// ---------------------------------------------------------------------------
// Google tables (words-from-table AC-01, AC-06, ADR-0001)
// ---------------------------------------------------------------------------

final _fragmentGid = RegExp(r'(?:^|[&?#])gid=(\d+)');

String? _gid(Uri uri) {
  final q = uri.queryParameters['gid'];
  if (q != null && RegExp(r'^\d+$').hasMatch(q)) return q;
  return _fragmentGid.firstMatch(uri.fragment)?.group(1);
}

// The id of a published sheet: docs.google.com/spreadsheets/d/e/<id>/pub
// (or /pubhtml), with or without /u/<n>/.
String? _publishedSheetId(Uri uri) {
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.host.toLowerCase() != 'docs.google.com') return null;
  var segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segs.length > 2 && segs[0] == 'u') segs = segs.sublist(2);
  if (segs.length > 3 && segs[0] == 'spreadsheets' && segs[1] == 'u') segs = [segs[0], ...segs.sublist(3)];
  if (segs.length != 5 || segs[0] != 'spreadsheets' || segs[1] != 'd' || segs[2] != 'e') return null;
  if (!_googleId.hasMatch(segs[3]) || !segs[4].startsWith('pub')) return null;
  return segs[3];
}

/// True when [uri] is a published Google sheet (`/spreadsheets/d/e/<id>/pub`).
bool isPublishedSheet(Uri uri) => _publishedSheetId(uri) != null;

/// The page to open for a published sheet — `pubhtml`, keeping gid and
/// single — or null for any other link (words-from-table review-7). The CSV
/// address ([googleTableUri]) is only for fetching.
Uri? publishedSheetPage(Uri uri) {
  final pub = _publishedSheetId(uri);
  if (pub == null) return null;
  final gid = _gid(uri);
  final single = uri.queryParameters['single'];
  final page = Uri.parse('https://docs.google.com/spreadsheets/d/e/$pub/pubhtml');
  return gid == null && single == null
      ? page
      : page.replace(queryParameters: {if (gid != null) 'gid': gid, if (single != null) 'single': single});
}

/// The CSV address of a Google Sheets link — `export?format=csv` with the
/// gid from the query or the `#gid=` fragment — or of a published sheet —
/// `pub?output=csv`, keeping gid and single. Null for any other link.
Uri? googleTableUri(Uri uri) {
  final gid = _gid(uri);
  final pub = _publishedSheetId(uri);
  if (pub != null) {
    final single = uri.queryParameters['single'];
    return Uri.parse('https://docs.google.com/spreadsheets/d/e/$pub/pub').replace(queryParameters: {
      'output': 'csv',
      if (gid != null) 'gid': gid,
      if (single != null) 'single': single,
    });
  }
  final f = _googleFile(uri);
  if (f == null || f.kind != GoogleFileKind.spreadsheets) return null;
  return Uri.parse('https://docs.google.com/spreadsheets/d/${f.id}/export')
      .replace(queryParameters: {'format': 'csv', if (gid != null) 'gid': gid});
}

/// [id] when the Drive answer [html] points to `docs.google.com/spreadsheets/d/<id>`
/// (the Drive file is a Google Sheet), else null.
String? driveSheetIdIn(String html, String id) {
  final link = RegExp('docs\\.google\\.com/spreadsheets/(?:u/\\d+/)?d/${RegExp.escape(id)}(?![A-Za-z0-9_-])');
  return link.hasMatch(html) ? id : null;
}

/// The address a Google file source keeps and opens (ADR-0006).
String canonicalGoogleUrl(String id, GoogleFileKind kind) => kind == GoogleFileKind.drive
    ? 'https://drive.google.com/file/d/$id'
    : 'https://docs.google.com/${kind.name}/d/$id';

final _form = RegExp(r'<form\b([^>]*)>(.*?)</form>', caseSensitive: false, dotAll: true);
final _input = RegExp(r'<input\b([^>]*)>', caseSensitive: false);
final _attr = RegExp(r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))''');
final _confirmHref = RegExp(r'''href\s*=\s*["']([^"']*confirm=[^"']*)["']''', caseSensitive: false);

Map<String, String> _attrs(String tag) => {
      for (final m in _attr.allMatches(tag))
        m.group(1)!.toLowerCase(): _unescape(m.group(2) ?? m.group(3) ?? m.group(4) ?? ''),
    };

String _unescape(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&#38;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>');

bool _isGoogleHost(Uri u) {
  final h = u.host.toLowerCase();
  return u.scheme == 'https' &&
      (h == 'google.com' || h.endsWith('.google.com') || h.endsWith('.googleusercontent.com'));
}

/// The "Download anyway" address on Google Drive's "can't scan this file for
/// viruses" page [html], fetched from [baseUri] (AC-17): the download form
/// with its hidden fields, or the older confirm link. Null when the page has
/// none, or when it points off Google.
Uri? driveConfirmUri(String html, Uri baseUri) {
  for (final f in _form.allMatches(html)) {
    final attrs = _attrs(f.group(1)!);
    final action = attrs['action'] ?? '';
    if (attrs['id'] != 'download-form' && !action.contains('download')) continue;
    final params = <String, String>{};
    for (final i in _input.allMatches(f.group(2)!)) {
      final a = _attrs(i.group(1)!);
      if (a['type']?.toLowerCase() == 'hidden' && a['name'] != null) params[a['name']!] = a['value'] ?? '';
    }
    final target = baseUri.resolve(action);
    if (!_isGoogleHost(target)) return null;
    return params.isEmpty ? target : target.replace(queryParameters: params);
  }
  final m = _confirmHref.firstMatch(html);
  if (m == null) return null;
  final target = baseUri.resolve(_unescape(m.group(1)!));
  return _isGoogleHost(target) ? target : null;
}

// ---------------------------------------------------------------------------
// Cleaned address and source key (AC-13, ADR-0006)
// ---------------------------------------------------------------------------

bool _isTracking(String key) {
  final k = key.toLowerCase();
  return k.startsWith('utm_') || k == 'fbclid' || k == 'gclid' || k == 'ref';
}

/// The address a link source is compared by (AC-13): host in lower case,
/// "www." dropped (nothing else), http and https equal (written https), the
/// default port, the part after #, utm_…, fbclid, gclid and ref parameters
/// and a trailing slash dropped. Text that is not a web address comes back
/// trimmed.
String cleanLinkAddress(String url) {
  final s = url.trim();
  final uri = Uri.tryParse(s);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) return s;
  var host = uri.host.toLowerCase();
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  if (host.startsWith('www.')) host = host.substring(4);
  if (host.contains(':')) host = '[$host]';
  final port = uri.hasPort && uri.port != 80 && uri.port != 443 ? ':${uri.port}' : '';
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  final kept = uri.query.split('&').where((p) {
    if (p.isEmpty) return false;
    final key = p.split('=').first;
    return !_isTracking(Uri.decodeQueryComponent(key));
  }).toList();
  final query = kept.isEmpty ? '' : '?${kept.join('&')}';
  return 'https://$host$port$path$query';
}

/// The key a link source joins by (ADR-0006): `google:<id>` for any Google
/// file link, else [cleanLinkAddress].
String linkSourceKey(String url) {
  final uri = Uri.tryParse(url.trim());
  final id = uri == null ? null : googleFileId(uri);
  return id != null ? 'google:$id' : cleanLinkAddress(url);
}

// ---------------------------------------------------------------------------
// Wall pages (AC-08)
// ---------------------------------------------------------------------------

/// Shorter main text than this can be a wall page.
const linkWallMaxChars = 500;

final _wallWords = RegExp(
  r'\b(cookies?|consent|accept all|sign[\s-]?in|log[\s-]?in|subscribe|subscription|'
  r'checking your browser|access denied|enable javascript|are you a robot)\b',
  caseSensitive: false,
);

/// True when a page's visible [mainText] is shorter than 500 characters and
/// has an English wall word (cookies, consent, sign in, subscribe, …): a
/// cookie, sign-in, pay or "checking your browser" wall, not an article.
bool looksLikeWall(String mainText) {
  final t = mainText.trim();
  return t.length < linkWallMaxChars && _wallWords.hasMatch(t);
}

// ---------------------------------------------------------------------------
// Paragraphs (AC-10)
// ---------------------------------------------------------------------------

final _heading = RegExp(r'^h[1-6]$');
const _droppedTags = {'figcaption', 'caption', 'pre', 'code'};

/// A page's visible text blocks (text and lower- or upper-case tag name) as
/// paragraphs: white space folded; a heading (h1–h6) is its own paragraph; a
/// block of fewer than 3 words that is not a heading joins the next one
/// (before a heading or at the end it stays on its own); captions and code
/// (figcaption, caption, pre, code) and empty blocks are left out.
List<String> linkParagraphs(List<({String text, String tag})> blocks) => linkParagraphsWithHeadings(blocks).paragraphs;

/// [linkParagraphs] and the numbers (1-based) of the paragraphs that are
/// headings (words-from-link L12, SCR-05 shows them in the title style).
({List<String> paragraphs, Set<int> headings}) linkParagraphsWithHeadings(List<({String text, String tag})> blocks) {
  final out = <String>[];
  final headings = <int>{};
  String? pending;
  void flush() {
    if (pending != null) out.add(pending!);
    pending = null;
  }

  for (final b in blocks) {
    final tag = b.tag.toLowerCase();
    if (_droppedTags.contains(tag)) continue;
    final text = cleanText(b.text);
    if (text.isEmpty) continue;
    if (_heading.hasMatch(tag)) {
      flush();
      out.add(text);
      headings.add(out.length);
      continue;
    }
    final joined = pending == null ? text : '$pending $text';
    if (wordCount(text, 0, text.length) < 3) {
      pending = joined;
    } else {
      pending = null;
      out.add(joined);
    }
  }
  flush();
  return (paragraphs: out, headings: headings);
}

int _chars(List<String> paragraphs, int first, int last) {
  var n = 0;
  for (var i = first - 1; i < last; i++) {
    n += paragraphs[i].length;
  }
  return n;
}

/// The paragraph range (1-based, both ends included) a page opens with: from
/// the first paragraph, as many as fit [limit] characters, at least one;
/// (0, 0) when there are none.
(int, int) paragraphRange(List<String> paragraphs, {int limit = linkTextLimit}) {
  if (paragraphs.isEmpty) return (0, 0);
  var total = 0;
  var last = 0;
  while (last < paragraphs.length && total + paragraphs[last].length <= limit) {
    total += paragraphs[last].length;
    last++;
  }
  return (1, last == 0 ? 1 : last);
}

/// A range first to last inside 1 to the paragraph count whose text is at
/// most [limit] characters.
bool isValidParagraphRange(int first, int last, List<String> paragraphs, {int limit = linkTextLimit}) =>
    first >= 1 && last <= paragraphs.length && first <= last && _chars(paragraphs, first, last) <= limit;
