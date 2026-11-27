import 'package:fsrs/fsrs.dart' as fsrs;

import '../session/self_check.dart' show SelfRating;
import 'srs_config.dart';

/// The FSRS states of a card. [newCard] is a card never reviewed.
enum SrsState { newCard, learning, review, relearning }

/// A word's FSRS card as the app keeps it (fsrs-statuses). All times UTC.
class CardState {
  const CardState({
    this.state = SrsState.newCard,
    this.step,
    this.stability,
    this.difficulty,
    required this.due,
    this.lastReview,
    this.reps = 0,
    this.lapses = 0,
    this.masteredAt,
  });

  final SrsState state;
  final int? step;
  final double? stability;
  final double? difficulty;
  final DateTime due;
  final DateTime? lastReview;
  final int reps;
  final int lapses;
  final DateTime? masteredAt;

  CardState copyWith({DateTime? due, DateTime? masteredAt}) => CardState(
        state: state,
        step: step,
        stability: stability,
        difficulty: difficulty,
        due: due ?? this.due,
        lastReview: lastReview,
        reps: reps,
        lapses: lapses,
        masteredAt: masteredAt ?? this.masteredAt,
      );
}

/// One review's outcome: the new card and the log numbers.
class ReviewResult {
  const ReviewResult({required this.card, required this.scheduledDays, required this.elapsedDays});

  final CardState card;

  /// Days from the review to the new due date.
  final double scheduledDays;

  /// Whole days since the review before (0 for the first).
  final int elapsedDays;
}

/// The FSRS rating of a self-check button: I don't remember = again,
/// Hard = hard, Medium = good, Easy = easy.
int fsrsRatingOf(SelfRating r) => switch (r) {
      SelfRating.dontRemember => 1,
      SelfRating.hard => 2,
      SelfRating.medium => 3,
      SelfRating.easy => 4,
    };

/// The self-check button of an FSRS rating 1–4.
SelfRating selfRatingOf(int fsrsRating) => switch (fsrsRating) {
      1 => SelfRating.dontRemember,
      2 => SelfRating.hard,
      3 => SelfRating.medium,
      _ => SelfRating.easy,
    };

/// The app's one door to the `fsrs` package (fsrs-statuses): nothing else
/// imports it.
class SrsScheduler {
  /// [fuzzing] off gives the exact FSRS intervals (the captions, tests).
  SrsScheduler({SrsConfig config = const SrsConfig(), bool? fuzzing})
      : _fsrs = _make(config, fuzzing ?? config.fuzzing);

  /// A scheduler without fuzzing, for the interval captions.
  SrsScheduler.preview({SrsConfig config = const SrsConfig()}) : _fsrs = _make(config, false);

  final fsrs.Scheduler _fsrs;

  static fsrs.Scheduler _make(SrsConfig c, bool fuzzing) => fsrs.Scheduler(
        desiredRetention: c.desiredRetention,
        learningSteps: c.learningSteps,
        relearningSteps: c.relearningSteps,
        maximumInterval: c.maximumIntervalDays,
        enableFuzzing: fuzzing,
      );

  /// [card] reviewed with [rating] at [nowUtc].
  ReviewResult review(CardState card, SelfRating rating, DateTime nowUtc) {
    final now = nowUtc.toUtc();
    final r = fsrs.Rating.fromValue(fsrsRatingOf(rating));
    final out = _fsrs.reviewCard(_toFsrs(card), r, reviewDateTime: now).card;
    final state = switch (out.state) {
      fsrs.State.learning => SrsState.learning,
      fsrs.State.review => SrsState.review,
      fsrs.State.relearning => SrsState.relearning,
    };
    final lapsed = card.state == SrsState.review && rating == SelfRating.dontRemember;
    final next = CardState(
      state: state,
      step: out.step,
      stability: out.stability,
      difficulty: out.difficulty,
      due: out.due.toUtc(),
      lastReview: now,
      reps: card.reps + 1,
      lapses: card.lapses + (lapsed ? 1 : 0),
      masteredAt: card.masteredAt,
    );
    return ReviewResult(
      card: next,
      scheduledDays: next.due.difference(now).inMinutes / Duration.minutesPerDay,
      elapsedDays: card.lastReview == null ? 0 : now.difference(card.lastReview!).inDays,
    );
  }

  /// The due date each rating would give [card] at [nowUtc].
  Map<SelfRating, DateTime> previewDueDates(CardState card, DateTime nowUtc) => {
        for (final r in SelfRating.values) r: review(card, r, nowUtc).card.due,
      };

  static fsrs.Card _toFsrs(CardState c) {
    if (c.state == SrsState.newCard) {
      return fsrs.Card(cardId: 0, state: fsrs.State.learning, step: 0, due: c.due.toUtc());
    }
    return fsrs.Card(
      cardId: 0,
      state: switch (c.state) {
        SrsState.review => fsrs.State.review,
        SrsState.relearning => fsrs.State.relearning,
        _ => fsrs.State.learning,
      },
      step: c.state == SrsState.review ? null : (c.step ?? 0),
      stability: c.stability,
      difficulty: c.difficulty,
      due: c.due.toUtc(),
      lastReview: c.lastReview?.toUtc(),
    );
  }
}
