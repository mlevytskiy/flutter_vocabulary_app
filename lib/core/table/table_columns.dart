// Guesses for the words-from-table dialog and the rows that become words
// (ADR-0002, AC-02, AC-04, AC-05). Pure Dart.

import 'table_csv.dart';

/// Which column fills each choice; null is "None".
class TableColumns {
  const TableColumns({this.word, this.translation, this.definition, this.context});

  final int? word;
  final int? translation;
  final int? definition;
  final int? context;
}

typedef TableCandidate = ({String word, String translation, String definition, String context});

typedef TableCandidates = ({
  List<TableCandidate> candidates,
  int skipped,
  int skippedOtherLanguage,
});

const _wordNames = {'word', 'term', 'english', 'en', 'phrase'};
const _translationNames = {'translation', 'ukrainian', 'uk', 'переклад'};
const _definitionNames = {'definition', 'meaning'};
const _contextNames = {'context', 'example', 'sentence'};
const _knownHeaderNames = {
  ..._wordNames,
  ..._translationNames,
  ..._definitionNames,
  ..._contextNames,
};

const _languages = {
  'english', 'ukrainian', 'українська', 'англійська', 'russian', 'german',
  'french', 'spanish', 'italian', 'polish', 'portuguese', 'czech', 'dutch',
  'en', 'uk', 'ua', 'ukr', 'eng', 'ru', 'de', 'fr', 'es', 'it', 'pl', 'pt', 'cs', 'nl',
};

const _englishNames = {'english', 'en', 'eng', 'англійська', 'английский'};
const _ukrainianNames = {'ukrainian', 'uk', 'ua', 'ukr', 'українська', 'украинский'};

final _cyrillic = RegExp(r'[Ѐ-ӿ]');
final _latin = RegExp(r'[A-Za-zÀ-ɏ]');
final _number = RegExp(r'^[\d\s.,:;/-]+$');

double _cyrillicShare(String s) {
  final c = _cyrillic.allMatches(s).length;
  final l = c + _latin.allMatches(s).length;
  return l == 0 ? 0 : c / l;
}

bool _hasLatin(String s) => _latin.hasMatch(s);

String _norm(String s) => s.trim().toLowerCase();

List<List<String>> _body(TableData d, bool header) =>
    header && d.rows.isNotEmpty ? d.rows.sublist(1) : d.rows;

List<String> _column(List<List<String>> rows, int c) =>
    [for (final r in rows) if (c < r.length && r[c].trim().isNotEmpty) r[c]];

/// True when the first row looks like a header: it names a known column, or
/// it has no Cyrillic and differs in kind from the rows below (a column that
/// is Cyrillic or numeric below but not in the first row).
bool guessHeader(TableData data) {
  if (data.rows.isEmpty) return false;
  final first = data.rows.first;
  final below = data.rows.sublist(1);
  // A language name over more language names is data (a Google Translate
  // export without a header, AC-05), not a header name.
  for (var c = 0; c < first.length; c++) {
    if (_knownHeaderNames.contains(_norm(first[c])) && !isLanguageColumn([first[c], ..._column(below, c)])) {
      return true;
    }
  }
  if (first.any(_cyrillic.hasMatch)) return false;
  for (var c = 0; c < first.length; c++) {
    final values = _column(below, c);
    if (values.isEmpty) continue;
    final cyr = values.where((v) => _cyrillicShare(v) >= 0.5).length;
    final num = values.where((v) => _number.hasMatch(v.trim())).length;
    final head = first[c].trim();
    if (head.isEmpty) continue;
    if (cyr / values.length >= 0.8 && _cyrillicShare(head) < 0.5) return true;
    if (num / values.length >= 0.8 && !_number.hasMatch(head)) return true;
  }
  return false;
}

/// True when every non-empty value is a language name or ISO code, and
/// there is at least one.
bool isLanguageColumn(Iterable<String> values) {
  var any = false;
  for (final v in values) {
    if (v.trim().isEmpty) continue;
    if (!_languages.contains(_norm(v))) return false;
    any = true;
  }
  return any;
}

List<int> _textColumns(TableData data, bool header) {
  final body = _body(data, header);
  final width = data.rows.isEmpty ? 0 : data.rows.first.length;
  return [
    for (var c = 0; c < width; c++)
      if (!isLanguageColumn(_column(body, c))) c,
  ];
}

