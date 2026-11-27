import '../../../core/models/word_status.dart';
import '../session/self_check.dart' show SelfRating;
import 'srs_config.dart';
import 'srs_scheduler.dart';

/// The pure status rules of fsrs-statuses (owner 2026-11-27). Nothing here
/// touches the store or the clock.

/// One answer in a word's history.
class ReviewEvent {
  const ReviewEvent(this.rating, this.at);

  final SelfRating rating;

  /// When it was given, UTC.
  final DateTime at;

  @override
  String toString() => 'ReviewEvent(${rating.name}, $at)';
}

/// Medium or Easy.
bool isPositive(SelfRating r) => r == SelfRating.medium || r == SelfRating.easy;

/// [events] in sessions, oldest first: neighbouring answers less than
/// [SrsConfig.sessionGap] apart share a session.
List<List<ReviewEvent>> groupSessions(List<ReviewEvent> events, [SrsConfig config = const SrsConfig()]) {
  final sorted = [...events]..sort((a, b) => a.at.compareTo(b.at));
  final out = <List<ReviewEvent>>[];
  for (final e in sorted) {
    if (out.isEmpty || e.at.difference(out.last.last.at) >= config.sessionGap) {
      out.add([e]);
    } else {
      out.last.add(e);
    }
  }
  return out;
}

/// Every answer of [session] was Medium or Easy.
bool isClean(List<ReviewEvent> session) => session.every((e) => isPositive(e.rating));

/// The start of the learning day [now] falls in: [SrsConfig.dayStartHour]
/// local time, the day before when [now] is earlier than that hour.
DateTime learningDayStart(DateTime now, [SrsConfig config = const SrsConfig()]) {
  final t = now.toLocal();
  final start = DateTime(t.year, t.month, t.day, config.dayStartHour);
  return t.isBefore(start) ? DateTime(t.year, t.month, t.day - 1, config.dayStartHour) : start;
}

/// The end of the learning day [now] falls in (the next day's start).
DateTime learningDayEnd(DateTime now, [SrsConfig config = const SrsConfig()]) {
  final s = learningDayStart(now, config);
  return DateTime(s.year, s.month, s.day + 1, config.dayStartHour);
}

/// The status of a word with [card] and history [logs] (spec §4; the first
/// rule that matches wins). Pure.
WordStatus computeStatus(CardState card, List<ReviewEvent> logs, [SrsConfig config = const SrsConfig()]) {
  if (card.masteredAt != null) return WordStatus.mastered;
  if (logs.isEmpty) return WordStatus.newWord;
  final sessions = groupSessions(logs, config);
  final last = sessions.last.last.rating;
  if (sessions.length >= config.fullyLearnedSessions &&
      sessions.reversed.take(config.fullyLearnedCleanSessions).every(isClean)) {
    return WordStatus.fullyLearned;
  }
  if (sessions.length >= config.notLearnedSessions) {
    final sorted = [for (final s in sessions) ...s];
    final recent = sorted.reversed.take(config.againWindow);
    final agains = recent.where((e) => e.rating == SelfRating.dontRemember).length;
    if (!isPositive(last) || card.state == SrsState.relearning || agains >= config.againCount) {
      return WordStatus.notLearned;
    }
  }
  if (isPositive(last)) return WordStatus.learned;
  return WordStatus.newWord;
}

/// Whether a word with [card], history [logs] and status [status] (worked
/// out after the latest answer) is promoted to mastered (spec §4).
bool shouldMaster(WordStatus status, CardState card, List<ReviewEvent> logs,
    [SrsConfig config = const SrsConfig()]) {
  if (status != WordStatus.fullyLearned) return false;
  final sessions = groupSessions(logs, config);
  if (sessions.length < config.masteredSessions) return false;
  if (!sessions.reversed.take(config.masteredCleanSessions).every(isClean)) return false;
  final gap = sessions.last.first.at.difference(sessions[sessions.length - 2].last.at);
  if (gap < config.masteredGap) return false;
  return (card.stability ?? 0) >= config.masteredStabilityDays;
}

/// The English name of [status] for the results.
String statusName(WordStatus status) => switch (status) {
      WordStatus.newWord => 'New',
      WordStatus.notLearned => 'Not learned',
      WordStatus.learned => 'Learned',
      WordStatus.fullyLearned => 'Fully learned',
      WordStatus.mastered => 'Mastered',
    };
