/// The plan of the gap-read exercise (gap-read, owner 2026-11-25): up to
/// three sentences with gaps where the practice words stand, a bank of the
/// right words and as many that fit no gap, and one read card per sentence
/// with the side and the share of it the paper covers. Pure, no I/O.
library;

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/words/word_forms.dart';

/// At most this many practice words, and so sentences.
const gapReadWords = 3;

/// At most this many words in the bank that fit no gap.
const gapReadDistractors = 3;

/// The share of a read card's sentence the paper covers, picked at random
/// between these (owner 2026-11-25).
const minCover = 0.35;
const maxCover = 0.60;

/// One practice word and the sentence it is learned in. [form] is the word
/// as the sentence writes it ("came it up" for "come up"), when known: the
/// gap goes there; else where [wordPlace] finds a form of [word].
typedef GapTarget = ({String rowId, String word, String sentence, String? form});

/// A piece of a gap sentence: plain text, or a gap.
@immutable
sealed class GapPiece {
  const GapPiece();
}

@immutable
class TextPiece extends GapPiece {
  const TextPiece(this.text);
  final String text;
}

/// A gap: [id] is its place in the whole exercise (0, 1, 2…), [answer] the
/// text it hides, as the sentence writes it ("undermines").
@immutable
class GapSlot extends GapPiece {
  const GapSlot({required this.id, required this.rowId, required this.answer});
  final int id;
  final String rowId;
  final String answer;
}

/// One sentence of the gap card: its [pieces] and the [full] sentence.
@immutable
class GapSentence {
  const GapSentence({required this.full, required this.pieces});
  final String full;
  final List<GapPiece> pieces;

  Iterable<GapSlot> get gaps => pieces.whereType<GapSlot>();
}

/// Which side of a read card the paper comes from.
enum CoverSide { left, right }

/// One read card: the [sentence], whole, and the squirrel's sheet over
/// [share] of it from [side], tilted by [tilt] radians (a minus tilt leans
/// the other way: the squirrel then holds it from above the card, else from
/// below), so each card looks different (owner 2026-11-25).
@immutable
class ReadCard {
  const ReadCard({
    required this.sentence,
    required this.side,
    required this.share,
    this.tilt = 0,
  });
  final String sentence;
  final CoverSide side;
  final double share;
  final double tilt;
}

/// The sheet's tilt: 5–13 degrees either way.
const minTilt = 5 * pi / 180;
const maxTilt = 13 * pi / 180;

@immutable
class GapReadPlan {
  const GapReadPlan({required this.sentences, required this.bank, required this.reads});

  final List<GapSentence> sentences;

  /// The word chips, shuffled: every gap's answer once, then the others.
  final List<String> bank;

  final List<ReadCard> reads;

  List<GapSlot> get gaps => [for (final s in sentences) ...s.gaps];
}

final _sentenceEnd = RegExp('[.!?…]+["\'”’»)\\]]*(?=\\s|\$)');

/// The sentences of [text], trimmed, inner spaces collapsed.
List<String> _sentencesOf(String text) {
  final parts = <String>[];
  var at = 0;
  for (final m in _sentenceEnd.allMatches(text)) {
    parts.add(text.substring(at, m.end));
    at = m.end;
  }
  if (at < text.length) parts.add(text.substring(at));
  return [
    for (final p in parts)
      if (p.trim().replaceAll(RegExp(r'\s+'), ' ') case final s when s.isNotEmpty) s,
  ];
}

/// The sentence of [text] that holds [word] in any of its forms (the first
/// one; [form], the word as the context writes it, first), trimmed, and the
/// word as that sentence writes it; null when no sentence holds it.
({String sentence, String form})? sentenceWithForm(String text, String word, {String? form}) {
  final sentences = _sentencesOf(text);
  if (form != null && formUsable(form, word)) {
    for (final s in sentences) {
      if (placesOf(s, form).firstOrNull case final p?) return (sentence: s, form: s.substring(p.start, p.end));
    }
  }
  for (final s in sentences) {
    if (formPlaces(s, word).firstOrNull case final p?) return (sentence: s, form: s.substring(p.start, p.end));
  }
  return null;
}