List<int> _languageColumns(TableData data, bool header) {
  final body = _body(data, header);
  final width = data.rows.isEmpty ? 0 : data.rows.first.length;
  return [
    for (var c = 0; c < width; c++)
      if (isLanguageColumn(_column(body, c))) c,
  ];
}

/// A Google Translate "Saved" export: two language columns and two text
/// columns (AC-05).
bool isTranslateExport(TableData data, bool header) =>
    _languageColumns(data, header).length == 2 && _textColumns(data, header).length == 2;

/// Pre-selects the four choices: header names first, else a column at least
/// half Cyrillic is the translation and the other text column with Latin
/// letters is the word. Language columns are never chosen; one column fills
/// one choice.
TableColumns guessColumns(TableData data, bool header) {
  final body = _body(data, header);
  final text = _textColumns(data, header);
  final used = <int>{};
  int? word, translation, definition, context;

  if (header && data.rows.isNotEmpty) {
    final names = data.rows.first;
    int? pick(Set<String> set) {
      for (final c in text) {
        if (!used.contains(c) && c < names.length && set.contains(_norm(names[c]))) {
          used.add(c);
          return c;
        }
      }
      return null;
    }

    word = pick(_wordNames);
    translation = pick(_translationNames);
    definition = pick(_definitionNames);
    context = pick(_contextNames);
  }

  if (translation == null) {
    for (final c in text) {
      if (used.contains(c)) continue;
      final values = _column(body, c);
      if (values.isEmpty) continue;
      final cyr = values.where((v) => _cyrillicShare(v) >= 0.5).length;
      if (cyr / values.length >= 0.5) {
        translation = c;
        used.add(c);
        break;
      }
    }
  }
  if (word == null) {
    for (final c in text) {
      if (used.contains(c)) continue;
      if (_column(body, c).any(_hasLatin)) {
        word = c;
        used.add(c);
        break;
      }
    }
  }
  if (isTranslateExport(data, header) && (word == null || translation == null)) {
    // Rows run in both directions, so the column shares can be mixed: the
    // two text columns are the pair, each row decides the side.
    final rest = text.where((c) => c != word && c != translation).toList();
    word ??= rest.removeAt(0);
    translation ??= rest.first;
  }
  return TableColumns(word: word, translation: translation, definition: definition, context: context);
}

/// The words to import: rows without a word, repeats (trimmed, any case) and
/// words already in the collection are counted in `skipped`; in a Google
/// Translate export each row's language columns decide: the cell whose
/// language says English is the word and the one saying Ukrainian the
/// translation; a row whose pair is not English + Ukrainian is counted in
/// `skippedOtherLanguage` (AC-05). At most 1 000 data rows.
TableCandidates tableCandidates(
  TableData data,
  TableColumns columns,
  bool header,
  Iterable<String> collectionWords,
) {
  final rows = _body(data, header).take(maxTableRows - 1).toList();
  final seen = {for (final w in collectionWords) _norm(w)};
  final out = <TableCandidate>[];
  var skipped = 0;
  var other = 0;

  final text = _textColumns(data, header);
  final langs = _languageColumns(data, header);
  final exportPair = isTranslateExport(data, header) &&
      columns.word != null &&
      columns.translation != null &&
      {columns.word, columns.translation}.containsAll(text);

  String cell(List<String> r, int? c) => c == null || c >= r.length ? '' : cellText(r[c]);

  for (final r in rows) {
    var w = columns.word;
    var tr = columns.translation;
    if (exportPair) {
      if (cell(r, text[0]).isEmpty && cell(r, text[1]).isEmpty) {
        skipped++;
        continue;
      }
      // The n-th language column names the language of the n-th text
      // column; the row's own pair decides which side is the word.
      final a = _norm(cell(r, langs[0])), b = _norm(cell(r, langs[1]));
      if (_englishNames.contains(a) && _ukrainianNames.contains(b)) {
        w = text[0];
        tr = text[1];
      } else if (_ukrainianNames.contains(a) && _englishNames.contains(b)) {
        w = text[1];
        tr = text[0];
      } else {
        other++;
        continue;
      }
    }
    final word = cell(r, w);
    final key = _norm(word);
    if (word.isEmpty || !seen.add(key)) {
      skipped++;
      continue;
    }
    out.add((
      word: word,
      translation: cell(r, tr),
      definition: cell(r, columns.definition),
      context: cell(r, columns.context),
    ));
  }
  return (candidates: out, skipped: skipped, skippedOtherLanguage: other);
}
