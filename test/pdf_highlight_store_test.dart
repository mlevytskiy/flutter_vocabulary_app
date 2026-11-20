import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/pdf/pdf_highlight_store.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_highlights.dart';

PdfHighlights one(String w) => PdfHighlights.empty.tap(1, 0, w.length, w, 'S.');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('saves, loads and clears per name and size (AC-18)', () async {
    final s = PdfHighlightStore();
    await s.save('a.pdf', 10, one('alpha'));
    await s.save('a.pdf', 11, one('beta'));
    expect((await s.load('a.pdf', 10)).entries.single.text, 'alpha');
    expect((await s.load('a.pdf', 11)).entries.single.text, 'beta');
    expect((await s.load('b.pdf', 10)).entries, isEmpty);
    await s.clear('a.pdf', 10);
    expect((await s.load('a.pdf', 10)).entries, isEmpty);
    expect((await s.load('a.pdf', 11)).entries, isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pdf_hl_a.pdf_10'), isNull);
    expect(jsonDecode(prefs.getString('pdf_hl_index')!), ['pdf_hl_a.pdf_11']);
  });

  test('keeps at most 20 files and drops the oldest (ADR-0008)', () async {
    final s = PdfHighlightStore();
    for (var i = 0; i < 21; i++) {
      await s.save('f$i.pdf', i, one('w$i'));
    }
    expect((await s.load('f0.pdf', 0)).entries, isEmpty);
    expect((await s.load('f1.pdf', 1)).entries, isNotEmpty);
    expect((await s.load('f20.pdf', 20)).entries, isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('pdf_hl_') && k != 'pdf_hl_index').length, 20);
  });

  test('a saved file moves to the newest place', () async {
    final s = PdfHighlightStore();
    for (var i = 0; i < 20; i++) {
      await s.save('f$i.pdf', i, one('w$i'));
    }
    await s.save('f0.pdf', 0, one('again'));
    await s.save('new.pdf', 1, one('n'));
    expect((await s.load('f0.pdf', 0)).entries, isNotEmpty);
    expect((await s.load('f1.pdf', 1)).entries, isEmpty);
  });

  test('never drops a file marked in progress', () async {
    final s = PdfHighlightStore();
    for (var i = 0; i < 20; i++) {
      await s.save('f$i.pdf', i, one('w$i'));
    }
    s.markInProgress('f0.pdf', 0);
    await s.save('new.pdf', 1, one('n'));
    expect((await s.load('f0.pdf', 0)).entries, isNotEmpty);
    expect((await s.load('f1.pdf', 1)).entries, isEmpty);
    s.unmark('f0.pdf', 0);
    await s.save('new2.pdf', 2, one('n'));
    expect((await s.load('f0.pdf', 0)).entries, isEmpty);
  });

  test('never throws on bad stored data', () async {
    SharedPreferences.setMockInitialValues({
      'pdf_hl_index': 'not json',
      'pdf_hl_x.pdf_1': '{{',
    });
    final s = PdfHighlightStore();
    expect((await s.load('x.pdf', 1)).entries, isEmpty);
    await s.save('x.pdf', 1, one('ok'));
    expect((await s.load('x.pdf', 1)).entries.single.text, 'ok');
    await s.clear('zzz.pdf', 9);
  });
}
