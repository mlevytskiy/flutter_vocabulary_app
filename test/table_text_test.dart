import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/table/table_text.dart';

/// words-from-table review-3: a table download's bytes as text, by the
/// response charset or, without one, by a guess.
Uint8List b(List<int> bytes) => Uint8List.fromList(bytes);

// Windows-1251 bytes: кіт, then ї є ґ Ё №
const cp1251Cat = [0xEA, 0xB3, 0xF2]; // кіт
const cp1251Rest = [0xBF, 0xBA, 0xB4, 0xA8, 0xB9]; // їєґЁ№

Uint8List utf16le(String s, {bool bom = true}) => b([
      if (bom) ...[0xFF, 0xFE],
      for (final u in s.codeUnits) ...[u & 0xFF, u >> 8],
    ]);

Uint8List utf16be(String s, {bool bom = true}) => b([
      if (bom) ...[0xFE, 0xFF],
      for (final u in s.codeUnits) ...[u >> 8, u & 0xFF],
    ]);

void main() {
  group('with a charset', () {
    test('utf-8 (BOM kept for the CSV reader to strip)', () {
      expect(decodeTableBytes(b(utf8.encode('cat,кіт')), 'utf-8'), 'cat,кіт');
      expect(decodeTableBytes(b(utf8.encode('cat,кіт')), 'UTF8'), 'cat,кіт');
    });
    test('windows-1251 and cp1251', () {
      final bytes = b([...ascii.encode('cat,'), ...cp1251Cat, ...cp1251Rest]);
      expect(decodeTableBytes(bytes, 'windows-1251'), 'cat,кітїєґЁ№');
      expect(decodeTableBytes(bytes, '"CP1251"'), 'cat,кітїєґЁ№');
    });
    test('iso-8859-1 and latin1', () {
      final bytes = b([...ascii.encode('caf'), 0xE9, ...ascii.encode(',na'), 0xEF, 0x76, 0x65]);
      expect(decodeTableBytes(bytes, 'iso-8859-1'), 'café,naïve');
      expect(decodeTableBytes(bytes, 'latin1'), 'café,naïve');
    });
    test('utf-16 by its BOM, little or big endian', () {
      expect(decodeTableBytes(utf16le('cat,кіт'), 'utf-16'), '﻿cat,кіт');
      expect(decodeTableBytes(utf16be('cat,кіт'), 'utf-16'), '﻿cat,кіт');
    });
  });

  group('without a charset', () {
    test('strict UTF-8 first', () {
      expect(decodeTableBytes(b(utf8.encode('cat,кіт\ndog,пес')), null), 'cat,кіт\ndog,пес');
    });
    test('then a UTF-16 BOM', () {
      expect(decodeTableBytes(utf16le('cat,кіт'), null), '﻿cat,кіт');
      expect(decodeTableBytes(utf16be('cat,кіт'), null), '﻿cat,кіт');
    });
    test('then windows-1251 when Cyrillic-heavy', () {
      final bytes = b([...ascii.encode('cat,'), ...cp1251Cat, ...ascii.encode('\ndog,'), 0xEF, 0xE5, 0xF1]);
      expect(decodeTableBytes(bytes, null), 'cat,кіт\ndog,пес');
    });
    test('else latin1', () {
      final bytes = b([...ascii.encode('cafe,caf'), 0xE9, ...ascii.encode('\nnaive,na'), 0xEF, ...ascii.encode('ve')]);
      expect(decodeTableBytes(bytes, null), 'cafe,café\nnaive,naïve');
    });
    test('an unknown charset is guessed the same way', () {
      expect(decodeTableBytes(b(utf8.encode('cat,кіт')), 'x-unknown'), 'cat,кіт');
    });
  });
}
