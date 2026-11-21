// A table download's bytes as text (words-from-table review-3): by the
// response charset, else strict UTF-8, a UTF-16 byte-order mark, Windows-1251
// for Cyrillic-heavy bytes, else Latin-1. Pure Dart, no package.

import 'dart:convert';
import 'dart:typed_data';

/// [bytes] decoded by [charset] (the content-type's `charset=`, any case,
/// quotes allowed) when it is UTF-8, Windows-1251, Latin-1 or UTF-16; else
/// guessed. A byte-order mark stays as U+FEFF for the CSV reader to strip.
String decodeTableBytes(Uint8List bytes, String? charset) {
  switch (_charsetName(charset)) {
    case 'utf-8' || 'utf8':
      return utf8.decode(bytes, allowMalformed: true);
    case 'windows-1251' || 'cp1251' || 'x-cp1251' || 'cp-1251':
      return _decodeCp1251(bytes);
    case 'iso-8859-1' || 'iso8859-1' || 'latin1' || 'latin-1' || 'l1':
      return latin1.decode(bytes);
    case 'utf-16' || 'utf16':
      return _decodeUtf16(bytes, bigEndian: _bomBigEndian(bytes) ?? false);
    case 'utf-16le':
      return _decodeUtf16(bytes, bigEndian: false);
    case 'utf-16be':
      return _decodeUtf16(bytes, bigEndian: true);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    // not UTF-8
  }
  final bigEndian = _bomBigEndian(bytes);
  if (bigEndian != null) return _decodeUtf16(bytes, bigEndian: bigEndian);
  return _looksCyrillic(bytes) ? _decodeCp1251(bytes) : latin1.decode(bytes);
}

String _charsetName(String? charset) =>
    (charset ?? '').trim().replaceAll('"', '').replaceAll("'", '').toLowerCase();

/// True for a big-endian UTF-16 BOM, false for little-endian, null for none.
bool? _bomBigEndian(Uint8List b) {
  if (b.length < 2) return null;
  if (b[0] == 0xFE && b[1] == 0xFF) return true;
  if (b[0] == 0xFF && b[1] == 0xFE) return false;
  return null;
}

String _decodeUtf16(Uint8List b, {required bool bigEndian}) {
  final units = Uint16List(b.length ~/ 2);
  for (var i = 0; i < units.length; i++) {
    final hi = b[2 * i + (bigEndian ? 0 : 1)];
    final lo = b[2 * i + (bigEndian ? 1 : 0)];
    units[i] = hi << 8 | lo;
  }
  return String.fromCharCodes(units);
}

/// High bytes 0xC0–0xFF (Windows-1251 А–я) are most of the high bytes and
/// at least 30% of the letters: Cyrillic words, not a few accented Latin
/// letters.
bool _looksCyrillic(Uint8List b) {
  var high = 0, cyr = 0, latinLetters = 0;
  for (final x in b) {
    if (x >= 0x80) {
      high++;
      if (x >= 0xC0) cyr++;
    } else if ((x >= 0x41 && x <= 0x5A) || (x >= 0x61 && x <= 0x7A)) {
      latinLetters++;
    }
  }
  return cyr * 2 > high && cyr * 10 >= (latinLetters + high) * 3;
}

String _decodeCp1251(Uint8List b) {
  final out = StringBuffer();
  for (final x in b) {
    if (x < 0x80) {
      out.writeCharCode(x);
    } else if (x >= 0xC0) {
      out.writeCharCode(0x0410 + x - 0xC0); // А–я
    } else {
      out.writeCharCode(_cp1251High[x - 0x80]);
    }
  }
  return out.toString();
}

/// Windows-1251 bytes 0x80–0xBF (0x98 is unassigned: U+FFFD).
const _cp1251High = [
  0x0402, 0x0403, 0x201A, 0x0453, 0x201E, 0x2026, 0x2020, 0x2021, // 80
  0x20AC, 0x2030, 0x0409, 0x2039, 0x040A, 0x040C, 0x040B, 0x040F, // 88
  0x0452, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, // 90
  0xFFFD, 0x2122, 0x0459, 0x203A, 0x045A, 0x045C, 0x045B, 0x045F, // 98
  0x00A0, 0x040E, 0x045E, 0x0408, 0x00A4, 0x0490, 0x00A6, 0x00A7, // A0
  0x0401, 0x00A9, 0x0404, 0x00AB, 0x00AC, 0x00AD, 0x00AE, 0x0407, // A8
  0x00B0, 0x00B1, 0x0406, 0x0456, 0x0491, 0x00B5, 0x00B6, 0x00B7, // B0
  0x0451, 0x2116, 0x0454, 0x00BB, 0x0458, 0x0405, 0x0455, 0x0457, // B8
];
