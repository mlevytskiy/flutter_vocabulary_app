// LinkFetcher (words-from-link L2): the checked HTTP probe against a local
// server. Every request goes to the loopback server through [_ToLocal]; the
// injected resolver says which address each name has, so the real address
// rules (link_rules.dart) decide what is public.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_vocabulary_app/core/link/link_fetcher.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:http/http.dart' as http;

const _docId = 'AAAAAAAAAAAAAAAAAAAA1';
const _privateDocId = 'BBBBBBBBBBBBBBBBBBBB2';
const _driveOnce = 'CCCCCCCCCCCCCCCCCCCC3';
const _driveTwice = 'DDDDDDDDDDDDDDDDDDDD4';
const _driveDocx = 'EEEEEEEEEEEEEEEEEEEE5';
const _driveThenPage = 'FFFFFFFFFFFFFFFFFFFF6';

final _pdf = utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n%%EOF\n');

String _confirmPage(String id) => '<html><body><p>Google Drive can\'t scan this file for viruses.</p>'
    '<form id="download-form" action="https://drive.usercontent.google.com/download" method="get">'
    '<input type="submit" value="Download anyway">'
    '<input type="hidden" name="id" value="$id">'
    '<input type="hidden" name="export" value="download">'
    '<input type="hidden" name="confirm" value="t">'
    '<input type="hidden" name="uuid" value="u-1"></form></body></html>';

/// Sends every request to the local server, keeping the path and query.
class _ToLocal extends http.BaseClient {
  _ToLocal(this.port);
  final int port;
  final _inner = http.Client();
  final seen = <Uri>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    seen.add(request.url);
    final to = request.url.replace(scheme: 'http', host: '127.0.0.1', port: port);
    final r =
        http.AbortableRequest(request.method, to, abortTrigger: request is http.Abortable ? request.abortTrigger : null)
          ..followRedirects = request.followRedirects
          ..maxRedirects = request.maxRedirects
          ..headers.addAll(request.headers);
    return _inner.send(r);
  }

  @override
  void close() => _inner.close();
}

Future<List<InternetAddress>> _resolve(String host) async {
  if (host == 'evil.test') return [InternetAddress('10.0.0.5')];
  final ip = InternetAddress.tryParse(host);
  if (ip != null) return [ip];
  return [InternetAddress('93.184.216.34')];
}

