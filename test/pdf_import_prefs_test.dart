import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/subtitle_import_options.dart';
import 'package:flutter_vocabulary_app/core/pdf/pdf_default_rules.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer fresh([Map<String, Object> stored = const {}]) {
    SharedPreferences.setMockInitialValues(stored);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    return c;
  }

  Future<PdfImportPrefs> read(ProviderContainer c) async {
    c.read(pdfImportPrefsProvider);
    await c.read(pdfImportPrefsProvider.notifier).loaded;
    return c.read(pdfImportPrefsProvider);
  }

  test('the default Rules are the AC-10 text', () {
    expect(pdfDefaultRules, startsWith('Pick English words and short phrases from the text'));
    expect(pdfDefaultRules, endsWith('and the sentence from the text where it appears.'));
    expect(pdfDefaultRules.length <= 800, isTrue);
  });

  test('owner, 2026-11-20: the default Rules point the AI at vocabulary pages', () {
    expect(pdfDefaultRules, contains('vocabulary page'));
    expect(pdfDefaultRules, contains('New vocabulary'));
    expect(pdfDefaultRules, contains('every word and phrase listed on such a page'));
  });

  test('owner, 2026-11-20: Rules saved as the old default become the new default', () async {
    final c = fresh({'pdf_rules': pdfPreviousDefaultRules.first});
    expect((await read(c)).rules, pdfDefaultRules);
  });

  test('Rules the learner edited stay as they are', () async {
    final c = fresh({'pdf_rules': 'Only phrasal verbs.'});
    expect((await read(c)).rules, 'Only phrasal verbs.');
  });

  test('owner, 2026-11-20: old saved PDF highlights are removed from the phone on first load', () async {
    final c = fresh({
      'pdf_hl_index': '["pdf_hl_a.pdf_10"]',
      'pdf_hl_a.pdf_10': '{"entries": []}',
      'pdf_level': 'A2',
      'subtitle_level': 'B1',
    });
    expect((await read(c)).level, EnglishLevel.a2);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('pdf_hl_')), isEmpty);
    expect(prefs.getString('pdf_level'), 'A2');
    expect(prefs.getString('subtitle_level'), 'B1');
  });

  test('first open: 20, the subtitle import level, the default Rules (AC-02b)', () async {
    final c = fresh({'subtitle_level': 'B1'});
    final p = await read(c);
    expect(p.maximum, 20);
    expect(p.level, EnglishLevel.b1);
    expect(p.rules, pdfDefaultRules);
  });

  test('recordUsed remembers its own values and leaves the subtitle ones', () async {
    final c = fresh({'subtitle_level': 'B1', 'subtitle_maximum': 30});
    await read(c);
    await c.read(pdfImportPrefsProvider.notifier).recordUsed(25, EnglishLevel.c1, 'Only phrasal verbs.');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('pdf_maximum'), 25);
    expect(prefs.getString('pdf_level'), 'C1');
    expect(prefs.getString('pdf_rules'), 'Only phrasal verbs.');
    expect(prefs.getString('subtitle_level'), 'B1');
    expect(prefs.getInt('subtitle_maximum'), 30);
    expect(c.read(subtitleImportPrefsProvider).level, EnglishLevel.b1);

    // next session reads them back
    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    final p = await read(c2);
    expect((p.maximum, p.level, p.rules), (25, EnglishLevel.c1, 'Only phrasal verbs.'));
  });

  test('its own level wins over the subtitle level once stored', () async {
    final c = fresh({'subtitle_level': 'B1', 'pdf_level': 'A2'});
    expect((await read(c)).level, EnglishLevel.a2);
  });

  test('values out of range are not recorded', () async {
    final c = fresh({'pdf_maximum': 500, 'pdf_rules': ''});
    var p = await read(c);
    expect(p.maximum, 20);
    expect(p.rules, pdfDefaultRules);
    await c.read(pdfImportPrefsProvider.notifier).recordUsed(0, EnglishLevel.b2, 'x' * 801);
    p = c.read(pdfImportPrefsProvider);
    expect(p.maximum, 20);
    expect(p.rules, pdfDefaultRules);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('pdf_maximum'), 500); // untouched
  });

  test('review-5: Rules of only spaces are not valid, as on the Worker (AC-11)', () async {
    expect(PdfImportPrefs.isValidRules('  \n '), isFalse);
    expect(PdfImportPrefs.isValidRules(' x '), isTrue);
    final c = fresh({'pdf_rules': '   '});
    expect((await read(c)).rules, pdfDefaultRules);
  });
}
