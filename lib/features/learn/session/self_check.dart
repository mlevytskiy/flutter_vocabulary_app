import '../../../core/models/word_box.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/models/review_log.dart';
import '../srs/srs_review.dart';
import 'leitner.dart';

/// The pure rating rules of the self-check card (learn-welcome AC-07, AC-08;
/// ADR-0006; self-check-cards AC-05 – AC-07; FSRS since fsrs-statuses). Nothing here touches the store:
/// the notifier hands the result of [rateBox] to one `CollectionStore.update`.

/// How the learner rated a word after flipping its card.
enum SelfRating { dontRemember, hard, medium, easy }

/// The new box of [row] after [rating] at [now] (fsrs-statuses): the FSRS
/// review of [box] (null for a new word, `reviewWordBox`), with `rowId` and
/// `word` set from [row] and `lastCheckSide` to [side], the side the card
/// showed first (`'uk'` or `'en'`). Easy right after a mistake
/// ([afterMistake]) counts as Medium. Never changes [box].
WordBox rateBox(
  WordPair row,
  WordBox? box,
  SelfRating rating,
  DateTime now, {
  required String side,
  bool afterMistake = false,
}) =>
    rateRow(row, box, rating, now, side: side, afterMistake: afterMistake).box;

/// Like [rateBox], with the review's log (its `collectionId` left for the
/// caller).
({WordBox box, ReviewLog log}) rateRow(
  WordPair row,
  WordBox? box,
  SelfRating rating,
  DateTime now, {
  required String side,
  bool afterMistake = false,
}) {
  final effective = rating == SelfRating.easy && afterMistake ? SelfRating.medium : rating;
  final r = reviewWordBox(box, effective, now);
  r.box
    ..rowId = row.rowId
    ..word = boxKey(row.word)
    ..lastCheckSide = side;
  r.log
    ..rowId = row.rowId
    ..word = boxKey(row.word);
  return r;
}

/// The side the card shows first for [box] (AC-07): Ukrainian for a word never
/// checked or last checked on the English side; English if last Ukrainian.
String nextSide(WordBox? box) => box?.lastCheckSide == 'uk' ? 'en' : 'uk';

/// The caption under a rating button (fsrs-statuses): how long until the
/// word comes back, "10 min", "4 d".
String boxLabel(
  WordBox? box,
  SelfRating rating,
  DateTime now, {
  bool afterMistake = false,
}) =>
    intervalLabel(box, rating == SelfRating.easy && afterMistake ? SelfRating.medium : rating, now);
