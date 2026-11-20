import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart' show PdfPoint, PdfRect;

import 'package:flutter_vocabulary_app/core/pdf/pdf_hit_test.dart';

/// words-from-pdf T13 (ADR-0003, AC-03, AC-04, AC-25): from a point in PDF
/// page coordinates (origin bottom-left, y up) to a character index, and a
/// drag's range on one page.
void main() {
  // "ab cd" on one line, 10 pt per char, from x=0, between y=100 and y=112;
  // then a line break and "ef" on the line below (y 80..92).
  const text = 'ab cd\nef';
  final rects = <PdfRect>[
    for (var i = 0; i < 5; i++) PdfRect(i * 10.0, 112, i * 10.0 + 10, 100),
    const PdfRect(50, 112, 50, 100), // the generated line break
    const PdfRect(0, 92, 10, 80),
    const PdfRect(10, 92, 20, 80),
  ];

  group('charIndexAt', () {
    test('a point inside a box gives that box', () {
      expect(charIndexAt(rects, const PdfPoint(15, 105)), 1);
      expect(charIndexAt(rects, const PdfPoint(35, 110)), 3);
      expect(charIndexAt(rects, const PdfPoint(12, 85)), 7);
    });

    test('a point near a box gives the nearest within 8 pt', () {
      expect(charIndexAt(rects, const PdfPoint(5, 118)), 0, reason: '6 pt above "a"');
      expect(charIndexAt(rects, const PdfPoint(47, 96)), 4, reason: 'between the lines, nearer "d"');
    });

    test('a point farther than 8 pt from every box gives null', () {
      expect(charIndexAt(rects, const PdfPoint(5, 121)), isNull);
      expect(charIndexAt(rects, const PdfPoint(200, 50)), isNull);
      expect(charIndexAt(const [], const PdfPoint(0, 0)), isNull);
    });
  });

  group('dragRange', () {
    test('start and end on one page give the range in text order, end exclusive', () {
      expect(dragRange(3, 2, 3, 9), (2, 10));
      expect(dragRange(3, 9, 3, 2), (2, 10), reason: 'a drag backwards');
      expect(dragRange(3, 4, 3, 4), (4, 5));
    });

    test('a drag that ends on another page gives null (AC-25)', () {
      expect(dragRange(3, 2, 4, 1), isNull);
    });
  });

  group('dragSpan', () {
    test('expands to whole words', () {
      const t = 'Please take into account the cost.';
      final s = dragSpan(t, 9, 22)!; // "ke into acco"
      expect(t.substring(s.start, s.end), 'take into account');
      expect(s.trimmed, isFalse);
    });

    test('a press on one character is its word', () {
      const t = 'Please take into account';
      final s = dragSpan(t, 8, 9)!;
      expect(t.substring(s.start, s.end), 'take');
    });

    test('keeps only the first 6 words and says so (AC-04)', () {
      const t = 'one two three four five six seven eight';
      final s = dragSpan(t, 0, t.length)!;
      expect(t.substring(s.start, s.end), 'one two three four five six');
      expect(s.trimmed, isTrue);
    });

    test('a range of white space only gives null', () {
      expect(dragSpan('a   b', 2, 3), isNull);
    });
  });

  group('lineRects', () {
    test('one rect per line, line breaks left out', () {
      final out = lineRects(text, rects, 3, 8); // "cd\nef"
      expect(out.length, 2);
      expect((out[0].left, out[0].right, out[0].top, out[0].bottom), (30.0, 50.0, 112.0, 100.0));
      expect((out[1].left, out[1].right, out[1].top, out[1].bottom), (0.0, 20.0, 92.0, 80.0));
    });

    test('a range outside the boxes gives nothing', () {
      expect(lineRects(text, rects, 20, 25), isEmpty);
    });
  });
}
