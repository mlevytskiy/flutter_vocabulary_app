import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/link/link_rules.dart';

void main() {
  group('isPublicWebAddress (AC-05)', () {
    test('accepts public http and https addresses', () {
      for (final s in [
        'https://example.com',
        'http://example.com/a?b=1#c',
        '  https://en.wikipedia.org/wiki/Lamb  ',
        'https://8.8.8.8/x',
        'https://[2606:4700:4700::1111]/',
        'HTTPS://Example.COM/',
        'https://m.example.co.uk:8443/a',
      ]) {
        expect(isPublicWebAddress(s), isTrue, reason: s);
      }
    });

    test('refuses other schemes, phone files and empty text', () {
      for (final s in [
        '',
        'example.com',
        'file:///sdcard/a.pdf',
        'content://com.android.providers/1',
        'intent://scan/#Intent;scheme=zxing;end',
        'javascript:alert(1)',
        'data:text/html,<b>x</b>',
        'ftp://example.com/a',
        'about:blank',
        'https://',
        'https:///path',
      ]) {
        expect(isPublicWebAddress(s), isFalse, reason: s);
      }
    });

    test('refuses local names', () {
      for (final s in [
        'http://localhost/',
        'http://LOCALHOST:8080/',
        'http://localhost./',
        'http://app.localhost/',
        'http://printer.local/',
        'http://db.internal/',
        'http://router/',
      ]) {
        expect(isPublicWebAddress(s), isFalse, reason: s);
      }
    });

    test('refuses loopback, private, link-local, CGNAT and unspecified IPv4', () {
      for (final s in [
        'http://127.0.0.1/',
        'http://127.1.2.3/',
        'http://10.0.0.5/',
        'http://172.16.0.1/',
        'http://172.31.255.255/',
        'http://192.168.1.1/',
        'http://169.254.169.254/latest/meta-data',
        'http://100.64.0.1/',
        'http://100.127.255.255/',
        'http://0.0.0.0/',
        'http://255.255.255.255/',
        'http://224.0.0.1/',
      ]) {
        expect(isPublicWebAddress(s), isFalse, reason: s);
      }
      expect(isPublicWebAddress('http://172.32.0.1/'), isTrue);
      expect(isPublicWebAddress('http://100.128.0.1/'), isTrue);
      expect(isPublicWebAddress('http://11.0.0.1/'), isTrue);
    });

    test('refuses numeric hosts in decimal, hex, octal and short forms', () {
      for (final s in [
        'http://2130706433/',
        'http://0x7f000001/',
        'http://0X7F000001/',
        'http://017700000001/',
        'http://0177.0.0.1/',
        'http://0x7f.0.0.1/',
        'http://127.1/',
        'http://0x7f.1/',
        'http://3232235777/', // 192.168.1.1
        'http://0/',
        'http://99999999999/', // out of range
        'http://1.2.3.4.5/',
        'http://example.123/', // numeric last label, not an address
      ]) {
        expect(isPublicWebAddress(s), isFalse, reason: s);
      }
      expect(isPublicWebAddress('http://134744072/'), isTrue); // 8.8.8.8
    });

    test('refuses non-public IPv6 literals', () {
      for (final s in [
        'http://[::1]/',
        'http://[::]/',
        'http://[0:0:0:0:0:0:0:1]/',
        'http://[fe80::1]/',
        'http://[febf::1]/',
        'http://[fe80::1%25en0]/',
        'http://[fc00::1]/',
        'http://[fd12:3456::1]/',
        'http://[::ffff:127.0.0.1]/',
        'http://[::ffff:7f00:1]/',
        'http://[::ffff:10.0.0.1]/',
        'http://[::ffff:192.168.0.1]/',
        'http://[ff02::1]/',
      ]) {
        expect(isPublicWebAddress(s), isFalse, reason: s);
      }
      expect(isPublicWebAddress('http://[::ffff:8.8.8.8]/'), isTrue);
    });

    test('checks the real host, not user info or backslash tricks', () {
      expect(isPublicWebAddress('https://good.com@127.0.0.1/'), isFalse);
      expect(isPublicWebAddress('https://good.com:pass@localhost/'), isFalse);
      expect(isPublicWebAddress(r'https://127.0.0.1\@good.com/'), isFalse);
      expect(isPublicWebAddress(r'https://good.com\@127.0.0.1/'), isFalse);
      expect(isPublicWebAddress('https://exa mple.com/'), isFalse);
      expect(isPublicWebAddress('http://%6c%6fcalhost/'), isFalse);
      expect(isPublicWebAddress('http://%31%32%37.0.0.1/'), isFalse);
      expect(isPublicWebAddress('http://localhost%00.com/'), isFalse);
    });

    test('international names are names; full-width digits and dots are read as a browser reads them', () {
      expect(isPublicWebAddress('https://пример.рф/'), isTrue);
      expect(isPublicWebAddress('https://münchen.de/x'), isTrue);
      expect(isPublicWebAddress('http://127。0。0。1/'), isFalse);
      expect(isPublicWebAddress('http://１２７.0.0.1/'), isFalse);
      expect(isPublicWebAddress('http://ｌｏｃａｌｈｏｓｔ/'), isFalse);
    });
  });

  group('isPublicIp (resolved addresses, ADR-0002)', () {
    test('strings', () {
      expect(isPublicIp('8.8.8.8'), isTrue);
      expect(isPublicIp('2606:4700:4700::1111'), isTrue);
      for (final s in ['127.0.0.1', '10.1.2.3', '172.20.0.1', '192.168.0.1', '169.254.1.1', '100.64.1.1', '0.0.0.0', '::1', '::', 'fe80::1', 'fc00::1', 'fd00::1', '::ffff:127.0.0.1', 'not an ip', '']) {
        expect(isPublicIp(s), isFalse, reason: s);
      }
    });

    test('raw bytes', () {
      expect(isPublicIp([8, 8, 8, 8]), isTrue);
      expect(isPublicIp([127, 0, 0, 1]), isFalse);
      expect(isPublicIp([192, 168, 1, 1]), isFalse);
      expect(isPublicIp([...List.filled(15, 0), 1]), isFalse); // ::1
      expect(isPublicIp(List.filled(16, 0)), isFalse); // ::
      expect(isPublicIp([...List.filled(10, 0), 0xff, 0xff, 127, 0, 0, 1]), isFalse);
      expect(isPublicIp([...List.filled(10, 0), 0xff, 0xff, 8, 8, 8, 8]), isTrue);
      expect(isPublicIp([0xfe, 0x80, ...List.filled(13, 0), 1]), isFalse);
      expect(isPublicIp([0xfd, 0, ...List.filled(13, 0), 1]), isFalse);
      expect(isPublicIp([0x26, 0x06, 0x47, 0, 0x47, 0, ...List.filled(9, 0), 0x11]), isTrue);
      expect(isPublicIp([1, 2, 3]), isFalse);
    });
  });

  group('Google links (AC-02, AC-17, ADR-0003)', () {
    const ownerLink =
        'https://docs.google.com/presentation/d/1qbRm0d7AfttjPi5-xT4Mr7OLSxPp6z6c-24-gZZCtTI/edit?slide=id.g341bdabb7e8_0_0#slide=id.g341bdabb7e8_0_0';
    const id = '1qbRm0d7AfttjPi5-xT4Mr7OLSxPp6z6c-24-gZZCtTI';

    test("the owner's Slides link exports as PDF", () {
      expect(googleFileId(Uri.parse(ownerLink)), id);
      expect(googleExportUri(Uri.parse(ownerLink)).toString(),
          'https://docs.google.com/presentation/d/$id/export/pdf');
    });

    test('Slides, Docs and Sheets in edit, view, present, /u/0 and /pub forms', () {
      const slides = 'https://docs.google.com/presentation/d/$id/export/pdf';
      const doc = 'https://docs.google.com/document/d/$id/export?format=pdf';
      // Sheets export as CSV, never PDF (words-from-table ADR-0001).
      const sheet = 'https://docs.google.com/spreadsheets/d/$id/export?format=csv';
      final cases = {
        'https://docs.google.com/presentation/d/$id/edit?usp=sharing': slides,
        'https://docs.google.com/presentation/d/$id/view': slides,
        'https://docs.google.com/presentation/d/$id/present?slide=id.p#slide=id.p': slides,
        'https://docs.google.com/presentation/u/0/d/$id/edit': slides,
        'https://docs.google.com/presentation/d/$id/pub?start=false': slides,
        'https://docs.google.com/presentation/d/$id': slides,
        'http://docs.google.com/presentation/d/$id/': slides,
        'https://docs.google.com/document/d/$id/edit?tab=t.0': doc,
        'https://docs.google.com/document/u/1/d/$id/view': doc,
        'https://docs.google.com/document/d/$id/pub': doc,
        'https://docs.google.com/spreadsheets/d/$id/edit#gid=0': '$sheet&gid=0',
        'https://docs.google.com/spreadsheets/u/0/d/$id/htmlview': sheet,
      };
      cases.forEach((link, export) {
        expect(googleFileId(Uri.parse(link)), id, reason: link);
        expect(googleExportUri(Uri.parse(link)).toString(), export, reason: link);
      });
    });

    test('Drive file/d, open?id, uc?id and uc?export=download forms', () {
      const drive = 'https://drive.google.com/uc?export=download&id=$id';
      for (final link in [
        'https://drive.google.com/file/d/$id/view?usp=sharing',
        'https://drive.google.com/file/d/$id/view',
        'https://drive.google.com/file/u/0/d/$id/view',
        'https://drive.google.com/file/d/$id',
        'https://drive.google.com/open?id=$id',
        'https://drive.google.com/uc?id=$id',
        'https://drive.google.com/uc?export=download&id=$id',
        'https://docs.google.com/uc?export=download&id=$id',
      ]) {
        expect(googleFileId(Uri.parse(link)), id, reason: link);
        expect(googleExportUri(Uri.parse(link)).toString(), drive, reason: link);
      }
    });

    test('other links are not Google files', () {
      for (final link in [
        'https://example.com/presentation/d/$id/edit',
        'https://docs.google.com/',
        'https://docs.google.com/presentation/d/short/edit',
        'https://docs.google.com/forms/d/$id/viewform',
        'https://drive.google.com/drive/folders/$id',
        'https://drive.google.com/open',
        'https://docs.google.com.evil.com/presentation/d/$id/edit',
      ]) {
        expect(googleFileId(Uri.parse(link)), isNull, reason: link);
        expect(googleExportUri(Uri.parse(link)), isNull, reason: link);
      }
    });

    group('tables (words-from-table AC-01, ADR-0001)', () {
      const csv = 'https://docs.google.com/spreadsheets/d/$id/export?format=csv';
      const pubId = '2PACX-1vQabcdefghijklmnopqrstuvwxyz0123456789';

      test('Sheets links export as CSV with the gid from the query or the #gid= fragment', () {
        final cases = {
          'https://docs.google.com/spreadsheets/d/$id/edit?usp=sharing': csv,
          'https://docs.google.com/spreadsheets/d/$id/htmlview': csv,
          'https://docs.google.com/spreadsheets/d/$id/edit#gid=1234': '$csv&gid=1234',
          'https://docs.google.com/spreadsheets/d/$id/edit?gid=55': '$csv&gid=55',
          'https://docs.google.com/spreadsheets/d/$id/edit?gid=55#gid=55': '$csv&gid=55',
          'https://docs.google.com/spreadsheets/u/0/d/$id/view#gid=7': '$csv&gid=7',
          'https://docs.google.com/spreadsheets/d/$id/edit#range=A1&gid=9': '$csv&gid=9',
        };
        cases.forEach((link, export) {
          expect(googleTableUri(Uri.parse(link)).toString(), export, reason: link);
          expect(googleExportUri(Uri.parse(link)).toString(), export, reason: link);
        });
      });

      test('a published sheet (any output) is asked for output=csv, keeping gid and single', () {
        const pub = 'https://docs.google.com/spreadsheets/d/e/$pubId/pub';
        final cases = {
          'https://docs.google.com/spreadsheets/d/e/$pubId/pubhtml': '$pub?output=csv',
          'https://docs.google.com/spreadsheets/d/e/$pubId/pub?output=tsv': '$pub?output=csv',
          'https://docs.google.com/spreadsheets/d/e/$pubId/pub?gid=3&single=true&output=xlsx':
              '$pub?output=csv&gid=3&single=true',
          'https://docs.google.com/spreadsheets/d/e/$pubId/pubhtml?gid=0&single=true': '$pub?output=csv&gid=0&single=true',
          'https://docs.google.com/spreadsheets/d/e/$pubId/pub?output=csv': '$pub?output=csv',
        };
        cases.forEach((link, export) {
          expect(googleTableUri(Uri.parse(link)).toString(), export, reason: link);
          expect(isPublishedSheet(Uri.parse(link)), isTrue, reason: link);
        });
        expect(isPublishedSheet(Uri.parse('https://docs.google.com/spreadsheets/d/$id/edit')), isFalse);
        expect(isPublishedSheet(Uri.parse('https://docs.google.com/document/d/e/$pubId/pub')), isFalse);
      });

      test('Docs, Slides, Drive and other links are not tables', () {
        for (final link in [
          ownerLink,
          'https://docs.google.com/document/d/$id/edit',
          'https://docs.google.com/document/d/e/$pubId/pub',
          'https://drive.google.com/file/d/$id/view',
          'https://example.com/words.csv',
          'https://docs.google.com.evil.com/spreadsheets/d/$id/edit',
        ]) {
          expect(googleTableUri(Uri.parse(link)), isNull, reason: link);
        }
      });

      test('a Drive answer that points to the spreadsheet with that id', () {
        expect(
            driveSheetIdIn('<a href="https://docs.google.com/spreadsheets/d/$id/edit?usp=drive_web">Open</a>', id), id);
        expect(driveSheetIdIn('<a href="https://docs.google.com/spreadsheets/u/0/d/$id/htmlview">x</a>', id), id);
        expect(driveSheetIdIn('<a href="https://docs.google.com/document/d/$id/edit">Open</a>', id), isNull);
        expect(driveSheetIdIn('<a href="https://docs.google.com/spreadsheets/d/OTHEROTHEROTHEROTHER9/edit">', id), isNull);
        expect(driveSheetIdIn('<p>no link</p>', id), isNull);
      });
    });

    test('the canonical openable address (ADR-0006)', () {
      expect(canonicalGoogleUrl(id, GoogleFileKind.presentation), 'https://docs.google.com/presentation/d/$id');
      expect(canonicalGoogleUrl(id, GoogleFileKind.document), 'https://docs.google.com/document/d/$id');
      expect(canonicalGoogleUrl(id, GoogleFileKind.spreadsheets), 'https://docs.google.com/spreadsheets/d/$id');
      expect(canonicalGoogleUrl(id, GoogleFileKind.drive), 'https://drive.google.com/file/d/$id');
      expect(googleFileKind(Uri.parse(ownerLink)), GoogleFileKind.presentation);
      expect(googleFileKind(Uri.parse('https://drive.google.com/open?id=$id')), GoogleFileKind.drive);
      expect(googleFileKind(Uri.parse('https://example.com/')), isNull);
    });

    test("the virus-scan page's download form is followed (AC-17)", () {
      const html = '''
<html><body><div class="uc-main"><p class="uc-warning-subcaption">Google Drive can't scan this file for viruses.</p>
<form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
<input type="submit" id="uc-download-link" class="goog-inline-block jfk-button jfk-button-action" value="Download anyway"/>
<input type="hidden" name="id" value="$id"><input type="hidden" name="export" value="download">
<input type="hidden" name="confirm" value="t"><input type="hidden" name="uuid" value="a1b2-c3"></form></div></body></html>''';
      final u = driveConfirmUri(html, Uri.parse('https://drive.google.com/uc?export=download&id=$id'))!;
      expect(u.host, 'drive.usercontent.google.com');
      expect(u.path, '/download');
      expect(u.queryParameters, {'id': id, 'export': 'download', 'confirm': 't', 'uuid': 'a1b2-c3'});
    });

    test("the older virus-scan page's confirm link is followed", () {
      const html = '<a id="uc-download-link" class="goog-inline-block jfk-button" '
          'href="/uc?export=download&amp;confirm=AbCd&amp;id=$id">Download anyway</a>';
      final u = driveConfirmUri(html, Uri.parse('https://drive.google.com/uc?export=download&id=$id'))!;
      expect(u.toString(), 'https://drive.google.com/uc?export=download&confirm=AbCd&id=$id');
    });

    test('no confirm step, or one pointing off Google, gives nothing', () {
      final base = Uri.parse('https://drive.google.com/uc?export=download&id=$id');
      expect(driveConfirmUri('<html><body>Sorry, the file does not exist.</body></html>', base), isNull);
      expect(
          driveConfirmUri('<form id="download-form" action="https://evil.com/download"><input type="hidden" name="id" value="x"></form>', base),
          isNull);
      expect(driveConfirmUri('<a href="https://evil.com/uc?confirm=t&amp;id=x">x</a>', base), isNull);
    });
  });

  group('cleanLinkAddress and linkSourceKey (AC-13, ADR-0006)', () {
    test('host case, www, scheme, fragment, tracking and trailing slash', () {
      const clean = 'https://example.com/news/lamb';
      for (final s in [
        'https://example.com/news/lamb',
        'http://example.com/news/lamb',
        'https://www.example.com/news/lamb',
        'https://WWW.Example.COM/news/lamb/',
        'https://example.com/news/lamb#comments',
        'https://example.com/news/lamb?utm_source=x&utm_medium=y&UTM_Campaign=z',
        'https://example.com/news/lamb?fbclid=abc',
        'https://example.com/news/lamb?gclid=abc&ref=home',
        'https://example.com:443/news/lamb',
        'http://example.com:80/news/lamb',
      ]) {
        expect(cleanLinkAddress(s), clean, reason: s);
      }
    });

    test('keeps m., the path case, other parameters and their order', () {
      expect(cleanLinkAddress('https://m.example.com/a'), 'https://m.example.com/a');
      expect(cleanLinkAddress('https://wwwexample.com/a'), 'https://wwwexample.com/a');
      expect(cleanLinkAddress('https://example.com/A/b'), 'https://example.com/A/b');
      expect(cleanLinkAddress('https://example.com/a?id=5&utm_source=x&page=2'), 'https://example.com/a?id=5&page=2');
      expect(cleanLinkAddress('https://example.com/a?reference=1'), 'https://example.com/a?reference=1');
      expect(cleanLinkAddress('https://example.com/'), 'https://example.com');
      expect(cleanLinkAddress('https://example.com:8080/a'), 'https://example.com:8080/a');
    });

    test('a Google file is one source by its id, in any form', () {
      const id = '1qbRm0d7AfttjPi5-xT4Mr7OLSxPp6z6c-24-gZZCtTI';
      for (final s in [
        'https://docs.google.com/presentation/d/$id/edit?slide=id.g341bdabb7e8_0_0#slide=id.g341bdabb7e8_0_0',
        'https://docs.google.com/presentation/d/$id',
        'https://docs.google.com/presentation/d/$id/export/pdf',
        'https://drive.google.com/file/d/$id/view',
        'https://drive.google.com/uc?export=download&id=$id',
      ]) {
        expect(linkSourceKey(s), 'google:$id', reason: s);
      }
    });

    test('other pages key by cleaned address, never by title', () {
      expect(linkSourceKey('https://www.example.com/a/?utm_source=x'), 'https://example.com/a');
      expect(linkSourceKey('https://example.com/home'), isNot(linkSourceKey('https://other.org/home')));
    });
  });

  group('looksLikeWall (AC-08)', () {
    test('short text with wall words is a wall', () {
      for (final t in [
        'We use cookies. Accept all',
        'Your privacy choices. Manage consent.',
        'Sign in to continue reading',
        'Please log in.',
        'Subscribe to read this article.',
        'This content requires a subscription.',
        'Checking your browser before accessing example.com',
        'Access denied',
        'Please enable JavaScript to view this page.',
        'Are you a robot?',
      ]) {
        expect(looksLikeWall(t), isTrue, reason: t);
      }
    });

    test('long text or text without wall words is not a wall', () {
      expect(looksLikeWall('The lamb was born in the spring.'), isFalse);
      expect(looksLikeWall(''), isFalse);
      final teaser = '${'The farmer walked across the field at dawn. ' * 12} Subscribe to read more.';
      expect(teaser.length, greaterThanOrEqualTo(500));
      expect(looksLikeWall(teaser), isFalse);
      expect(looksLikeWall('A cookie jar'), isTrue); // short + a wall word is enough
      expect(looksLikeWall('Designing sign-ins is hard work.'), isFalse);
    });
  });

  group('linkParagraphs (AC-10)', () {
    test('headings own paragraphs, short lines join the next, captions and code dropped', () {
      final out = linkParagraphs([
        (text: 'The   Lamb', tag: 'h1'),
        (text: 'By Ann', tag: 'p'),
        (text: 'The lamb was born\n in the spring.', tag: 'p'),
        (text: 'A lamb in a field', tag: 'figcaption'),
        (text: 'print("x")', tag: 'pre'),
        (text: 'x = 1', tag: 'code'),
        (text: 'Spring', tag: 'H2'),
        (text: 'It grew fast and strong.', tag: 'div'),
        (text: '   ', tag: 'p'),
        (text: 'Next steps', tag: 'li'),
        (text: 'Read the next part tomorrow.', tag: 'li'),
        (text: 'End', tag: 'h3'),
      ]);
      expect(out, [
        'The Lamb',
        'By Ann The lamb was born in the spring.',
        'Spring',
        'It grew fast and strong.',
        'Next steps Read the next part tomorrow.',
        'End',
      ]);
    });

    test('a short line before a heading or at the end stays its own paragraph', () {
      expect(linkParagraphs([(text: 'Share this', tag: 'p'), (text: 'Title', tag: 'h2'), (text: 'Thanks!', tag: 'p')]),
          ['Share this', 'Title', 'Thanks!']);
    });

    test('a heading of one word is still its own paragraph; an empty heading is dropped', () {
      expect(linkParagraphs([(text: 'Intro', tag: 'h4'), (text: '', tag: 'h5'), (text: 'One two three.', tag: 'p'), (text: 'Six', tag: 'h6')]),
          ['Intro', 'One two three.', 'Six']);
    });

    test('L12: linkParagraphsWithHeadings also says which paragraphs (1-based) are headings', () {
      final out = linkParagraphsWithHeadings([
        (text: 'The Lamb', tag: 'h1'),
        (text: 'By Ann', tag: 'p'),
        (text: 'The lamb was born in the spring.', tag: 'p'),
        (text: '', tag: 'h2'),
        (text: 'Spring', tag: 'H2'),
        (text: 'It grew fast and strong.', tag: 'div'),
        (text: 'Share', tag: 'p'),
        (text: 'End', tag: 'h3'),
      ]);
      expect(out.paragraphs,
          ['The Lamb', 'By Ann The lamb was born in the spring.', 'Spring', 'It grew fast and strong.', 'Share', 'End']);
      expect(out.headings, {1, 3, 6});
    });
  });

  group('paragraph range (AC-10)', () {
    test('all paragraphs when they fit', () {
      expect(paragraphRange(['a' * 10, 'b' * 10]), (1, 2));
      expect(paragraphRange(const []), (0, 0));
    });

    test('a long article opens at the first paragraphs that fit 150 000 characters', () {
      final paras = List.filled(900, 'x' * 1000);
      expect(paragraphRange(paras), (1, 150));
      expect(paragraphRange(paras, limit: 2500), (1, 2));
      expect(linkTextLimit, 150000);
    });

    test('a first paragraph longer than the limit still opens as paragraph 1', () {
      expect(paragraphRange(['x' * 150001, 'y']), (1, 1));
    });

    test('validation like the PDF page range', () {
      final paras = List.filled(900, 'x' * 1000);
      expect(isValidParagraphRange(1, 150, paras), isTrue);
      expect(isValidParagraphRange(751, 900, paras), isTrue);
      expect(isValidParagraphRange(1, 151, paras), isFalse);
      expect(isValidParagraphRange(0, 10, paras), isFalse);
      expect(isValidParagraphRange(5, 4, paras), isFalse);
      expect(isValidParagraphRange(890, 901, paras), isFalse);
      expect(isValidParagraphRange(1, 1, ['x' * 150001]), isFalse);
      expect(isValidParagraphRange(1, 1, ['x' * 150000]), isTrue);
    });
  });
}
