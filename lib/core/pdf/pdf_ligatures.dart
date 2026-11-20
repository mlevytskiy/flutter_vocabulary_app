// Ligatures PDFium returns as private-use characters (owner, 2026-11-20):
// some fonts draw "ff" or "tt" as one glyph that has no Unicode letters, so
// "differ" reads "dier". The code differs per font, so the letters are
// found from the words the code stands in. Pure; no pdfrx import here.

import '../services/subtitle_ignored_words.dart' show subtitleCommonWordSet;

/// The words a ligature guess is checked against: everyday English, lower case.
Set<String> get pdfLigatureDictionary => subtitleCommonWordSet;

/// The letters a ligature glyph may stand for.
const pdfLigatureCandidates = ['ff', 'fi', 'fl', 'ffi', 'ffl', 'tt', 'ft', 'st', 'ct', 'fj', 'Th'];

final _privateUse = RegExp(r'\p{Co}', unicode: true);
final _wordWithCode = RegExp(r"[\p{L}\p{M}\p{Co}'’]*\p{Co}[\p{L}\p{M}\p{Co}'’]*", unicode: true);

/// The private-use codes of one PDF and the letters each one reads as.
class PdfLigatures {
  const PdfLigatures(this.resolved);

  static const none = PdfLigatures({});

  /// Code → letters; a code that could not be told apart is not here.
  final Map<String, String> resolved;

  /// [text] with every resolved code written as its letters; an unresolved
  /// code is kept, so no text is lost.
  String apply(String text) {
    if (resolved.isEmpty || !_privateUse.hasMatch(text)) return text;
    return text.replaceAllMapped(_privateUse, (m) => resolved[m[0]!] ?? m[0]!);
  }
}

/// True when [word] (lower case) is in [dictionary] or is a simple form of
/// a word there: + s, es, ed, ing, er, ers, or a final e dropped before ing,
/// er, ers, ed ("making", "writers").
bool isPdfDictionaryWord(String word, Set<String> dictionary) {
  if (dictionary.contains(word)) return true;
  for (final suffix in const ['s', 'es', 'ed', 'ing', 'er', 'ers']) {
    if (word.length <= suffix.length + 1 || !word.endsWith(suffix)) continue;
    final stem = word.substring(0, word.length - suffix.length);
    if (dictionary.contains(stem)) return true;
    if (suffix != 's' && suffix != 'es' && dictionary.contains('${stem}e')) return true;
  }
  return false;
}

/// For every private-use code inside a word of [pageTexts]: the candidate
/// that turns the most of its words into [dictionary] words, when at least
/// one does and no other candidate does as many. Other codes stay unresolved.
PdfLigatures resolvePdfLigatures(Iterable<String> pageTexts, Set<String> dictionary) {
  final words = <String, Set<String>>{}; // code → distinct words holding it
  for (final text in pageTexts) {
    for (final m in _wordWithCode.allMatches(text)) {
      final w = m[0]!;
      for (final c in _privateUse.allMatches(w)) {
        (words[c[0]!] ??= <String>{}).add(w);
      }
    }
  }
  final out = <String, String>{};
  words.forEach((code, ws) {
    var best = '', bestHits = 0, secondHits = 0;
    for (final letters in pdfLigatureCandidates) {
      var hits = 0;
      for (final w in ws) {
        if (isPdfDictionaryWord(w.replaceAll(code, letters).toLowerCase(), dictionary)) hits++;
      }
      if (hits > bestHits) {
        secondHits = bestHits;
        bestHits = hits;
        best = letters;
      } else if (hits > secondHits) {
        secondHits = hits;
      }
    }
    if (bestHits >= 1 && bestHits > secondHits) out[code] = best;
  });
  return PdfLigatures(out);
}
