import 'dart:math';

import '../../../core/models/word_box.dart';
import '../../../core/models/word_pair.dart';
import '../session/leitner.dart';
import '../srs/srs_review.dart' show isMastered;

/// The pure size rules of an exercises session (learn-session, owner
/// 2026-11-26): how big the collection is, how many of its words one session
/// takes, and which ones. Nothing here touches the store.

/// A collection's size by its words and phrases to learn.
enum CollectionSize {
  /// 12 or fewer: always learned in full, no size card.
  small,

  /// 13 to 25.
  middle,

  /// 26 to 59.
  big,

  /// 60 or more.
  extraBig;

  /// "Big collection" on the size card.
  String get label => switch (this) {
        small => 'Small collection',
        middle => 'Middle collection',
        big => 'Big collection',
        extraBig => 'Extra big collection',
      };

  /// The share of the collection a session takes unless the learner changed
  /// it, in percent.
  int get defaultShare => switch (this) {
        small => 100,
        middle => 60,
        big => 40,
        extraBig => 25,
      };
}

/// The size of a collection of [words] words to learn.
CollectionSize collectionSize(int words) {
  if (words <= 12) return CollectionSize.small;
  if (words <= 25) return CollectionSize.middle;
  if (words < 60) return CollectionSize.big;
  return CollectionSize.extraBig;
}

/// The size card's slider: 10% to 100% in steps of 5.
const int minShare = 10;
const int maxShare = 100;
const int shareStep = 5;

/// A session's fewest and most words (a small collection is always all).
const int minSessionWords = 6;
const int maxSessionWords = 30;

/// Words per sentence card.
const int wordsPerCard = 3;

/// How many of [total] words a session at [share] percent takes: a small
/// collection all of them; otherwise [share] of [total] rounded to a multiple
/// of [wordsPerCard], at least [minSessionWords], at most [maxSessionWords]
/// and never more than [total] rounded down to a multiple of [wordsPerCard].
int sessionWordCount(int total, int share) {
  if (collectionSize(total) == CollectionSize.small) return total;
  final most = min(maxSessionWords, total - total % wordsPerCard);
  final rounded = (total * share / 100 / wordsPerCard).round() * wordsPerCard;
  return rounded.clamp(minSessionWords, most);
}

/// How many sentence cards [words] session words make.
int sentenceCards(int words) => (words + wordsPerCard - 1) ~/ wordsPerCard;

/// The [count] words a session takes from [words], shuffled with [random]
/// (owner 2026-11-26; fsrs-statuses): first the words due by [now], the
/// soonest due first; then new words (no box), at most [newLeft] (the new
/// words the learning day still allows); then the rest, the soonest due
/// first. A mastered word is never taken. [boxes] are the collection's boxes.
List<WordPair> pickSessionWords(
  List<WordPair> words,
  List<WordBox> boxes,
  int count,
  DateTime now,
  Random random, {
  int newLeft = 1 << 30,
}) {
  final due = <(WordPair, WordBox)>[];
  final fresh = <WordPair>[];
  final later = <(WordPair, WordBox)>[];
  for (final w in words) {
    final box = boxOf(boxes, w);
    if (box == null) {
      fresh.add(w);
    } else if (isMastered(box)) {
      continue;
    } else if (isDue(box, now)) {
      due.add((w, box));
    } else {
      later.add((w, box));
    }
  }
  // Ties keep a random order, so equal words are not always taken alike.
  final tie = {for (final w in words) w.rowId: random.nextDouble()};
  int byDue((WordPair, WordBox) a, (WordPair, WordBox) b) {
    final d = a.$2.dueAt.compareTo(b.$2.dueAt);
    return d != 0 ? d : tie[a.$1.rowId]!.compareTo(tie[b.$1.rowId]!);
  }

  due.sort(byDue);
  fresh.shuffle(random);
  later.sort(byDue);
  final ordered = [
    for (final d in due) d.$1,
    ...fresh.take(newLeft < 0 ? 0 : newLeft),
    for (final l in later) l.$1,
  ];
  return ordered.take(count).toList()..shuffle(random);
}

/// How many review words from other collections in learning join a session
/// of a collection of [size] (learning-progress spec §4, owner 2026-11-26):
/// small 2 or 3 at random, middle 4, big 5, extra big 6.
int reviewWordCount(CollectionSize size, Random random) => switch (size) {
      CollectionSize.small => 2 + random.nextInt(2),
      CollectionSize.middle => 4,
      CollectionSize.big => 5,
      CollectionSize.extraBig => 6,
    };
