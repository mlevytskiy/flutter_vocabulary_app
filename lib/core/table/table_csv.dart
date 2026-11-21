// A small RFC 4180 CSV reader for the words-from-table import (ADR-0002,
// AC-04, AC-07, AC-08). Pure Dart, no package.

/// A table read from CSV text.
class TableData {
  const TableData({
    required this.rows,
    required this.truncated,
    required this.separator,
    this.columnsCut = false,
  });

  /// Every row has the same number of cells.
  final List<List<String>> rows;

  /// True when the table had more than [maxTableRows] rows and was cut.
  final bool truncated;

  /// The separator found: `,` `;` or a tab.
  final String separator;

  /// True when a row had more than [maxTableColumns] cells and the rest were
  /// dropped.
  final bool columnsCut;
}

/// At most 1 000 data rows plus one row for a header, so 1 001 rows are kept.
/// The reader does not know if there is a header: the rows after the first
/// one are counted, so a table without a header keeps 1 001 rows and a
/// consumer that wants 1 000 drops the last.
const maxTableRows = 1001;

/// At most 50 columns are read; the cells after them are dropped.
const maxTableColumns = 50;

/// The longest text kept from one cell (the "…" counts).
const maxCellChars = 500;

/// Reads CSV [text]: strips a BOM, detects the separator, honours quotes,
/// skips blank lines, pads short rows, cuts at [maxTableRows] rows and
/// [maxTableColumns] columns.
TableData readCsvTable(String text) {
  if (text.startsWith('﻿')) text = text.substring(1);
  final separator = _detectSeparator(text);
  final all = _parse(text, separator, maxTableRows + 1);
  final truncated = all.length > maxTableRows;
  final rows = truncated ? all.sublist(0, maxTableRows) : all;
  var width = 0;
  var columnsCut = false;
  for (final r in rows) {
    if (r.length > maxTableColumns) {
      r.removeRange(maxTableColumns, r.length);
      columnsCut = true;
    }
    if (r.length > width) width = r.length;
  }
  for (final r in rows) {
    while (r.length < width) {
      r.add('');
    }
  }
  return TableData(rows: rows, truncated: truncated, separator: separator, columnsCut: columnsCut);
}

/// A cell as text: line breaks become "; ", trimmed, cut to 500 characters
/// ending in "…" (AC-04).
String cellText(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'\s*(\r\n|\r|\n)\s*'), '; ').trim();
  if (s.length > maxCellChars) s = '${s.substring(0, maxCellChars - 1)}…';
  return s;
}

/// The separator that gives the most consistent column count (more than one
/// column) over the first 5 lines; ties go to the more columns, then `,`.
String _detectSeparator(String text) {
  const candidates = [',', ';', '\t'];
  var best = ',';
  var bestScore = -1;
  var bestCols = 0;
  for (final sep in candidates) {
    final rows = _parse(text, sep, 5);
    if (rows.isEmpty) continue;
    final counts = <int, int>{};
    for (final r in rows) {
      counts[r.length] = (counts[r.length] ?? 0) + 1;
    }
    var cols = 0;
    var score = 0;
    counts.forEach((c, n) {
      if (n > score || (n == score && c > cols)) {
        score = n;
        cols = c;
      }
    });
    if (cols < 2) continue;
    if (score > bestScore || (score == bestScore && cols > bestCols)) {
      best = sep;
      bestScore = score;
      bestCols = cols;
    }
  }
  return best;
}

/// Parses up to [limit] non-blank records.
List<List<String>> _parse(String text, String sep, int limit) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;
  var quotedCell = false;
  final n = text.length;

  void endCell() {
    row.add(cell.toString());
    cell.clear();
    quotedCell = false;
  }

  void endRow() {
    endCell();
    final blank = row.length == 1 && row[0].trim().isEmpty;
    if (!blank) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < n && rows.length < limit; i++) {
    final ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < n && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"' && cell.isEmpty && !quotedCell) {
      inQuotes = true;
      quotedCell = true;
    } else if (ch == sep) {
      endCell();
    } else if (ch == '\r' || ch == '\n') {
      if (ch == '\r' && i + 1 < n && text[i + 1] == '\n') i++;
      endRow();
    } else {
      cell.write(ch);
    }
  }
  if (rows.length < limit && (cell.isNotEmpty || row.isNotEmpty || quotedCell)) endRow();
  return rows;
}
