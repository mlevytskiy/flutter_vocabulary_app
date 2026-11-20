import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:pdfrx/pdfrx.dart';

/// Encodes the PNG [png] (already [width] px wide) as a JPEG at [quality]
/// (1-100); null when it cannot.
typedef PdfJpegEncoder = Future<Uint8List?> Function(
    Uint8List png, int width, int quality);

Future<Uint8List?> _compressJpeg(Uint8List png, int width, int quality) =>
    FlutterImageCompress.compressWithList(
      png,
      // The page is rendered at [width] already; minHeight 1 keeps the
      // plugin from scaling it (it never upscales and scales to the larger
      // of the two bounds).
      minWidth: width,
      minHeight: 1,
      quality: quality,
      format: CompressFormat.jpeg,
    );

/// What [PdfDocumentReader.open] found in the bytes (words-from-pdf AC-13).
sealed class PdfOpenResult {
  const PdfOpenResult();
}

/// The file opened and at least one page has characters.
final class PdfOpened extends PdfOpenResult {
  PdfOpened._(this.document, this._encodeJpeg);

  /// The pdfrx document, for the highlight view's `PdfViewer`
  /// (`PdfDocumentRefDirect`). Owned by this result: call [dispose].
  final PdfDocument document;
  final PdfJpegEncoder _encodeJpeg;

  int get pageCount => document.pages.length;

  /// Page [pageNumber]'s text (1-based) with one box per character in
  /// [PdfPageText.charRects]: PDF points, origin at the page's bottom-left,
  /// y up (`PdfRect.top > PdfRect.bottom`). Null when the page does not exist
  /// or its text cannot be read.
  Future<PdfPageText?> pageText(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > pageCount) return null;
    try {
      return await document.pages[pageNumber - 1]
          .loadStructuredText(ensureLoaded: true);
    } catch (e) {
      debugPrint('VOCAB: PDF page $pageNumber text failed ($e)');
      return null;
    }
  }

  /// Page 1 as a JPEG [PdfDocumentReader.pictureWidth] px wide, at most
  /// [PdfDocumentReader.maxPictureBytes] (ADR-0007): quality 80 first, then
  /// lower until it fits. Null when it cannot be made that small or fails.
  Future<Uint8List?> firstPageJpeg() async {
    try {
      final png = await _renderFirstPagePng();
      if (png == null) return null;
      for (final quality in PdfDocumentReader._qualities) {
        final jpeg =
            await _encodeJpeg(png, PdfDocumentReader.pictureWidth, quality);
        if (jpeg != null && jpeg.length <= PdfDocumentReader.maxPictureBytes) {
          return jpeg;
        }
      }
      return null;
    } catch (e) {
      debugPrint('VOCAB: PDF first-page picture failed ($e)');
      return null;
    }
  }

  Future<Uint8List?> _renderFirstPagePng() async {
    final page = document.pages.first;
    const width = PdfDocumentReader.pictureWidth;
    final height =
        (width * page.height / page.width).round().clamp(1, 4 * width);
    final rendered = await page.render(
      width: width,
      height: height,
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xffffffff,
    );
    if (rendered == null) return null;
    ui.Image? image;
    try {
      image = await rendered.createImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image?.dispose();
      rendered.dispose();
    }
  }

  void dispose() => document.dispose();
}

/// The file asks for a password (spec AC-13: such files are not opened).
final class PdfPasswordProtected extends PdfOpenResult {
  const PdfPasswordProtected();
}

/// The bytes are not a PDF, or the PDF is broken.
final class PdfDamaged extends PdfOpenResult {
  const PdfDamaged();
}

/// The PDF opened but no page has a single character (a scan).
final class PdfNoText extends PdfOpenResult {
  const PdfNoText(this.pageCount);
  final int pageCount;
}

/// Wraps pdfrx for words-from-pdf (sad §5, ADR-0002): every pdfrx call except
/// the viewer widget goes through here. Never throws: [open] reports what it
/// found as a [PdfOpenResult].
///
/// pdfrx must be initialised first (`pdfrxFlutterInitialize()` in the app,
/// `pdfrxInitialize()` in tests).
class PdfDocumentReader {
  /// Width of the first-page picture in pixels.
  static const pictureWidth = 600;

  /// The most the first-page picture may take (ADR-0007).
  static const maxPictureBytes = 300 * 1024;

  static const _qualities = [80, 65, 50, 35, 20];

  final PdfJpegEncoder _encodeJpeg;

  PdfDocumentReader({PdfJpegEncoder? encodeJpeg})
      : _encodeJpeg = encodeJpeg ?? _compressJpeg;

  /// Opens [bytes]; [sourceName] identifies the file to pdfrx (the file name).
  /// A [PdfOpened] result owns the document: dispose it when done.
  Future<PdfOpenResult> open(Uint8List bytes,
      {required String sourceName}) async {
    if (bytes.isEmpty) return const PdfDamaged();
    final PdfDocument document;
    try {
      document = await PdfDocument.openData(bytes, sourceName: sourceName);
    } on PdfPasswordException {
      return const PdfPasswordProtected();
    } catch (e) {
      debugPrint('VOCAB: PDF open failed ($e)');
      return const PdfDamaged();
    }
    try {
      final pageCount = document.pages.length;
      if (pageCount == 0) {
        document.dispose();
        return const PdfDamaged();
      }
      if (!await _hasText(document)) {
        document.dispose();
        return PdfNoText(pageCount);
      }
      return PdfOpened._(document, _encodeJpeg);
    } catch (e) {
      debugPrint('VOCAB: PDF check failed ($e)');
      document.dispose();
      return const PdfDamaged();
    }
  }

  /// Whether any page has a non-blank character; stops at the first one.
  static Future<bool> _hasText(PdfDocument document) async {
    for (final page in document.pages) {
      final raw = await page.loadText();
      if (raw != null && raw.fullText.trim().isNotEmpty) return true;
    }
    return false;
  }
}
