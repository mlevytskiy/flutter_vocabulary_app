// words-from-pdf T1 (AC-13): PdfDocumentReader opens PDF bytes and reports
// page count, password, damaged and no-text files, per-page text with
// character boxes, and a first-page JPEG of at most 300 KB.
//
// PDFium runs under `flutter test`: pdfrx's pdfium_dart build hook bundles the
// host library, and `pdfrxInitialize()` (pdfrx's own test setup) loads it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_document_reader.dart';
import 'package:pdf/pdf.dart' show PdfColors, PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

/// A4-less small pages so the numbers in the checks stay readable.
const _pageFormat = PdfPageFormat(300, 200);

Future<Uint8List> _textPdf(List<String> pages) async {
  final doc = pw.Document();
  for (final text in pages) {
    doc.addPage(pw.Page(
      pageFormat: _pageFormat,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(left: 20, top: 30),
        child: pw.Text(text, style: const pw.TextStyle(fontSize: 20)),
      ),
    ));
  }
  return doc.save();
}

Future<Uint8List> _emptyPdf() async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: _pageFormat,
    build: (_) => pw.Container(width: 50, height: 50, color: PdfColors.blue),
  ));
  doc.addPage(pw.Page(pageFormat: _pageFormat, build: (_) => pw.SizedBox()));
  return doc.save();
}

