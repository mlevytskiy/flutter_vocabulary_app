import 'package:isar_community/isar.dart';

import 'word_status.dart';

part 'word_box.g.dart';

/// One word's learning record (learn-redesign, ADR-0001; since
/// fsrs-statuses, owner 2026-11-27, its FSRS card, status and review
/// history; the Leitner fields [box] and [lastUpDay] are only read to move an
/// old box to FSRS). Embedded inside
/// `WordCollection.boxes`, one per word row of one collection, written only
/// through `CollectionStore.update` — `put` keeps the stored ones (ADR-0002).
/// A box belongs to a row only while both [rowId] and [word] still match it;
/// otherwise the row counts as new and the box is ignored (AC-15).
@embedded
class WordBox {
  /// The `WordPair.rowId` of the word; a box whose row is gone is ignored.
  String rowId = '';

  /// The row's English word, trimmed and lower-case, when the box was written:
  /// a changed English word starts the row again as new (AC-15).
  String word = '';

  /// The Leitner box, 1–5.
  int box = 1;

  /// When the word is due again.
  DateTime dueAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The local day (`yyyy-mm-dd`) the word last moved up a box; '' if never.
  String lastUpDay = '';

  /// The side the self-check card showed first the last time it checked this
  /// word: '' (never checked), 'uk' or 'en' (learn-welcome AC-07, ADR-0006).
  String lastCheckSide = '';

  /// The last self-check rating of the word (learning-progress, owner
  /// 2026-11-26): '' (none yet: a box written before this field), or a
  /// `SelfRating` name — `dontRemember`, `hard`, `medium`, `easy`. An older
  /// exercise session writes `medium` for a clean word, `hard` for a hinted
  /// one and `dontRemember` for a missed one.
  String lastRating = '';

  // ---- FSRS card (fsrs-statuses) ----

  /// 0 new, 1 learning, 2 review, 3 relearning.
  int fsrsState = 0;

  /// The learning or relearning step; -1 for none (review state).
  int step = -1;

  /// FSRS stability in days; 0 before the first review.
  double stability = 0;

  /// FSRS difficulty 1–10; 0 before the first review.
  double difficulty = 0;

  /// Reviews so far; 0 marks a box written before FSRS (moved on read).
  int reps = 0;

  /// Times a review-state word was answered I don't remember.
  int lapses = 0;

  /// The last review, UTC.
  DateTime? lastReviewAt;

  /// The cached status (`computeStatus`).
  @Enumerated(EnumType.name)
  WordStatus status = WordStatus.newWord;

  /// The first time the word became fully learned.
  DateTime? fullyLearnedAt;

  /// When the word became mastered; never cleared but by Study again.
  DateTime? masteredAt;

  /// The word's review history (UTC times and FSRS ratings 1–4, oldest
  /// first), mirrored from its `ReviewLog`s so the status rules stay pure.
  List<DateTime> historyAt = [];
  List<int> historyRatings = [];

  WordBox();

  WordBox copy() => WordBox()
    ..rowId = rowId
    ..word = word
    ..box = box
    ..dueAt = dueAt
    ..lastUpDay = lastUpDay
    ..lastCheckSide = lastCheckSide
    ..lastRating = lastRating
    ..fsrsState = fsrsState
    ..step = step
    ..stability = stability
    ..difficulty = difficulty
    ..reps = reps
    ..lapses = lapses
    ..lastReviewAt = lastReviewAt
    ..status = status
    ..fullyLearnedAt = fullyLearnedAt
    ..masteredAt = masteredAt
    ..historyAt = [...historyAt]
    ..historyRatings = [...historyRatings];

  /// Isar's "no value" for a whole number: what a box saved before a field
  /// existed reads for it (fsrs-statuses fix, 2026-11-27). A decimal reads
  /// NaN instead.
  static const _missingInt = -9223372036854775808;

  /// A copy of [this] with every number a box saved before FSRS reads as
  /// Isar's null marker (min long, NaN) set to its default: state new, no
  /// step, no stability or difficulty, no reps or lapses, box 1. A box on
  /// FSRS keeps its values.
  WordBox repaired() {
    int whole(int v, int fallback) => v == _missingInt ? fallback : v;
    double positive(double v) => v.isFinite && v > 0 ? v : 0;
    final state = whole(fsrsState, 0);
    final steps = whole(step, -1);
    final r = whole(reps, 0), l = whole(lapses, 0);
    return copy()
      ..box = whole(box, 1)
      ..fsrsState = state < 0 || state > 3 ? 0 : state
      ..step = steps < -1 ? -1 : steps
      ..stability = positive(stability)
      ..difficulty = positive(difficulty)
      ..reps = r < 0 ? 0 : r
      ..lapses = l < 0 ? 0 : l;
  }

  static DateTime? _time(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;

  factory WordBox.fromJson(Map<String, dynamic> json) => WordBox()
    ..rowId = json['rowId'] as String? ?? ''
    ..word = json['word'] as String? ?? ''
    ..box = json['box'] as int? ?? 1
    ..dueAt = DateTime.parse(json['dueAt'] as String? ?? '1970-01-01')
    ..lastUpDay = json['lastUpDay'] as String? ?? ''
    ..lastCheckSide = json['lastCheckSide'] as String? ?? ''
    ..lastRating = json['lastRating'] as String? ?? ''
    ..fsrsState = json['fsrsState'] as int? ?? 0
    ..step = json['step'] as int? ?? -1
    ..stability = (json['stability'] as num?)?.toDouble() ?? 0
    ..difficulty = (json['difficulty'] as num?)?.toDouble() ?? 0
    ..reps = json['reps'] as int? ?? 0
    ..lapses = json['lapses'] as int? ?? 0
    ..lastReviewAt = _time(json['lastReviewAt'])
    ..status = WordStatus.values.asNameMap()[json['status']] ?? WordStatus.newWord
    ..fullyLearnedAt = _time(json['fullyLearnedAt'])
    ..masteredAt = _time(json['masteredAt'])
    ..historyAt = [
      for (final t in (json['historyAt'] as List<dynamic>? ?? const []))
        if (_time(t) case final d?) d
    ]
    ..historyRatings = [...?(json['historyRatings'] as List<dynamic>?)?.cast<int>()];

  Map<String, dynamic> toJson() => repaired()._json();

  Map<String, dynamic> _json() => {
        'rowId': rowId,
        'word': word,
        'box': box,
        'dueAt': dueAt.toIso8601String(),
        'lastUpDay': lastUpDay,
        'lastCheckSide': lastCheckSide,
        'lastRating': lastRating,
        'fsrsState': fsrsState,
        'step': step,
        'stability': stability,
        'difficulty': difficulty,
        'reps': reps,
        'lapses': lapses,
        if (lastReviewAt != null) 'lastReviewAt': lastReviewAt!.toUtc().toIso8601String(),
        'status': status.name,
        if (fullyLearnedAt != null) 'fullyLearnedAt': fullyLearnedAt!.toUtc().toIso8601String(),
        if (masteredAt != null) 'masteredAt': masteredAt!.toUtc().toIso8601String(),
        'historyAt': [for (final t in historyAt) t.toUtc().toIso8601String()],
        'historyRatings': historyRatings,
      };
}
