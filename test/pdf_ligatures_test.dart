// words-from-pdf fix (owner, 2026-11-20): PDFium returns some fonts'
// ligatures as private-use characters (U+E007 for "ff", U+E009 for "tt" in
// the owner's PDF), one character box each. The code differs per font, so
// the letters are found from the words they stand in.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_ligatures.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_text_rules.dart';

const ff = '', tt = '';

void main() {
  group('resolvePdfLigatures', () {
    test('picks ff and tt from the words they stand in', () {
      final l = resolvePdfLigatures([
        'People di${ff}er. Take it o$ff.',
        'Stop qui${tt}ing, ba${tt}ery babysi${tt}ers are be${tt}er.',
      ], pdfLigatureDictionary);
      expect(l.resolved, {ff: 'ff', tt: 'tt'});
      expect(l.apply('di${ff}er o$ff be${tt}er qui${tt}ing babysi${tt}ers'),
          'differ off better quitting babysitters');
    });
    test('an unknown code with no dictionary hit stays, so no text is lost', () {
      final l = resolvePdfLigatures(['zqx and '], pdfLigatureDictionary);
      expect(l.resolved, isEmpty);
      expect(l.apply('zqx'), 'zqx');
    });
    test('a code used for two meanings: the stronger wins, a tie stays', () {
      final strong = resolvePdfLigatures(['o$ff di${ff}erent be${ff}er'], pdfLigatureDictionary);
      expect(strong.resolved, {ff: 'ff'});
      final tie = resolvePdfLigatures(['o$ff be${ff}er'], pdfLigatureDictionary);
      expect(tie.resolved, isEmpty);
      expect(tie.apply('o$ff'), 'o$ff');
    });
    test('words outside the list count through simple forms', () {
      expect(isPdfDictionaryWord('quits', {'quit'}), isTrue);
      expect(isPdfDictionaryWord('fixes', {'fix'}), isTrue);
      expect(isPdfDictionaryWord('differed', {'differ'}), isTrue);
      expect(isPdfDictionaryWord('making', {'make'}), isTrue);
      expect(isPdfDictionaryWord('writers', {'write'}), isTrue);
      expect(isPdfDictionaryWord('babysitters', {'sit'}), isFalse);
      // "differ" and "babysitters" are not in the list: they follow the
      // code's other words ("off", "better", "quitting").
      expect(isPdfDictionaryWord('differ', pdfLigatureDictionary), isFalse);
      expect(isPdfDictionaryWord('quitting', pdfLigatureDictionary), isTrue);
    });
  });

  group('private-use characters in the text rules', () {
    test('wordAt covers a word with a ligature character whole', () {
      expect(wordAt('they di${ff}er a lot', 7), (5, 10));
      expect(wordAt('take it o$ff now', 9), (8, 10));
    });
    test('cleanText writes resolved ligatures as letters', () {
      final l = resolvePdfLigatures(['o$ff di${ff}er'], pdfLigatureDictionary);
      expect(cleanText('di${ff}er', ligatures: l), 'differ');
      expect(sentenceAround('We di${ff}er. Yes.', 3, 8, ligatures: l), 'We differ.');
    });
  });
}