/// The sentence of [text] that holds [word] in any of its forms (the first
/// one), trimmed; null when no sentence holds it.
String? sentenceWith(String text, String word) => sentenceWithForm(text, word)?.sentence;

/// Builds the plan for [targets] (at most [gapReadWords] are used, in order).
/// A sentence holding more than one target gets a gap for each of them, and
/// the later target's own sentence is dropped, so there may be fewer
/// sentences than targets. [others] are the collection's other words: up to
/// [gapReadDistractors] of them, none equal to an answer, join the bank.
GapReadPlan buildGapReadPlan(List<GapTarget> targets, List<String> others, Random random) {
  FormPlace? placeIn(String text, GapTarget t) => wordPlace(text, t.word, form: t.form);
  final used = targets.where((t) => placeIn(t.sentence, t) != null).take(gapReadWords).toList();
  final placed = <String>{};
  final sentences = <GapSentence>[];
  var nextId = 0;
  for (final t in used) {
    if (placed.contains(t.rowId)) continue;
    final text = t.sentence.trim();
    // Every target not placed yet that this sentence holds, at its first
    // place that does not overlap another gap.
    final gaps = <({int start, int end, GapTarget target})>[];
    for (final other in used) {
      if (placed.contains(other.rowId)) continue;
      // The target's own form first, then any other form of it.
      final places = [
        if (other.form case final f? when formUsable(f, other.word)) ...placesOf(text, f),
        ...formPlaces(text, other.word),
      ];
      for (final p in places) {
        if (gaps.any((g) => p.start < g.end && g.start < p.end)) continue;
        gaps.add((start: p.start, end: p.end, target: other));
        break;
      }
    }
    gaps.sort((a, b) => a.start.compareTo(b.start));
    final pieces = <GapPiece>[];
    var at = 0;
    for (final g in gaps) {
      if (g.start > at) pieces.add(TextPiece(text.substring(at, g.start)));
      pieces.add(GapSlot(id: nextId++, rowId: g.target.rowId, answer: text.substring(g.start, g.end)));
      placed.add(g.target.rowId);
      at = g.end;
    }
    if (at < text.length) pieces.add(TextPiece(text.substring(at)));
    sentences.add(GapSentence(full: text, pieces: pieces));
  }

  final answers = [for (final s in sentences) for (final g in s.gaps) g.answer];
  final taken = {for (final a in answers) a.toLowerCase()};
  final pool = <String>[];
  for (final o in others) {
    final w = o.trim();
    if (w.isEmpty || !taken.add(w.toLowerCase())) continue;
    pool.add(w);
  }
  pool.shuffle(random);
  final bank = [...answers, ...pool.take(gapReadDistractors)]..shuffle(random);

  // Every read card looks different (owner 2026-11-25): each gets its own
  // side + pose (squirrel below or above: the tilt's sign) from the four,
  // and its own band of the 35–60% cover, all shuffled; the tilt's size is
  // free.
  final looks = [
    for (final side in CoverSide.values)
      for (final up in const [false, true]) (side, up),
  ]..shuffle(random);
  const band = (maxCover - minCover) / gapReadWords;
  final bands = List.generate(gapReadWords, (i) => i)..shuffle(random);
  final reads = [
    for (final (i, s) in sentences.indexed)
      ReadCard(
        sentence: s.full,
        side: looks[i].$1,
        share: minCover + (bands[i] + random.nextDouble()) * band,
        tilt: (looks[i].$2 ? -1 : 1) * (minTilt + random.nextDouble() * (maxTilt - minTilt)),
      ),
  ];
  return GapReadPlan(sentences: sentences, bank: bank, reads: reads);
}
