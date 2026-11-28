import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_read_plan.dart';
import 'package:flutter_vocabulary_app/core/words/word_forms.dart';

/// gap-read word forms (owner 2026-11-28): where a word stands in a sentence
/// in any of its forms, with irregular verbs and split phrases.
void main() {
  String? at(String text, String word) => formIn(text, word);

  test('regular endings and spelling changes', () {
    expect(at('Two banks closed.', 'bank'), 'banks');
    expect(at('She is driving now.', 'drive'), 'driving');
    expect(at('He studied hard.', 'study'), 'studied');
    expect(at('She studies hard.', 'study'), 'studies');
    expect(at('We stopped there.', 'stop'), 'stopped');
    expect(at('Stop lying to me.', 'lie'), 'lying');
    expect(at('They arrived late.', 'arrive'), 'arrived');
  });

  test('irregular verbs, both ways', () {
    expect(at('She drove home.', 'drive'), 'drove');
    expect(at('It was written in ink.', 'write'), 'written');
    expect(at('He went out.', 'go'), 'went');
    expect(at('They are here.', 'be'), 'are');
    // A stored past form counts for the other forms too.
    expect(at('Something will come up.', 'came up'), 'come up');
  });

  test('a phrase may hold up to three words inside it', () {
    expect(at('Then he came it up again.', 'come up'), 'came it up');
    expect(at('Please pick the kids up at five.', 'pick up'), 'pick the kids up');
    expect(at('Turn it off.', 'turn off'), 'Turn it off');
    expect(at('Come to the old big house up there.', 'come up'), isNull, reason: 'four words inside');
  });

  test('placeholders and a leading "to" or article', () {
    expect(at('Can you look after my cat?', 'look after sb'), 'look after');
    expect(at('The new law will undermine rights.', 'to undermine'), 'undermine');
  });

  test('a word inside another word does not count', () {
    expect(at('Bankruptcy is near.', 'bank'), isNull);
    expect(at('They deliver food.', 'live'), isNull);
  });

  test('formFits: the whole form is a form of the word', () {
    expect(formFits('came it up', 'come up'), isTrue);
    expect(formFits('drove', 'drive'), isTrue);
    expect(formFits('she drove', 'drive'), isFalse);
    expect(formFits('', 'drive'), isFalse);
  });

  test('the stored form leads; a stale one (context changed) falls back to the rules', () {
    expect(sentenceWithForm('He fetched it over. Then left.', 'bring over', form: 'fetched it over'),
        (sentence: 'He fetched it over.', form: 'fetched it over'));
    expect(sentenceWithForm('She brought it over.', 'bring over', form: 'fetched it over'),
        (sentence: 'She brought it over.', form: 'brought it over'));
    expect(sentenceWithForm('Nothing here.', 'bring over'), isNull);
  });
}