/// pdfrx_engine 0.9.3's test/assets/encrypted.pdf (MIT): one blank page,
/// AES-256, user password 'user'. The `pdf` package has no concrete
/// encryption, so the file is inlined here.
final _encryptedPdf = base64.decode(
  'JVBERi0xLjMKJeLjz9MKMSAwIG9iago8PAovUHJvZHVjZXIgPDc0YTI4NjYwMjNhNWEwM2M1Nzcw'
  'M2Q3YTc0MDBmMDM3NzJmZjU1NDA4MjQwYmQ1ZmYzM2ZjNjNlNmVlMmVkYWM+Ci9UaXRsZSA8NGI3'
  'MDg1MzNhMGIxZTAzNmVmNmUxOTkwZjM0ODhiYzAwYzRjZGFkYmVjMjYxYmUxZWZiOWM3N2EzYzY0'
  'YjcwMzU5MDI3OTBjMjVkYjM0ZDFkY2ZhMDQ2NTVlZjAxYzc2Pgo+PgplbmRvYmoKMiAwIG9iago8'
  'PAovVHlwZSAvUGFnZXMKL0NvdW50IDEKL0tpZHMgWyA0IDAgUiBdCj4+CmVuZG9iagozIDAgb2Jq'
  'Cjw8Ci9UeXBlIC9DYXRhbG9nCi9QYWdlcyAyIDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovVHlw'
  'ZSAvUGFnZQovUmVzb3VyY2VzIDw8Cj4+Ci9NZWRpYUJveCBbIDAuMCAwLjAgMjAwIDEwMCBdCi9Q'
  'YXJlbnQgMiAwIFIKPj4KZW5kb2JqCjUgMCBvYmoKPDwKL1YgNQovUiA2Ci9MZW5ndGggMjU2Ci9Q'
  'IDQyOTQ5NjcyOTIKL0ZpbHRlciAvU3RhbmRhcmQKL08gPGFmYzE2ZTJhOGJhNDNhMTI2MGQwZWY0'
  'ODdjMzIzMTg4YzcwYzk3NjA1YTQxYzQ0MGI3NTczNDIzYWU1YTgzMWM5OGY4YzIyNWFiZGZjNTA5'
  'Y2MwOGVkZWNmMGNlZjJiYz4KL1UgPDdlNTMyMTk3NmRmNjhmNTA3MGQzOTA1NTQ0ODVkZGY3ZTBh'
  'YTM4MGVmNzQ0NmE3MjA2NDczM2Y0NzQ4ZmQ2ZWJlMWRiMGYwZjM0YzlkZGE5Y2QxNTY0N2RjMzZm'
  'NTg2Nz4KL0NGIDw8Ci9TdGRDRiA8PAovQXV0aEV2ZW50IC9Eb2NPcGVuCi9DRk0gL0FFU1YzCi9M'
  'ZW5ndGggMzIKPj4KPj4KL1N0bUYgL1N0ZENGCi9TdHJGIC9TdGRDRgovT0UgPGQ4ZTYyNDI0NWNm'
  'ZTQ5ODRiMzhmNjQ5M2Q2YzQ4YmYyNzFkMGM2OTVhNGY4OTkyOTRhOTZhM2I5ZjdlZmYyNTk+Ci9V'
  'RSA8YjRkMmUzNTJiMTI5ZDQ1NjQ4NmQ5OWVlNjNiNTBjMDA5YmM5MTMxODY4OTBhYWJkOTI4YmIx'
  'N2YwOGVkZWM1Yz4KL1Blcm1zIDwwYWIzMDAyMGYwOTA5MzliMzJiZTk0Y2JhNTdmMzQ0ND4KPj4K'
  'ZW5kb2JqCnhyZWYKMCA2CjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDAxNSAwMDAwMCBuIAow'
  'MDAwMDAwMjE5IDAwMDAwIG4gCjAwMDAwMDAyNzggMDAwMDAgbiAKMDAwMDAwMDMyNyAwMDAwMCBu'
  'IAowMDAwMDAwNDIxIDAwMDAwIG4gCnRyYWlsZXIKPDwKL1NpemUgNgovUm9vdCAzIDAgUgovSW5m'
  'byAxIDAgUgovSUQgWyA8NjEzMTY1NjQ2MTMzNjQzNjMyNjM2MzM0NjQzMDMyNjIzMzY1MzEzMjYz'
  'NjU2MjM2NjI2NTY1MzM2NjMyNjIzND4gPDYxMzE2NTY0NjEzMzY0MzYzMjYzNjMzNDY0MzAzMjYy'
  'MzM2NTMxMzI2MzY1NjIzNjYyNjU2NTMzNjYzMjYyMzQ+IF0KL0VuY3J5cHQgNSAwIFIKPj4Kc3Rh'
  'cnR4cmVmCjk3NgolJUVPRgo=',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => pdfrxInitialize());

  /// The JPEG step is flutter_image_compress, a platform plugin that does not
  /// run under `flutter test`: the fake records each call and returns
  /// [sizes] in turn (bytes of that length), or the input when it runs out.
  List<int> qualities = [];
  List<int> widths = [];
  PdfJpegEncoder fakeEncoder(List<int> sizes) {
    qualities = [];
    widths = [];
    var call = 0;
    return (png, width, quality) async {
      qualities.add(quality);
      widths.add(width);
      final size = call < sizes.length ? sizes[call] : png.length;
      call++;
      return Uint8List(size);
    };
  }

  group('open', () {
    test('a text PDF opens with its page count', () async {
      final reader = PdfDocumentReader(encodeJpeg: fakeEncoder([]));
      final result = await reader.open(
          await _textPdf(['Hello world', 'Second page']),
          sourceName: 'two.pdf');
      expect(result, isA<PdfOpened>());
      final opened = result as PdfOpened;
      addTearDown(opened.dispose);
      expect(opened.pageCount, 2);
    });

    test('a password-protected PDF is reported, not thrown', () async {
      final result = await PdfDocumentReader()
          .open(_encryptedPdf, sourceName: 'locked.pdf');
      expect(result, isA<PdfPasswordProtected>());
    });

    test('bytes that are not a PDF are reported as damaged', () async {
      final garbage =
          Uint8List.fromList(List.generate(2048, (i) => (i * 37) % 251));
      expect(await PdfDocumentReader().open(garbage, sourceName: 'junk.pdf'),
          isA<PdfDamaged>());
    });

    test('a truncated PDF is reported as damaged', () async {
      final full = await _textPdf(['Hello world']);
      final cut = Uint8List.sublistView(full, 0, full.length ~/ 3);
      expect(await PdfDocumentReader().open(cut, sourceName: 'cut.pdf'),
          isA<PdfDamaged>());
    });

    test('empty bytes are reported as damaged', () async {
      expect(
          await PdfDocumentReader().open(Uint8List(0), sourceName: 'empty.pdf'),
          isA<PdfDamaged>());
    });

    test('a PDF with no characters on any page is reported as no text',
        () async {
      final result = await PdfDocumentReader()
          .open(await _emptyPdf(), sourceName: 'scan.pdf');
      expect(result, isA<PdfNoText>());
      expect((result as PdfNoText).pageCount, 2);
    });

    test('a PDF whose text is only on a later page still opens', () async {
      final doc = pw.Document()
        ..addPage(pw.Page(pageFormat: _pageFormat, build: (_) => pw.SizedBox()))
        ..addPage(
            pw.Page(pageFormat: _pageFormat, build: (_) => pw.Text('late')));
      final result = await PdfDocumentReader()
          .open(await doc.save(), sourceName: 'late.pdf');
      expect(result, isA<PdfOpened>());
      (result as PdfOpened).dispose();
    });
  });

  group('page text', () {
    late PdfOpened opened;
    setUp(() async {
      opened = await PdfDocumentReader().open(
        await _textPdf(['Hello world', 'Second page']),
        sourceName: 'text.pdf',
      ) as PdfOpened;
    });
    tearDown(() => opened.dispose());

    test('each page has its text and one box per character', () async {
      final first = await opened.pageText(1);
      expect(first, isNotNull);
      expect(first!.pageNumber, 1);
      expect(first.fullText.trim(), 'Hello world');
      expect(first.charRects.length, first.fullText.length);
      expect((await opened.pageText(2))!.fullText.trim(), 'Second page');
    });

    test('character boxes are in PDF points with the origin at the bottom left',
        () async {
      final text = (await opened.pageText(1))!;
      final h = text.charRects[text.fullText.indexOf('H')];
      final w = text.charRects[text.fullText.indexOf('w')];
      // The text starts 20 pt from the left and 30 pt from the top of a
      // 300 x 200 pt page, so its boxes sit in the upper part (y up).
      expect(h.left, closeTo(20, 3));
      expect(h.top, lessThanOrEqualTo(200 - 30 + 2));
      expect(h.bottom, greaterThan(200 - 30 - 25));
      expect(h.top, greaterThan(h.bottom));
      expect(w.left, greaterThan(h.right));
      expect(w.bottom, closeTo(h.bottom, 3));
    });

    test('a page number outside the document gives null', () async {
      expect(await opened.pageText(0), isNull);
      expect(await opened.pageText(3), isNull);
    });
  });

  group('first-page picture', () {
    test('renders page 1 600 px wide and encodes it at quality 80', () async {
      final opened =
          await PdfDocumentReader(encodeJpeg: fakeEncoder([50 * 1024]))
                  .open(await _textPdf(['Hello world']), sourceName: 'pic.pdf')
              as PdfOpened;
      addTearDown(opened.dispose);
      final jpeg = await opened.firstPageJpeg();
      expect(jpeg, isNotNull);
      expect(jpeg!.length, 50 * 1024);
      expect(widths, [600]);
      expect(qualities, [80]);
    });

    test('re-compresses harder until the picture is at most 300 KB', () async {
      final opened = await PdfDocumentReader(
        encodeJpeg: fakeEncoder([500 * 1024, 400 * 1024, 300 * 1024]),
      ).open(await _textPdf(['Hello world']), sourceName: 'big.pdf')
          as PdfOpened;
      addTearDown(opened.dispose);
      final jpeg = await opened.firstPageJpeg();
      expect(
          jpeg!.length, lessThanOrEqualTo(PdfDocumentReader.maxPictureBytes));
      expect(qualities.length, 3);
      expect(qualities.first, 80);
      expect(qualities, orderedEquals([...qualities]..sort((a, b) => b - a)));
    });

    test('gives null when even the lowest quality is over 300 KB', () async {
      final opened = await PdfDocumentReader(
                  encodeJpeg: fakeEncoder(List.filled(20, 400 * 1024)))
              .open(await _textPdf(['Hello world']), sourceName: 'huge.pdf')
          as PdfOpened;
      addTearDown(opened.dispose);
      expect(await opened.firstPageJpeg(), isNull);
    });

    test('gives null, not a throw, when the encoder fails', () async {
      final opened = await PdfDocumentReader(
              encodeJpeg: (_, __, ___) async => throw StateError('no codec'))
          .open(await _textPdf(['Hello world']),
              sourceName: 'fail.pdf') as PdfOpened;
      addTearDown(opened.dispose);
      expect(await opened.firstPageJpeg(), isNull);
    });
  });

  test('the opened document is exposed for the viewer', () async {
    final opened = await PdfDocumentReader()
            .open(await _textPdf(['Hello world']), sourceName: 'viewer.pdf')
        as PdfOpened;
    addTearDown(opened.dispose);
    expect(opened.document, isA<PdfDocument>());
    expect(opened.document.pages.single.width, closeTo(300, 0.5));
  });
}
