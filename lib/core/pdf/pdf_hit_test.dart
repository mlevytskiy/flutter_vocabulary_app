// Pure hit-testing for the highlight view (words-from-pdf T13, ADR-0003).
// Points and boxes are PDF page points (origin bottom-left, y up), as
// `PdfPageText.charRects` and `PdfPageHitTestResult.offset` give them.
import 'package:pdfrx/pdfrx.dart' show PdfPoint, PdfRect;

import 'pdf_text_rules.dart';

/// How far from a character box a point may be and still hit it, in points
/// (pdfrx's own text selection uses the same margin).
const pdfHitMargin = 8.0;

/// The index of the character box holding [point]; else the nearest box
/// within [pdfHitMargin]; else null.
int? charIndexAt(List<PdfRect> charRects, PdfPoint point) {
  for (var i = 0; i < charRects.length; i++) {
    if (charRects[i].containsPoint(point)) return i;
  }
  int? best;
  var bestDistance = pdfHitMargin * pdfHitMargin;
  for (var i = 0; i < charRects.length; i++) {
    final d = charRects[i].distanceSquaredTo(point);
    if (d <= bestDistance) {
      bestDistance = d;
      best = i;
    }
  }
  return best;
}

/// A drag from character [startIndex] of [startPage] to [endIndex] of
/// [endPage] as (start, end) in text order, end exclusive; null when it ends
/// on another page (a highlight stays on one page, AC-25).
(int, int)? dragRange(int startPage, int startIndex, int endPage, int endIndex) {
  if (startPage != endPage) return null;
  return startIndex <= endIndex ? (startIndex, endIndex + 1) : (endIndex, startIndex + 1);
}

/// The whole words a drag over [start, end) of [text] touches, cut to the
/// first [pdfMaxHighlightWords] (`trimmed` then true); null for no word.
({int start, int end, bool trimmed})? dragSpan(String text, int start, int end) {
  if (start >= end) return null;
  final a = wordAt(text, start)?.$1 ?? start;
  final b = wordAt(text, end - 1)?.$2 ?? end;
  return spanWords(text, a, b);
}

/// The boxes to paint for [start, end) of a page: one per line, line breaks
/// left out.
List<PdfRect> lineRects(String text, List<PdfRect> charRects, int start, int end) {
  final out = <PdfRect>[];
  final to = end < charRects.length ? end : charRects.length;
  PdfRect? line;
  for (var i = start < 0 ? 0 : start; i < to; i++) {
    if (i < text.length && (text[i] == '\n' || text[i] == '\r')) continue;
    final r = charRects[i];
    final middle = (r.top + r.bottom) / 2;
    if (line != null && middle <= line.top && middle >= line.bottom) {
      line = line.merge(r);
    } else {
      if (line != null) out.add(line);
      line = r;
    }
  }
  if (line != null) out.add(line);
  return out;
}
