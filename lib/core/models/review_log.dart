import 'package:isar_community/isar.dart';

part 'review_log.g.dart';

/// One answer to a word's review (fsrs-statuses, owner 2026-11-27): an
/// append-only row written in the same transaction as the word's `WordBox`
/// (`CollectionStore.updateWithLogs`). Kept for undo, statistics and a later
/// FSRS parameter fit. Only `CollectionStore.undoLastReview` deletes one.
@collection
class ReviewLog {
  Id id = Isar.autoIncrement;

  /// The collection the word's box lives in.
  @Index()
  String collectionId = '';

  /// The `WordPair.rowId` of the word.
  String rowId = '';

  /// The box key of the word (trimmed, lower-case English word).
  String word = '';

  /// FSRS rating: 1 again (I don't remember), 2 hard, 3 good (Medium), 4 easy.
  int rating = 0;

  /// When the answer was given, UTC.
  @Index()
  DateTime reviewedAt = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  /// How long the answer took; 0 when not measured.
  int durationMs = 0;

  /// The word's box before the answer, as `WordBox.toJson` JSON; '' when the
  /// word had no box (a new word).
  String before = '';

  /// The FSRS state before the answer: 0 new, 1 learning, 2 review,
  /// 3 relearning.
  int stateBefore = 0;

  /// Days from the answer to the next due date.
  double scheduledDays = 0;

  /// Whole days since the review before; 0 for the first.
  int elapsedDays = 0;

  /// True for the one log the move from Leitner boxes wrote from a box's
  /// last rating; such a log is not counted as a new word of its day.
  bool imported = false;

  ReviewLog();
}
