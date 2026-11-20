import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';

PdfHighlights tap(PdfHighlights h, int page, int s, int e, String text,
        [String sentence = 'S.']) =>
    h.tap(page, s, e, text, sentence);

void main() {
  test('tap adds a word, a second tap removes it (AC-03)', () {
    var h = tap(PdfHighlights.empty, 1, 10, 15, 'osmosis');
    expect(h.entries.length, 1);
    expect(h.entries.single.text, 'osmosis');
    h = tap(h, 1, 10, 15, 'osmosis');
    expect(h.entries, isEmpty);
  });

  test('same text twice is one entry with two places, first sentence (AC-25)', () {
    var h = tap(PdfHighlights.empty, 3, 10, 17, 'osmosis', 'First.');
    h = tap(h, 7, 40, 47, 'Osmosis ', 'Second.');
    expect(h.entries.length, 1);
    expect(h.entries.single.places.length, 2);
    expect(h.entries.single.sentence, 'First.');
    // a tap on either place removes the whole entry
    expect(tap(h, 3, 10, 17, 'osmosis').entries, isEmpty);
    expect(tap(h, 7, 40, 47, 'osmosis').entries, isEmpty);
  });

  test('a tap inside a phrase removes the phrase (AC-25)', () {
    var h = h0().drag(2, 10, 28, 'take into account', 'S.');
    expect(h.entries.length, 1);
    h = tap(h, 2, 15, 19, 'into');
    expect(h.entries, isEmpty);
  });

  test('a tap on another page at the same offsets does not remove', () {
    var h = tap(PdfHighlights.empty, 1, 10, 15, 'alpha');
    h = tap(h, 2, 10, 15, 'beta');
    expect(h.entries.length, 2);
  });

  test('a drag replaces the entries it covers (AC-25)', () {
    var h = tap(PdfHighlights.empty, 1, 10, 14, 'take');
    h = tap(h, 1, 20, 27, 'account');
    h = tap(h, 1, 100, 104, 'far');
    h = h.drag(1, 5, 30, 'take into account', 'S.');
    expect(h.entries.map((e) => e.text), ['take into account', 'far']);
  });

  test('entries stand in PDF order (AC-06)', () {
    var h = tap(PdfHighlights.empty, 2, 5, 9, 'later');
    h = tap(h, 1, 50, 54, 'second');
    h = tap(h, 1, 3, 8, 'first');
    expect(h.entries.map((e) => e.text), ['first', 'second', 'later']);
  });

  test('counted excludes words in the collection (AC-21, AC-26)', () {
    var h = tap(PdfHighlights.empty, 1, 0, 7, 'osmosis');
    h = tap(h, 1, 10, 17, 'osmoses');
    h = tap(h, 1, 20, 24, 'cell');
    expect(h.countedFor(['Osmosis ', 'x']), 2);
    expect(h.countedFor(const []), 3);
    expect(h.countedFor(['osmosis']), 2);
  });

  test('over the maximum counts only entries not in the collection (AC-09)', () {
    var h = PdfHighlights.empty;
    for (var i = 0; i < 22; i++) {
      h = tap(h, 1, i * 10, i * 10 + 5, 'word$i');
    }
    expect(h.overMaximum(20, const []), isTrue);
    expect(h.overMaximum(22, const []), isFalse);
    expect(h.overMaximum(20, ['word0', ' WORD1 ']), isFalse);
  });

  test('JSON round trip', () {
    var h = tap(PdfHighlights.empty, 3, 10, 17, 'osmosis', 'First.');
    h = tap(h, 7, 40, 47, 'osmosis', 'Second.');
    h = h.drag(1, 0, 17, 'take into account', 'Phrase.');
    final back = PdfHighlights.fromJson(h.toJson());
    expect(back.toJson(), h.toJson());
    expect(back.entries.length, 2);
    expect(PdfHighlights.fromJson(const {'entries': 5}).entries, isEmpty);
  });

  test('review-7: the Worker limits: more than 100 entries, a text over 100 characters', () {
    var h = PdfHighlights.empty;
    for (var i = 0; i < 100; i++) {
      h = h.tap(1, i * 10, i * 10 + 3, 'w$i', '');
    }
    expect(h.tooManyEntries, isFalse);
    expect(h.tap(2, 0, 3, 'one more', '').tooManyEntries, isTrue);
    expect(PdfHighlights.empty.tap(1, 0, 100, 'x' * 100, '').hasTooLongEntry, isFalse);
    expect(PdfHighlights.empty.tap(1, 0, 101, 'x' * 101, '').hasTooLongEntry, isTrue);
  });
}

PdfHighlights h0() => PdfHighlights.empty;
