import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_text_rules.dart';

void main() {
  group('PDF special characters (owner, 2026-11-20)', () {
    test('words split by a non-breaking, thin or zero-width space are a word gap', () {
      for (final gap in [' ', ' ', ' ', '​', ' ​', '﻿', '￾', '\u0002']) {
        final t = 'take${gap}into';
        expect(isWordGap(t, 4, 4 + gap.length), isTrue, reason: 'gap ${gap.codeUnits}');
      }
    });
    test('a line break, comma or dash is still not a word gap', () {
      expect(isWordGap('take\ninto', 4, 5), isFalse);
      expect(isWordGap('take\r\ninto', 4, 6), isFalse);
      expect(isWordGap('take, into', 4, 6), isFalse);
      expect(isWordGap('take – into', 4, 7), isFalse);
    });
    test('a word keeps accents, typographic apostrophes, soft and non-breaking hyphens', () {
      expect(wordAt('a café here', 3), (2, 7));
      expect(wordAt('I donʼt know', 3), (2, 7));
      expect(wordAt('well‑known fact', 1), (0, 10));
      expect(wordAt('well‐known fact', 1), (0, 10));
      expect(wordAt('reluc­tant lamb', 1), (0, 10));
    });
    test('cleanText drops invisible marks and folds odd spaces', () {
      expect(cleanText('reluc­tant lamb​'), 'reluctant lamb');
      expect(cleanText('well‑known'), 'well-known');
      expect(cleanText('x￾y\u0002z'), 'xyz');
    });
  });

  group('cleanText (AC-05)', () {
    test('joins a word broken across lines', () {
      expect(cleanText('reluc-\ntant'), 'reluctant');
      expect(cleanText('a reluc- \n  tant lamb'), 'a reluctant lamb');
    });
    test('replaces ligatures', () {
      expect(cleanText('ﬁnal ﬂow ﬀ oﬃce baﬄe'),
          'final flow ff office baffle');
    });
    test('keeps a hyphen that is not at a line end', () {
      expect(cleanText('well-known'), 'well-known');
    });
  });

  group('wordAt', () {
    const t = 'The reluc-\ntant lamb, ﬁnal.';
    test('finds the word around an index', () {
      expect(wordAt(t, 5), (4, 15));
      expect(cleanText(t.substring(4, 15)), 'reluctant');
      expect(wordAt(t, 12), (4, 15));
    });
    test('a joined letter belongs to its word', () {
      final i = t.indexOf('ﬁ');
      final w = wordAt(t, i)!;
      expect(cleanText(t.substring(w.$1, w.$2)), 'final');
    });
    test('null on a space, punctuation or out of range', () {
      expect(wordAt(t, 3), isNull);
      expect(wordAt(t, 20), isNull);
      expect(wordAt(t, -1), isNull);
      expect(wordAt(t, 999), isNull);
    });
  });

  group('spanWords (AC-04)', () {
    const t = 'one two three four five six seven eight';
    test('keeps up to 6 words untrimmed', () {
      final s = spanWords(t, 0, 'one two three four five six'.length)!;
      expect(s.trimmed, isFalse);
      expect(t.substring(s.start, s.end), 'one two three four five six');
    });
    test('trims to the first 6 words with a flag', () {
      final s = spanWords(t, 0, t.length)!;
      expect(s.trimmed, isTrue);
      expect(t.substring(s.start, s.end), 'one two three four five six');
    });
    test('drops spaces at the ends; null with no word', () {
      final s = spanWords(t, 3, 8)!;
      expect(t.substring(s.start, s.end), 'two');
      expect(spanWords('  ', 0, 2), isNull);
    });
  });

  group('sentenceAround', () {
    test('returns the sentence holding the span', () {
      const t = 'First one. The osmosis is slow! Last.';
      final i = t.indexOf('osmosis');
      expect(sentenceAround(t, i, i + 7), 'The osmosis is slow!');
    });
    test('is clean text', () {
      const t = 'A reluc-\ntant lamb.';
      expect(sentenceAround(t, 2, 11), 'A reluctant lamb.');
    });
    test('is at most 300 chars and still holds the span', () {
      final t = '${'word ' * 200}target ${'word ' * 200}';
      final i = t.indexOf('target');
      final s = sentenceAround(t, i, i + 6);
      expect(s.length <= 300, isTrue);
      expect(s, contains('target'));
    });
  });

  group('page range (AC-12)', () {
    test('default is all pages up to 50', () {
      expect(defaultPageRange(12), (1, 12));
      expect(defaultPageRange(50), (1, 50));
      expect(defaultPageRange(320), (1, 50));
    });
    test('validates a-b within 1..N and at most 50 pages', () {
      expect(isValidPageRange(1, 12, 12), isTrue);
      expect(isValidPageRange(0, 5, 12), isFalse);
      expect(isValidPageRange(1, 13, 12), isFalse);
      expect(isValidPageRange(5, 4, 12), isFalse);
      expect(isValidPageRange(1, 50, 320), isTrue);
      expect(isValidPageRange(1, 51, 320), isFalse);
      expect(isValidPageRange(100, 149, 320), isTrue);
    });
    test('text limit is exactly 150 000', () {
      expect(pdfTextLimit, 150000);
      expect(isTextWithinLimit(150000), isTrue);
      expect(isTextWithinLimit(150001), isFalse);
    });
  });
}
