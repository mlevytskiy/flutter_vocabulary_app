import '../../../core/models/word_box.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/models/review_log.dart';
import '../srs/srs_review.dart';
import 'self_check.dart';

/// The pure Leitner rules of a learning session or a talk (learn-redesign
/// ADR-0001, ADR-0002; AC-12, AC-13, AC-15, AC-22). Nothing here touches the
/// store: the session notifier hands the result of [applySession] to one
/// `CollectionStore.update` at the end.

/// The key a box keeps of its row's English word: trimmed and lower-case, so
/// a changed English word starts the row again as new (AC-15).
String boxKey(String word) => word.trim().toLowerCase();

/// The box of [row] in [boxes]: the one with the row's `rowId` whose word is
/// still the row's English word; null when the row is new (AC-15).
WordBox? boxOf(List<WordBox> boxes, WordPair row) {
  final key = boxKey(row.word);
  for (final box in boxes) {
    if (box.rowId == row.rowId && box.word == key) return box;
  }
  return null;
}

/// Whether [box] is due at [now] (fsrs-statuses spec §6, `isDueBox`): a
/// review-state word by the end of the learning day (04:00), a word in its
/// learning steps once its time passed; a new word (no box) or a mastered
/// one never.
bool isDue(WordBox? box, DateTime now) => isDueBox(box, now);

/// Days until the next review for Leitner box 1–5: 1, 2, 4, 8, 16 (AC-13).
int intervalDays(int box) => 1 << (box.clamp(1, 5) - 1);

/// How a word ended a session: no flag, flagged by a mistake ([missed]),
/// flagged by a hint ([hinted]; right only after a hint), or (in a talk) never
/// used (AC-13, AC-22; self-check-cards AC-01, Q-3).
enum WordOutcome { clean, missed, hinted, unused }

/// Whether [outcome] marks its word *to check* (self-check-cards AC-01).
bool isFlagged(WordOutcome outcome) =>
    outcome == WordOutcome.missed || outcome == WordOutcome.hinted;

/// A flagged word's self-check rating (self-check-cards AC-05): the [rating]
/// and the card [side] it showed first (`'uk'` or `'en'`).
typedef WordRating = ({SelfRating rating, String side});

/// A word's line on the results screen (AC-12, AC-22): known well (no flag),
/// shaky (flagged, not new before), new (flagged, new before), unused (a talk's
/// word never used — box unchanged).
enum WordState { knownWell, shaky, isNew, unused }

/// One word's box move in a finished session, for the results screen.
class SessionMove {
  final String rowId;

  /// The row's English word as the learner wrote it.
  final String word;
  final WordState state;

  /// A copy of the box before the session; null when the word was new.
  final WordBox? before;

  /// The box after the session; null for a new word that kept no box (unused,
  /// or flagged and never rated).
  final WordBox? after;

  /// The self-check rating that moved a flagged word (self-check-cards
  /// AC-10); null for a clean or unused word and for a flagged word never
  /// rated, which kept its box (AC-09).
  final SelfRating? rating;

  const SessionMove({
    required this.rowId,
    required this.word,
    required this.state,
    this.before,
    this.after,
    this.rating,
  });
}

/// Moves the boxes of a finished session (AC-13; self-check-cards AC-01,
/// AC-05 – AC-10; FSRS since fsrs-statuses) and returns the new box list, the
/// review logs to write with it (their `collectionId` left for the caller)
/// and one [SessionMove] per word in [outcomes]. Never changes its inputs.
///
/// Every used word is reviewed once by FSRS: a clean word as Medium, a
/// flagged word by its self-check rating in [ratings] (Easy counting as
/// Medium after a mistake), and a flagged word never rated as I don't
/// remember (a mistake) or Hard (a hint). An unused word keeps its box.
/// Ratings of unflagged words are ignored. A row whose English word changed
/// loses its old box and counts as new (AC-15). Boxes of words not in
/// [outcomes] stay as they are, except that, when [liveRowIds] is given,
/// boxes of rows no longer in it are dropped.
({List<WordBox> boxes, List<SessionMove> moves, List<ReviewLog> logs}) applySession(
  List<WordBox> boxes,
  Map<WordPair, WordOutcome> outcomes,
  DateTime now, {
  Map<WordPair, WordRating> ratings = const {},
  Set<String>? liveRowIds,
}) {
  final result = [
    for (final box in boxes)
      if (liveRowIds == null || liveRowIds.contains(box.rowId)) box.copy(),
  ];
  final moves = <SessionMove>[];
  final logs = <ReviewLog>[];

  outcomes.forEach((row, outcome) {
    final before = boxOf(result, row)?.copy();
    if (outcome == WordOutcome.unused) {
      moves.add(SessionMove(
        rowId: row.rowId,
        word: row.word,
        state: WordState.unused,
        before: before,
        after: before?.copy(),
      ));
      return;
    }

    final flagged = isFlagged(outcome);
    final flagState = before == null ? WordState.isNew : WordState.shaky;
    final rated = flagged ? ratings[row] : null;
    final SelfRating rating = !flagged
        ? SelfRating.medium
        : rated?.rating ?? (outcome == WordOutcome.missed ? SelfRating.dontRemember : SelfRating.hard);
    final r = rateRow(row, before, rating, now,
        side: rated?.side ?? before?.lastCheckSide ?? '', afterMistake: outcome == WordOutcome.missed);
    logs.add(r.log);

    // One box per row: a box left by an edited English word is replaced.
    result
      ..removeWhere((b) => b.rowId == row.rowId)
      ..add(r.box);
    moves.add(SessionMove(
      rowId: row.rowId,
      word: row.word,
      state: flagged ? flagState : WordState.knownWell,
      before: before,
      after: r.box.copy(),
      rating: rated?.rating,
    ));
  });

  return (boxes: result, moves: moves, logs: logs);
}

/// The results screen's next review (AC-12): "today", "tomorrow" or
/// "in N days", counted in local calendar days.
String nextReviewText(DateTime dueAt, DateTime now) {
  final a = _day(now), b = _day(dueAt);
  final days = DateTime.utc(b.year, b.month, b.day)
      .difference(DateTime.utc(a.year, a.month, a.day))
      .inDays;
  if (days <= 0) return 'today';
  if (days == 1) return 'tomorrow';
  return 'in $days days';
}

DateTime _day(DateTime t) {
  final local = t.toLocal();
  return DateTime(local.year, local.month, local.day);
}
