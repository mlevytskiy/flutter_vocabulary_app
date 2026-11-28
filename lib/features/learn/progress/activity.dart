import '../srs/srs_config.dart';
import '../srs/srs_status.dart';

/// The pure rules of the activity grid on the root of Learning progress
/// (learning-reminders, owner 2026-11-27, variant A): one box per learning
/// day (a day starts at [SrsConfig.dayStartHour]), coloured by the words
/// tried that day (each word once a day, owner 2026-11-28; were answers). Nothing here reads the store.

/// Weeks the grid shows: about 6 months.
const activityWeeks = 26;

/// One answer for the grid: when it was given and the word's box key.
typedef ActivityAnswer = ({DateTime at, String word});

/// One learning day of the grid: its calendar date (local midnight) and how
/// many different words were tried in it (a word answered twice counts once).
class ActivityDay {
  const ActivityDay(this.date, this.words);

  final DateTime date;
  final int words;

  /// The colour step, 0 (none) to 4: 1–4 words, 5–12, 13–24, 25 and more
  /// (full primary; halved steps, owner 2026-11-28).
  int get level => activityLevel(words);
}

/// The colour step for [words] tried in one day (see [ActivityDay.level]).
int activityLevel(int words) => words <= 0
    ? 0
    : words < 5
        ? 1
        : words < 13
            ? 2
            : words < 25
                ? 3
                : 4;

/// The words per day of each colour step, for the key under the legend.
const activityLevelRanges = ['0', '1–4', '5–12', '13–24', '25+'];

/// The grid: [weeks] columns of 7 days, Monday first, the last column holding
/// today; days after today are null.
class Activity {
  const Activity({
    required this.days,
    required this.activeDays,
    required this.streak,
    required this.best,
    required this.weeks,
  });

  /// `weeks * 7` cells, column by column (week by week), Monday first.
  final List<ActivityDay?> days;

  /// Days in the grid with at least one answer.
  final int activeDays;

  /// Days in a row with answers up to today; a today without answers yet does
  /// not break it (it counts up to yesterday).
  final int streak;

  /// The longest run of days in a row with answers in the grid.
  final int best;

  final int weeks;
}

/// The calendar date of the learning day [t] falls in.
DateTime learningDate(DateTime t, [SrsConfig config = const SrsConfig()]) {
  final s = learningDayStart(t, config);
  return DateTime(s.year, s.month, s.day);
}

/// The first date of the grid for [now]: the Monday [weeks] - 1 weeks before
/// the week of today's learning day.
DateTime activityFirstDate(DateTime now,
    {int weeks = activityWeeks, SrsConfig config = const SrsConfig()}) {
  final today = learningDate(now, config);
  return DateTime(today.year, today.month,
      today.day - (today.weekday - DateTime.monday) - (weeks - 1) * 7);
}

/// When the grid's first learning day starts, for the store query.
DateTime activityStart(DateTime now,
    {int weeks = activityWeeks, SrsConfig config = const SrsConfig()}) {
  final first = activityFirstDate(now, weeks: weeks, config: config);
  return DateTime(first.year, first.month, first.day, config.dayStartHour);
}

/// The grid for [now] from the [answers] (any order, UTC or local; times
/// outside the grid are ignored): each day counts its different words.
Activity buildActivity(Iterable<ActivityAnswer> answers, DateTime now,
    {int weeks = activityWeeks, SrsConfig config = const SrsConfig()}) {
  final words = <DateTime, Set<String>>{};
  for (final a in answers) {
    (words[learningDate(a.at, config)] ??= {}).add(a.word);
  }
  final counts = {for (final e in words.entries) e.key: e.value.length};
  final today = learningDate(now, config);
  final first = activityFirstDate(now, weeks: weeks, config: config);
  final days = <ActivityDay?>[];
  var active = 0, run = 0, best = 0;
  for (var i = 0; i < weeks * 7; i++) {
    final date = DateTime(first.year, first.month, first.day + i);
    if (date.isAfter(today)) {
      days.add(null);
      continue;
    }
    final n = counts[date] ?? 0;
    days.add(ActivityDay(date, n));
    if (n > 0) {
      active++;
      run++;
      if (run > best) best = run;
    } else if (date != today) {
      run = 0;
    }
  }
  return Activity(
      days: days, activeDays: active, streak: run, best: best, weeks: weeks);
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const activityMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// The line under the grid for a tapped day: "Thu, 26 Nov: 34 words".
String activityDayText(ActivityDay day) {
  final d = day.date;
  final head =
      '${_weekdays[d.weekday - 1]}, ${d.day} ${activityMonths[d.month - 1]}';
  return switch (day.words) {
    0 => '$head: no learning',
    1 => '$head: 1 word',
    final n => '$head: $n words',
  };
}

/// "1 day" / "N days".
String daysText(int n) => n == 1 ? '1 day' : '$n days';
