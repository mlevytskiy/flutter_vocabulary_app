/// Where a word stands in a sentence in any of its forms (gap-read, owner
/// 2026-11-28), so a gap can be cut for "drove" (drive), "studied" (study),
/// "driving" (drive) or "came it up" (come up). Looser than the story word
/// check (`matchPlaces`, AC-08), which stays as it is for the stories, the
/// bold marks and the Worker. Pure, no I/O.
library;

import 'irregular_verbs.dart';

/// A place in a text: UTF-16 code units, [start, end).
typedef FormPlace = ({int start, int end});

/// At most this many other words may stand inside a phrase ("come it up",
/// "pick the kids up").
const maxWordsInside = 3;

/// Words a learner writes in a phrase for "someone/something": they stand
/// for any words, so they are left out of the match ("pick sb up").
const _placeholders = {
  'sb', 'sth', 'smb', 'smth', 'somebody', 'someone', 'something', //
  "one's", "someone's", "somebody's",
};

/// Leading words a stored word may carry that a sentence need not
/// ("to undermine", "a piece of cake").
const _leading = {'to', 'a', 'an', 'the'};

final _token = RegExp(r"[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*", unicode: true);

typedef _Tok = ({String text, int start, int end});

List<_Tok> _tokens(String text) => [
      for (final m in _token.allMatches(text))
        (text: m[0]!.toLowerCase().replaceAll('’', "'"), start: m.start, end: m.end),
    ];

const _vowels = 'aeiou';

bool _isConsonant(String c) => c.isNotEmpty && !_vowels.contains(c) && RegExp('[a-z]').hasMatch(c);

/// Every form of one lower-case word: itself, -s/-es/-ed/-ing, the regular
/// spelling changes (drive → driving, drived; study → studies, studied;
/// stop → stopped, stopping; lie → lying) and the irregular verb forms.
Set<String> formsOf(String word) {
  final w = word.toLowerCase();
  final forms = <String>{w, '${w}s', '${w}es', '${w}ed', '${w}ing'};
  if (w.length >= 2) {
    final last = w[w.length - 1];
    final before = w[w.length - 2];
    if (last == 'e') {
      forms
        ..add('${w}d')
        ..add('${w.substring(0, w.length - 1)}ing');
    }
    if (last == 'y' && _isConsonant(before)) {
      final stem = w.substring(0, w.length - 1);
      forms
        ..add('${stem}ies')
        ..add('${stem}ied');
    }
    if (w.endsWith('ie')) forms.add('${w.substring(0, w.length - 2)}ying');
    // Consonant, vowel, consonant (not w, x, y): the last letter doubles.
    if (w.length >= 3 &&
        _isConsonant(last) &&
        !'wxy'.contains(last) &&
        _vowels.contains(before) &&
        _isConsonant(w[w.length - 3])) {
      forms
        ..add('$w${last}ed')
        ..add('$w${last}ing');
    }
  }
  forms.addAll(irregularVerbs[w] ?? const []);
  // A stored irregular form ("came up") counts for its verb's every form.
  for (final base in _baseOf[w] ?? const <String>[]) {
    forms
      ..add(base)
      ..addAll(irregularVerbs[base]!);
  }
  return forms;
}

/// Each irregular form and the base forms it belongs to ("lay": lay, lie).
final Map<String, List<String>> _baseOf = () {
  final out = <String, List<String>>{};
  for (final e in irregularVerbs.entries) {
    for (final f in e.value) {
      if (f != e.key) (out[f] ??= []).add(e.key);
    }
  }
  return out;
}();

/// The words of [word] to look for: placeholders left out; a leading
/// "to"/article kept only in the first try.
List<List<String>> _phrases(String word) {
  final words = [
    for (final t in _tokens(word))
      if (!_placeholders.contains(t.text)) t.text,
  ];
  if (words.isEmpty) return const [];
  return [
    words,
    if (words.length > 1 && _leading.contains(words.first)) words.sublist(1),
  ];
}

/// Every place [word] (a word or a phrase) stands in [text] in any of its
/// forms, in text order, without overlap. A phrase's words come in order,
/// with up to [maxWordsInside] other words inside it in all; the place runs
/// from its first word to its last, the words inside too.
List<FormPlace> formPlaces(String text, String word) {
  final tokens = _tokens(text);
  for (final phrase in _phrases(word)) {
    final forms = [for (final p in phrase) formsOf(p)];
    final places = <FormPlace>[];
    for (var i = 0; i < tokens.length;) {
      final end = _matchFrom(tokens, i, forms);
      if (end == null) {
        i++;
        continue;
      }
      places.add((start: tokens[i].start, end: tokens[end].end));
      i = end + 1;
    }
    if (places.isNotEmpty) return places;
  }
  return const [];
}

/// The index of the last token of [forms] matched from token [i], or null.
/// The phrase's words take the nearest match, with up to [maxWordsInside]
/// words inside in all.
int? _matchFrom(List<_Tok> tokens, int i, List<Set<String>> forms) {
  if (!forms.first.contains(tokens[i].text)) return null;
  var at = i;
  var inside = 0;
  for (final f in forms.skip(1)) {
    int? next;
    for (var j = at + 1; j < tokens.length && j - at - 1 + inside <= maxWordsInside; j++) {
      if (f.contains(tokens[j].text)) {
        next = j;
        break;
      }
    }
    if (next == null) return null;
    inside += next - at - 1;
    at = next;
  }
  return at;
}

/// The text of the first place [word] stands in [text], as [text] writes it
/// ("came it up"); null when it is not there.
String? formIn(String text, String word) {
  final p = formPlaces(text, word).firstOrNull;
  return p == null ? null : text.substring(p.start, p.end);
}

/// Whether [form] is [word] in one of its forms, whole ("came it up" for
/// "come up"; not "came it" or "she came up").
bool formFits(String form, String word) {
  final f = form.trim();
  if (f.isEmpty) return false;
  return formPlaces(f, word).any((p) => p.start == 0 && p.end == f.length);
}

/// Whether [form] can stand for [word] as given (`WordContext.form`, or
/// the AI's form of its sentence): not empty and at most [maxWordsInside]
/// words longer than [word]. It is trusted even when [formFits] cannot tell
/// (a form missing from [irregularVerbs]): the owner's rule is that the
/// stored form says where the gap goes.
bool formUsable(String form, String word) {
  final f = _tokens(form).length;
  return f > 0 && f <= _tokens(word).length + maxWordsInside;
}

/// Every place [form] stands in [text] as whole words, in any letter case,
/// without overlap.
List<FormPlace> placesOf(String text, String form) {
  final f = form.trim().toLowerCase();
  if (f.isEmpty) return const [];
  final lower = text.toLowerCase();
  bool isWordChar(int at) => at >= 0 && at < text.length && _token.hasMatch(text[at]);
  final places = <FormPlace>[];
  for (var at = lower.indexOf(f); at >= 0; at = lower.indexOf(f, at + 1)) {
    final end = at + f.length;
    if (isWordChar(at - 1) || isWordChar(end)) continue;
    if (places.isNotEmpty && at < places.last.end) continue;
    places.add((start: at, end: end));
  }
  return places;
}

/// Where [word] stands in [sentence]: at [form] (the word as the context
/// writes it, `WordContext.form`) when that is there ([formUsable]),
/// else at the first form [formPlaces] finds; null when neither.
FormPlace? wordPlace(String sentence, String word, {String? form}) {
  if (form != null && formUsable(form, word)) {
    final at = placesOf(sentence, form).firstOrNull;
    if (at != null) return at;
  }
  return formPlaces(sentence, word).firstOrNull;
}
