import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/table/table_csv.dart';

/// words-from-table W1 (AC-04, AC-07, AC-08).
void main() {
  test('comma CSV with quotes, "" escapes, separators and line breaks in quotes', () {
    const csv = 'word,translation\r\n'
        '"hello, world","привіт"\r\n'
        '"say ""hi""",\n'
        '"two\nlines","a;b"\n';
    final t = readCsvTable(csv);
    expect(t.separator, ',');
    expect(t.truncated, false);
    expect(t.rows, [
      ['word', 'translation'],
      ['hello, world', 'привіт'],
      ['say "hi"', ''],
      ['two\nlines', 'a;b'],
    ]);
  });

  test('a UTF-8 byte-order mark is stripped', () {
    final t = readCsvTable('﻿word,translation\nhi,привіт\n');
    expect(t.rows.first, ['word', 'translation']);
  });

  test('semicolon separator is detected even with commas inside cells', () {
    final t = readCsvTable('a, b;c\nd;e\ng;h\n');
    expect(t.separator, ';');
    expect(t.rows, [
      ['a, b', 'c'],
      ['d', 'e'],
      ['g', 'h'],
    ]);
  });

  test('tab separator is detected', () {
    final t = readCsvTable('cat\tкіт\ndog\tпес\n');
    expect(t.separator, '\t');
    expect(t.rows, [
      ['cat', 'кіт'],
      ['dog', 'пес'],
    ]);
  });

  test('blank lines are skipped and short rows padded', () {
    final t = readCsvTable('a,b,c\n\n1,2\n   \n\n4,5,6\n');
    expect(t.rows, [
      ['a', 'b', 'c'],
      ['1', '2', ''],
      ['4', '5', '6'],
    ]);
  });

  test('the row limit: header + 1 000 rows stay, one more is cut and flagged', () {
    String make(int dataRows) =>
        'w,t\n${List.generate(dataRows, (i) => 'w$i,t$i').join('\n')}\n';
    final ok = readCsvTable(make(1000));
    expect(ok.rows.length, 1001);
    expect(ok.truncated, false);
    final cut = readCsvTable(make(1001));
    expect(cut.rows.length, 1001);
    expect(cut.rows.last, ['w999', 't999']);
    expect(cut.truncated, true);
  });

  test('review-5: at most 50 columns are read, extra cells dropped and flagged', () {
    String line(int n, String p) => List.generate(n, (i) => '$p$i').join(',');
    final ok = readCsvTable('${line(50, 'h')}\n${line(50, 'v')}\n');
    expect(ok.rows.first.length, 50);
    expect(ok.columnsCut, false);
    final cut = readCsvTable('${line(50, 'h')}\n${line(51, 'v')}\n');
    expect(maxTableColumns, 50);
    expect(cut.rows.map((r) => r.length), [50, 50]);
    expect(cut.rows.last.last, 'v49');
    expect(cut.columnsCut, true);
  });

  group('cellText', () {
    test('folds line breaks to "; " and trims', () {
      expect(cellText('  a\r\nb\nc  '), 'a; b; c');
    });
    test('500 characters stay, 501 become 500 ending in …', () {
      final s500 = 'x' * 500;
      expect(cellText(s500), s500);
      final cut = cellText('x' * 501);
      expect(cut.length, 500);
      expect(cut, '${'x' * 499}…');
    });
  });
}
