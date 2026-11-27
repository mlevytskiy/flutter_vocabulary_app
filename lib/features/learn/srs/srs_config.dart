/// Every number of the spaced repetition and the word statuses
/// (fsrs-statuses, owner 2026-11-27), in one place.
class SrsConfig {
  const SrsConfig();

  // ---- FSRS scheduler ----
  final double desiredRetention = 0.90;
  final List<Duration> learningSteps = const [Duration(minutes: 1), Duration(minutes: 10)];
  final List<Duration> relearningSteps = const [Duration(minutes: 10)];
  final int maximumIntervalDays = 36500;
  final bool fuzzing = true;

  // ---- Learning day ----
  /// A learning day starts at this local hour (daily limits, "today").
  final int dayStartHour = 4;

  // ---- Sessions and statuses ----
  /// Reviews of one word closer than this belong to one session.
  final Duration sessionGap = const Duration(minutes: 60);

  /// Fully learned: at least this many sessions, the last
  /// [fullyLearnedCleanSessions] of them clean.
  final int fullyLearnedSessions = 3;
  final int fullyLearnedCleanSessions = 2;

  /// Not learned: at least this many sessions and a bad sign.
  final int notLearnedSessions = 2;

  /// Not learned also when the last [againWindow] reviews hold at least
  /// [againCount] I don't remember.
  final int againWindow = 5;
  final int againCount = 2;

  // ---- Mastered ----
  final int masteredSessions = 5;
  final int masteredCleanSessions = 3;

  /// The last clean session came at least this long after the one before.
  final Duration masteredGap = const Duration(days: 21);

  /// FSRS stability (days) a mastered word needs.
  final double masteredStabilityDays = 120;

  // ---- Overrides on top of FSRS ----
  /// A fully learned word is never due sooner than this.
  final Duration fullyLearnedMinInterval = const Duration(days: 3);

  /// The first time a word is fully learned, its interval is at most this.
  final Duration fullyLearnedFirstMaxInterval = const Duration(days: 7);

  // ---- Queue ----
  /// New words a learning day may start.
  final int newWordsPerDay = 15;
}