void main() {
  late HttpServer server;
  late _ToLocal client;
  late int port;

  LinkFetcher fetcher({
    Duration downloadLimit = const Duration(seconds: 60),
    Duration pageLimit = const Duration(seconds: 30),
    int maxBytes = 50 * 1024 * 1024,
  }) =>
      LinkFetcher(
          client: client, resolve: _resolve, downloadLimit: downloadLimit, pageLimit: pageLimit, maxBytes: maxBytes);

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    port = server.port;
    server.listen((req) async {
      final res = req.response;
      final path = req.uri.path;
      final q = req.uri.queryParameters;
      void redirect(String to, [int code = 302]) {
        res.statusCode = code;
        res.headers.set('location', to);
      }

      try {
        if (path == '/doc.pdf') {
          res.headers.contentType = ContentType('application', 'pdf');
          res.add(_pdf);
        } else if (path == '/get/lesson') {
          res.headers.contentType = ContentType('application', 'octet-stream');
          res.headers.set('content-disposition', 'attachment; filename="Lesson 3.pdf"');
          res.add(_pdf);
        } else if (path == '/typed') {
          res.headers.contentType = ContentType('application', 'pdf');
          res.add(_pdf);
        } else if (path == '/not-really.pdf') {
          res.headers.contentType = ContentType('application', 'pdf');
          res.write('<html>oops</html>');
        } else if (path == '/page') {
          res.headers.contentType = ContentType.html;
          res.write('<html><body><p>An article.</p></body></html>');
        } else if (path == '/members') {
          redirect('https://accounts.google.com/ServiceLogin?continue=https://forum.example.com/members');
        } else if (path == '/r1') {
          redirect('/r2', 301);
        } else if (path == '/r2') {
          redirect('https://www.example.org/page', 307);
        } else if (path == '/to-loopback') {
          redirect('http://127.0.0.1:$port/page');
        } else if (path == '/to-lan') {
          redirect('http://192.168.1.10/page');
        } else if (path.startsWith('/chain/')) {
          final n = int.parse(path.substring(7));
          if (n == 0) {
            res.headers.contentType = ContentType.html;
            res.write('<html></html>');
          } else {
            redirect('/chain/${n - 1}');
          }
        } else if (path.startsWith('/big/')) {
          final n = int.parse(path.substring(5));
          res.headers.contentType = ContentType('application', 'pdf');
          res.add(_pdf.take(5).toList());
          var left = n - 5;
          while (left > 0) {
            final c = left < 4096 ? left : 4096;
            res.add(List.filled(c, 0x20));
            left -= c;
          }
        } else if (path == '/slow-headers') {
          await Future<void>.delayed(const Duration(seconds: 3));
          res.headers.contentType = ContentType.html;
          res.write('<html></html>');
        } else if (path == '/slow-pdf') {
          res.headers.contentType = ContentType('application', 'pdf');
          res.add(_pdf.take(5).toList());
          await res.flush();
          for (var i = 0; i < 50; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            res.add([0x20]);
            await res.flush();
          }
        } else if (path == '/presentation/d/$_docId/export/pdf') {
          redirect('https://doc-0s-1a.googleusercontent.com/signed/abc?sig=xyz', 307);
        } else if (path == '/signed/abc') {
          res.headers.contentType = ContentType('application', 'pdf');
          res.headers.set('content-disposition', 'attachment; filename="Week 5 slides.pdf"');
          res.add(_pdf);
        } else if (path == '/document/d/$_privateDocId/export') {
          redirect(
              'https://accounts.google.com/ServiceLogin?continue=https://docs.google.com/document/d/$_privateDocId/export');
        } else if (path == '/uc') {
          final id = q['id'];
          if (id == _driveDocx) {
            redirect('https://drive.usercontent.google.com/download?id=$id&export=download', 303);
          } else {
            res.headers.contentType = ContentType.html;
            res.write(_confirmPage(id!));
          }
        } else if (path == '/download') {
          final id = q['id'];
          if (id == _driveDocx) {
            res.headers.contentType =
                ContentType('application', 'vnd.openxmlformats-officedocument.wordprocessingml.document');
            res.add(utf8.encode('PK\x03\x04 docx'));
          } else if (id == _driveThenPage && q['confirm'] == 't') {
            res.headers.contentType = ContentType.html;
            res.write('<html><body><p>Too many users have viewed or downloaded this file.</p></body></html>');
          } else if (id == _driveOnce && q['confirm'] == 't') {
            res.headers.contentType = ContentType('application', 'pdf');
            res.headers.set('content-disposition', 'attachment; filename="Big book.pdf"');
            res.add(_pdf);
          } else {
            res.headers.contentType = ContentType.html;
            res.write(_confirmPage(id!));
          }
        } else {
          res.statusCode = 404;
        }
        await res.close();
      } catch (_) {
        // the client went away
      }
    });
  });

  setUp(() {
    client = _ToLocal(port);
  });

  tearDown(() => client.close());

  tearDownAll(() => server.close(force: true));

  group('PDF and pages (AC-03)', () {
    test('a PDF with .pdf in its address carries bytes, name and the final address', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/doc.pdf?x=1'));
      expect(r, isA<LinkPdf>());
      final pdf = r as LinkPdf;
      expect(pdf.bytes, _pdf);
      expect(pdf.name, 'doc.pdf');
      expect(pdf.keepUrl, 'https://example.com/doc.pdf?x=1');
    });

    test('a PDF without .pdf is found by its first bytes; the name comes from content-disposition', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/get/lesson'));
      expect(r, isA<LinkPdf>());
      expect((r as LinkPdf).name, 'Lesson 3.pdf');
    });

    test('a PDF by content type takes the last path segment as its name', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/typed'));
      expect((r as LinkPdf).name, 'typed');
    });

    test('a PDF content type whose bytes are not %PDF- cannot be opened', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/not-really.pdf'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });

    test('an HTML answer is a page with its final address and the rest of the page budget', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/page'));
      expect(r, isA<LinkPage>());
      final page = r as LinkPage;
      expect(page.finalUrl, Uri.parse('https://example.com/page'));
      expect(page.remaining, lessThanOrEqualTo(const Duration(seconds: 30)));
      expect(page.remaining, greaterThan(const Duration(seconds: 25)));
    });

    test('a missing page cannot be opened', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/nothing'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });
  });

  group('redirects (AC-05)', () {
    test('a redirect chain is followed by hand to its final address', () async {
      final r = await fetcher().probe(Uri.parse('https://example.com/r1'));
      expect((r as LinkPage).finalUrl, Uri.parse('https://www.example.org/page'));
      expect(client.seen.map((u) => u.path), ['/r1', '/r2', '/page']);
    });

    test('a redirect to 127.0.0.1 or 192.168.x is unsafe and is not requested', () async {
      for (final p in ['/to-loopback', '/to-lan']) {
        client.seen.clear();
        final r = await fetcher().probe(Uri.parse('https://example.com$p'));
        expect((r as LinkFailure).kind, LinkFailureKind.unsafe, reason: p);
        expect(client.seen, hasLength(1), reason: p);
      }
    });

    test('a name that resolves to a private address is unsafe', () async {
      final r = await fetcher().probe(Uri.parse('https://evil.test/page'));
      expect((r as LinkFailure).kind, LinkFailureKind.unsafe);
      expect(client.seen, isEmpty);
    });

    test('a pasted address that is not public is unsafe', () async {
      for (final s in ['file:///sdcard/a.pdf', 'http://localhost/page', 'http://10.1.2.3/']) {
        final r = await fetcher().probe(Uri.parse(s));
        expect((r as LinkFailure).kind, LinkFailureKind.unsafe, reason: s);
      }
      expect(client.seen, isEmpty);
    });

    test('10 redirects are followed, 11 cannot be opened', () async {
      expect(await fetcher().probe(Uri.parse('https://example.com/chain/10')), isA<LinkPage>());
      final r = await fetcher().probe(Uri.parse('https://example.com/chain/11'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });
  });

  group('limits (AC-07, AC-11)', () {
    test('a download of exactly maxBytes is kept, one byte more is too large', () async {
      final ok = await fetcher(maxBytes: 20000).probe(Uri.parse('https://example.com/big/20000'));
      expect((ok as LinkPdf).bytes, hasLength(20000));
      final big = await fetcher(maxBytes: 20000).probe(Uri.parse('https://example.com/big/20001'));
      expect((big as LinkFailure).kind, LinkFailureKind.tooLarge);
    });

    test('a server that does not answer within the page budget timed out', () async {
      final sw = Stopwatch()..start();
      final r = await fetcher(pageLimit: const Duration(milliseconds: 300))
          .probe(Uri.parse('https://example.com/slow-headers'));
      expect((r as LinkFailure).kind, LinkFailureKind.timedOut);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('a download slower than the download limit timed out', () async {
      final sw = Stopwatch()..start();
      final r = await fetcher(downloadLimit: const Duration(milliseconds: 500))
          .probe(Uri.parse('https://example.com/slow-pdf'));
      expect((r as LinkFailure).kind, LinkFailureKind.timedOut);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('cancel stops a running download', () async {
      final token = CancelToken();
      final sw = Stopwatch()..start();
      Timer(const Duration(milliseconds: 300), token.cancel);
      final r = await fetcher().probe(Uri.parse('https://example.com/slow-pdf'), cancel: token);
      expect((r as LinkFailure).kind, LinkFailureKind.cancelled);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('a cancelled token sends nothing', () async {
      final token = CancelToken()..cancel();
      final r = await fetcher().probe(Uri.parse('https://example.com/page'), cancel: token);
      expect((r as LinkFailure).kind, LinkFailureKind.cancelled);
      expect(client.seen, isEmpty);
    });
  });

  group('Google files (AC-06, AC-17)', () {
    test('a Slides link downloads its PDF export and keeps the canonical address, not the signed host', () async {
      final r = await fetcher().probe(Uri.parse('https://docs.google.com/presentation/d/$_docId/edit#slide=id.p1'));
      expect(r, isA<LinkPdf>());
      final pdf = r as LinkPdf;
      expect(pdf.keepUrl, 'https://docs.google.com/presentation/d/$_docId');
      expect(pdf.name, 'Week 5 slides.pdf');
      expect(client.seen.first.path, '/presentation/d/$_docId/export/pdf');
    });

    test('a redirect to Google sign-in means the file is not shared', () async {
      final r = await fetcher().probe(Uri.parse('https://docs.google.com/document/d/$_privateDocId/edit'));
      expect((r as LinkFailure).kind, LinkFailureKind.notShared);
      expect(client.seen.where((u) => u.host == 'accounts.google.com'), isEmpty);
    });

    test('one virus-scan confirm is followed', () async {
      final r = await fetcher().probe(Uri.parse('https://drive.google.com/file/d/$_driveOnce/view?usp=sharing'));
      expect(r, isA<LinkPdf>());
      expect((r as LinkPdf).keepUrl, 'https://drive.google.com/file/d/$_driveOnce');
      expect(r.name, 'Big book.pdf');
    });

    test('a second virus-scan confirm means Drive blocks the download', () async {
      final r = await fetcher().probe(Uri.parse('https://drive.google.com/file/d/$_driveTwice/view'));
      expect((r as LinkFailure).kind, LinkFailureKind.driveBlocked);
    });

    test('after one confirm, an HTML answer without a confirm form means Drive blocks the download', () async {
      final r = await fetcher().probe(Uri.parse('https://drive.google.com/file/d/$_driveThenPage/view'));
      expect((r as LinkFailure).kind, LinkFailureKind.driveBlocked);
    });

    test('a sign-in redirect from a link that is not a Google file cannot be opened', () async {
      final r = await fetcher().probe(Uri.parse('https://forum.example.com/members'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });

    test('a Drive file of another type is not a PDF', () async {
      final r = await fetcher().probe(Uri.parse('https://drive.google.com/open?id=$_driveDocx'));
      expect((r as LinkFailure).kind, LinkFailureKind.notPdfDrive);
    });
  });

  group('closing (CLAUDE.md rule 2)', () {
    test('close() closes a client the fetcher created; a later probe cannot open', () async {
      final f = LinkFetcher(resolve: _resolve, pageLimit: const Duration(seconds: 2))..close();
      final r = await f.probe(Uri.parse('https://example.com/page'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });

    test('close() leaves a passed client open', () async {
      final f = fetcher()..close();
      final r = await f.probe(Uri.parse('https://example.com/page'));
      expect(r, isA<LinkPage>());
    });

    test('the provider closes its fetcher when disposed', () async {
      final container = ProviderContainer();
      final f = container.read(linkFetcherProvider);
      container.dispose();
      final r = await f.probe(Uri.parse('https://example.com/page'));
      expect((r as LinkFailure).kind, LinkFailureKind.cannotOpen);
    });
  });
}
