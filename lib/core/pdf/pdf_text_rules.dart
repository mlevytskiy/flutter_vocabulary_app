// Pure rules for PDF page text (words-from-pdf T2). Positions are character
// indices into a page's `PdfPageText.fullText`; no pdfrx import here.

import 'pdf_ligatures.dart';

/// Most pages one import reads (AC-12).
const pdfMaxPages = 50;

/// Most characters of text one import sends (AC-12): 150 000 is accepted.
const pdfTextLimit = 150000;

/// Most words in one highlight (AC-04).
const pdfMaxHighlightWords = 6;

/// Longest sentence kept with a highlight.
const pdfMaxSentenceChars = 300;

// A word: letters (with combining accents), digits, apostrophes (' ’ ‘ ʼ) and
// soft hyphens, with hyphens inside it (- ‐ ‑), also a hyphen at a line end
// ("reluc-\ntant" is one word). PDFs write these characters in many forms
// (owner, 2026-11-20: a phrase broke where the system did not know a symbol).
// Private-use characters are letters too: PDFium returns some fonts'
// ligatures ("ff", "tt") as one, see [PdfLigatures].
const _wordChars = r"\p{L}\p{M}\p{N}\p{Co}'’‘ʼ­";
final _word = RegExp('[$_wordChars]+(?:[-‐‑](?:[ \\t]*\\n\\s*)?[$_wordChars]+)*', unicode: true);
final _lineBreakHyphen = RegExp(r'(?<=[\p{L}\p{N}])-[ \t]*\n\s*(?=[\p{L}\p{N}])', unicode: true);

// Invisible marks PDFs put in text: soft hyphen, zero-width spaces and
// joiners, word joiner, byte-order mark, and PDFium's U+FFFE / U+0002 markers.
final _invisible = RegExp('[­​-‍⁠﻿￾\u0002]');

// Two words on one line: any horizontal space (normal, non-breaking, thin,
// narrow and the other Unicode spaces) or tab, and invisible marks, never a
// line break or punctuation.
final _wordGap = RegExp('^[\\p{Zs}\\t​-‍⁠﻿￾\u0002]+\$', unicode: true);

const _ligatures = {
  'ﬀ': 'ff',
  'ﬁ': 'fi',
  'ﬂ': 'fl',
  'ﬃ': 'ffi',
  'ﬄ': 'ffl',
};

/// Plain text: line-break hyphens joined, ligatures written as letters,
/// white space folded to single spaces and trimmed (AC-05). [ligatures]
/// first writes this PDF's private-use ligatures as their letters.
String cleanText(String text, {PdfLigatures? ligatures}) {
  var s = (ligatures?.apply(text) ?? text).replaceAll(_lineBreakHyphen, '').replaceAll(_invisible, '').replaceAll('‑', '-');
  _ligatures.forEach((k, v) => s = s.replaceAll(k, v));
  return s.replaceAll(RegExp(r'[\s\p{Zs}]+', unicode: true), ' ').trim();
}

/// The word around [index] as (start, end) with end exclusive, or null when
/// [index] is not on a word.
(int, int)? wordAt(String text, int index) {
  if (index < 0 || index >= text.length) return null;
  final from = index > 200 ? index - 200 : 0;
  final to = index + 200 < text.length ? index + 200 : text.length;
  for (final m in _word.allMatches(text.substring(from, to))) {
    final s = from + m.start, e = from + m.end;
    if (index >= s && index < e && !_isSpace(text[index])) return (s, e);
  }
  return null;
}

bool _isSpace(String ch) => ch.trim().isEmpty;

/// True when [from, to) of [text] is only horizontal space (any Unicode
/// space, tab) or invisible marks — two words on the same line with nothing
/// else between them (owner, 2026-11-20).
bool isWordGap(String text, int from, int to) =>
    from >= 0 && to <= text.length && from < to && _wordGap.hasMatch(text.substring(from, to));

/// How many words [start, end) of [text] holds.
int wordCount(String text, int start, int end) {
  final a = start < 0 ? 0 : start;
  final b = end > text.length ? text.length : end;
  return a >= b ? 0 : _word.allMatches(text.substring(a, b)).length;
}

/// The words inside [start, end) cut to the first [pdfMaxHighlightWords]:
/// the span's own start and end, and whether words were cut off. Null when
/// the range holds no word.
({int start, int end, bool trimmed})? spanWords(String text, int start, int end) {
  final a = start < 0 ? 0 : start;
  final b = end > text.length ? text.length : end;
  if (a >= b) return null;
  final ms = _word.allMatches(text.substring(a, b)).toList();
  if (ms.isEmpty) return null;
  final last = ms.length > pdfMaxHighlightWords ? ms[pdfMaxHighlightWords - 1] : ms.last;
  return (
    start: a + ms.first.start,
    end: a + last.end,
    trimmed: ms.length > pdfMaxHighlightWords,
  );
}

/// The clean sentence holding [start, end), at most [pdfMaxSentenceChars].
String sentenceAround(String text, int start, int end, {PdfLigatures? ligatures}) {
  final a = start < 0 ? 0 : start;
  final b = end > text.length ? text.length : end;
  var s = a;
  while (s > 0 && !_endsSentence(text, s - 1)) {
    s--;
  }
  var e = b;
  while (e < text.length) {
    if (_endsSentence(text, e - 1) && e > b) break;
    e++;
  }
  if (e - s > pdfMaxSentenceChars) {
    final room = pdfMaxSentenceChars - (b - a);
    var ws = a - (room > 0 ? room ~/ 2 : 0);
    if (ws < s) ws = s;
    var we = ws + pdfMaxSentenceChars;
    if (we > e) {
      we = e;
      ws = we - pdfMaxSentenceChars;
      if (ws < s) ws = s;
    }
    s = ws;
    e = we;
  }
  var out = cleanText(text.substring(s, e), ligatures: ligatures);
  if (out.length > pdfMaxSentenceChars) out = out.substring(0, pdfMaxSentenceChars);
  return out;
}

// True when the character at [i] closes a sentence: . ! ? followed by white space.
bool _endsSentence(String t, int i) {
  if (i < 0 || i >= t.length) return false;
  final c = t[i];
  if (c != '.' && c != '!' && c != '?') return false;
  return i + 1 >= t.length || _isSpace(t[i + 1]);
}

/// The page range a PDF opens with: all pages, or 1 to 50 for a longer PDF.
(int, int) defaultPageRange(int pageCount) =>
    (1, pageCount > pdfMaxPages ? pdfMaxPages : pageCount);

/// A range a to b inside 1 to [pageCount] of at most [pdfMaxPages] pages.
bool isValidPageRange(int first, int last, int pageCount) =>
    first >= 1 && last <= pageCount && first <= last && last - first + 1 <= pdfMaxPages;

/// Whether [characters] of page text may be sent (150 000 yes, 150 001 no).
bool isTextWithinLimit(int characters) => characters <= pdfTextLimit;
