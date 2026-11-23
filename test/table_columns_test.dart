import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/table/table_columns.dart';
import 'package:flutter_vocabulary_app/core/table/table_csv.dart';

/// words-from-table W2 (AC-02, AC-04, AC-05).
TableData t(List<List<String>> rows) =>
    TableData(rows: rows, truncated: false, separator: ',');

void main() {
  group('guessHeader', () {
    test('known names make a header, even in Cyrillic', () {
      expect(guessHeader(t([['Word', 'Translation'], ['cat', 'кіт']])), true);
      expect(guessHeader(t([['Слово', 'Переклад'], ['cat', 'кіт']])), true);
    });
    test('English | Ukrainian rows without a header: first row has Cyrillic', () {
      expect(guessHeader(t([['cat', 'кіт'], ['dog', 'пес']])), false);
    });
    test('a first row that differs in kind from the rows below', () {
      expect(guessHeader(t([['Lemma', 'Gloss'], ['cat', 'кіт'], ['dog', 'пес']])), true);
      expect(guessHeader(t([['cat', 'dog'], ['mouse', 'bird']])), false);
    });
    test('AC-05: a language name in a language column is not a header name', () {
      expect(
          guessHeader(t([
            ['English', 'Ukrainian', 'harbour', 'гавань'],
            ['Ukrainian', 'English', 'приплив', 'tide'],
          ])),
          false);
      expect(guessHeader(t([['English', 'Ukrainian'], ['cat', 'кіт']])), true);
    });
  });

  group('review-6: one header name is not enough over data', () {
    test('a single name over a data-like row is no header; two names are', () {
      expect(guessHeader(readCsvTable('example,приклад\nhouse,дім')), false);
      expect(guessHeader(readCsvTable('word,translation\nhouse,дім')), true);
      expect(guessHeader(readCsvTable('Term,Notes\ncat,a pet\ndog,a friend')), false);
    });
  });

  group('isLanguageColumn', () {
    test('only language names or codes', () {
      expect(isLanguageColumn(['English', 'Ukrainian', 'Українська']), true);
      expect(isLanguageColumn(['en', 'UK', 'en']), true);
      expect(isLanguageColumn(['English', 'cat']), false);
      expect(isLanguageColumn(['', '']), false);
    });
  });

  group('guessColumns', () {
    test('English | Ukrainian with and without header', () {
      final rows = [['cat', 'кіт'], ['dog', 'пес']];
      final plain = guessColumns(t(rows), false);
      expect((plain.word, plain.translation), (0, 1));
      final withHeader = guessColumns(t([['x', 'y'], ...rows]), true);
      expect((withHeader.word, withHeader.translation), (0, 1));
      final named = guessColumns(t([['Term', 'Переклад'], ...rows]), true);
      expect((named.word, named.translation), (0, 1));
    });
    test('Ukrainian-first table', () {
      final c = guessColumns(t([['кіт', 'cat'], ['пес', 'dog']]), false);
      expect((c.word, c.translation), (1, 0));
    });
    test('4 columns with definition and context headers', () {
      final c = guessColumns(
          t([
            ['Word', 'Translation', 'Definition', 'Example'],
            ['cat', 'кіт', 'a small pet', 'The cat sleeps.'],
          ]),
          true);
      expect((c.word, c.translation, c.definition, c.context), (0, 1, 2, 3));
    });
    test('one column per choice; Latin-only table has no translation', () {
      final c = guessColumns(t([['cat', 'a pet'], ['dog', 'a barker']]), false);
      expect((c.word, c.translation), (0, null));
      final h = guessColumns(
          t([['word', 'term'], ['cat', 'x']]), true);
      expect((h.word, h.translation), (0, null));
    });
    test('language columns are never guessed', () {
      final rows = [
        ['English', 'Ukrainian', 'cat', 'кіт'],
        ['English', 'Ukrainian', 'dog', 'пес'],
      ];
      final c = guessColumns(t(rows), false);
      expect((c.word, c.translation), (2, 3));
    });
  });

  group('Google Translate export', () {
    final en = [
      ['English', 'Ukrainian', 'cat', 'кіт'],
      ['Ukrainian', 'English', 'пес', 'dog'],
      ['German', 'English', 'Haus', 'house'],
      ['English', 'French', 'bird', 'oiseau'],
    ];
    test('detected, with and without header', () {
      expect(isTranslateExport(t(en), false), true);
      expect(isTranslateExport(t([['Source', 'Target', 'A', 'B'], ...en]), true),
          true);
      expect(isTranslateExport(t([['cat', 'кіт']]), false), false);
    });
    test('both directions per row; the English side is the word, any other language the translation', () {
      final data = t(en);
      final cols = guessColumns(data, false);
      final r = tableCandidates(data, cols, false, const []);
      expect(r.candidates.map((c) => (c.word, c.translation)),
          [('cat', 'кіт'), ('dog', 'пес'), ('house', 'Haus'), ('bird', 'oiseau')]);
      expect(r.skippedOtherLanguage, 0);
      expect(r.skipped, 0);
    });
    test('owner 2026-11-23: an English ↔ Russian export keeps every row', () {
      final data = t([
        ['англійська', 'російська', 'kettle', 'чайник'],
        ['англійська', 'російська', 'politely', 'вежливо'],
        ['російська', 'англійська', 'скорее всего', 'likely'],
        ['російська', 'англійська', 'утюг', 'iron'],
        ['англійська', 'російська', 'fridge', 'холодильник'],
      ]);
      expect(guessHeader(data), false);
      expect(isTranslateExport(data, false), true);
      final r = tableCandidates(data, guessColumns(data, false), false, const []);
      expect(r.candidates.map((c) => (c.word, c.translation)), [
        ('kettle', 'чайник'),
        ('politely', 'вежливо'),
        ('likely', 'скорее всего'),
        ('iron', 'утюг'),
        ('fridge', 'холодильник'),
      ]);
      expect(r.skippedOtherLanguage, 0);
      // Whatever columns the learner picks, each row's English is the word.
      final picked = tableCandidates(data, const TableColumns(word: 2, translation: 3), false, const []);
      expect(picked.candidates.map((c) => c.word), ['kettle', 'politely', 'likely', 'iron', 'fridge']);
    });
    test('review-1: each row is decided by its own language columns', () {
      final data = t([
        ['German', 'Ukrainian', 'Haus', 'будинок'],
        ['Russian', 'English', 'дом', 'house'],
        ['English', 'Russian', 'cat', 'кот'],
        ['Ukrainian', 'English', 'приплив', 'tide'],
        ['English', 'Ukrainian', 'harbour', 'гавань'],
        ['англійська', 'українська', 'moon', 'місяць'],
        ['uk', 'en', 'зірка', 'star'],
      ]);
      final cols = guessColumns(data, false);
      final r = tableCandidates(data, cols, false, const []);
      expect(r.candidates.map((c) => (c.word, c.translation)), [
        ('house', 'дом'),
        ('cat', 'кот'),
        ('tide', 'приплив'),
        ('harbour', 'гавань'),
        ('moon', 'місяць'),
        ('star', 'зірка'),
      ]);
      expect(r.skippedOtherLanguage, 1);
    });
  });

  group('review-2: language columns by name and by shape', () {
    test('Google names in English, Ukrainian and Russian are language names', () {
      expect(isLanguageColumn(['Turkish', 'Japanese', 'English']), true);
      expect(isLanguageColumn(['турецька', 'японська', 'Английский', 'украинский']), true);
    });
    test('few short repeated values over 5+ rows are a language column', () {
      expect(isLanguageColumn(['日本語', '英語', '日本語', '英語', '英語']), true);
      expect(isLanguageColumn(['日本語', '英語', '日本語', '英語']), false); // under 5 rows
      expect(isLanguageColumn(['cat', 'dog', 'sun', 'sea', 'moon']), false); // no repeats
      expect(isLanguageColumn(['Unit 1', 'Unit 1', 'Unit 2', 'Unit 2', 'Unit 1']), false); // digits
      expect(isLanguageColumn(['Go.', 'Go.', 'Run!', 'Run!', 'Go.']), false); // punctuation
    });
    final export = [
      ['Turkish', 'English', 'merhaba', 'hello'],
      ['English', 'Ukrainian', 'cat', 'кіт'],
      ['Japanese', 'English', '犬', 'dog'],
      ['Ukrainian', 'English', 'приплив', 'tide'],
      ['English', 'Japanese', 'moon', '月'],
    ];
    test('an export with Turkish and Japanese rows is recognised', () {
      final data = t(export);
      expect(isTranslateExport(data, false), true);
      final r = tableCandidates(data, guessColumns(data, false), false, const []);
      expect(r.candidates.map((c) => (c.word, c.translation)),
          [('hello', 'merhaba'), ('cat', 'кіт'), ('dog', '犬'), ('tide', 'приплив'), ('moon', '月')]);
      expect(r.skippedOtherLanguage, 0);
    });
    test('the first row of an export without a header is data', () {
      expect(
          guessHeader(t([
            ['Turkish', 'English', 'merhaba', 'hello'],
            ['English', 'Ukrainian', 'cat', 'кіт'],
            ['English', 'Ukrainian', 'dog', 'пес'],
            ['English', 'Ukrainian', 'sun', 'сонце'],
            ['English', 'Ukrainian', 'sea', 'море'],
          ])),
          false);
    });
    test('Word never falls back to a column that is mostly language names', () {
      final c = guessColumns(
          t([
            ['English', 'кіт', 'cat'],
            ['English', 'пес', 'dog'],
            ['German', 'сонце', 'sun'],
            ['note', 'море', 'sea'],
          ]),
          false);
      expect((c.word, c.translation), (2, 1));
    });
  });

  group('tableCandidates', () {
    const cols = TableColumns(word: 0, translation: 1, definition: 2, context: 3);
    test('skips empty words, repeats (any case) and collection words', () {
      final data = t([
        ['Word', 'Translation', 'Definition', 'Context'],
        ['Cat', 'кіт', 'a pet', 'The cat\nsleeps.'],
        [' cat ', 'кішка', '', ''],
        ['', 'ніщо', '', ''],
        ['Dog', 'пес', '', ''],
        ['  Fish', 'риба', '', ''],
      ]);
      final r = tableCandidates(data, cols, true, [' DOG ']);
      expect(r.candidates.length, 2);
      expect(r.candidates[0].word, 'Cat');
      expect(r.candidates[0].context, 'The cat; sleeps.');
      expect(r.candidates[1].word, 'Fish');
      expect(r.skipped, 3);
      expect(r.skippedOtherLanguage, 0);
    });
    test('owner 2026-11-23: mixed directions in one column give the English word', () {
      final data = t([
        ['kettle', 'чайник'],
        ['скорее всего', 'likely'],
        ['утюг', 'iron'],
        ['fridge', 'холодильник'],
        ['кот', 'кіт'], // both Cyrillic: read as chosen
      ]);
      final r = tableCandidates(data, const TableColumns(word: 0, translation: 1), false, const []);
      expect(r.candidates.map((c) => (c.word, c.translation)), [
        ('kettle', 'чайник'),
        ('likely', 'скорее всего'),
        ('iron', 'утюг'),
        ('fridge', 'холодильник'),
        ('кот', 'кіт'),
      ]);
    });
    test('unchosen columns are empty and long cells are cut', () {
      final data = t([['cat', 'x' * 600]]);
      final r = tableCandidates(
          data, const TableColumns(word: 0, translation: 1), false, const []);
      expect(r.candidates.single.definition, '');
      expect(r.candidates.single.translation.length, 500);
    });
  });
}
