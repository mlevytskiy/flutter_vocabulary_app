import '../learn/srs/srs_status.dart' show learningDayStart;
import 'reminder_settings.dart';

/// The pure planning rules of the learning reminder (learning-reminders,
/// owner 2026-11-27). Nothing here touches the phone's notifications.

/// How many days ahead the reminders are set; they are set again on Save, on
/// app start and after every answer in a learning session.
const reminderDaysAhead = 7;

/// At most this many reminders are pending at once: iOS keeps only 64.
const reminderCap = 60;

/// One reminder to set: when, and whether it repeats an ignored one.
class PlannedReminder {
  const PlannedReminder(this.at, {this.repeat = 0});

  /// Local time.
  final DateTime at;

  /// 0 for the day's reminder, 1… for "remind me again".
  final int repeat;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder && other.at == at && other.repeat == repeat;

  @override
  int get hashCode => Object.hash(at, repeat);

  @override
  String toString() => 'PlannedReminder($at, repeat: $repeat)';
}

/// The reminders [s] asks for from [now] on, oldest first: on each chosen day
/// within [daysAhead] days, the day's reminder at its time and, with "remind
/// me again", up to [ReminderSettings.repeatTimes] more, each
/// [ReminderSettings.repeatEvery] minutes after the one before. Times already
/// past are left out, and so is every reminder of today's learning day when
/// [learnedToday] (owner: one Learn session a day is enough). At most [cap].
List<PlannedReminder> planReminders(
  ReminderSettings s,
  DateTime now, {
  required bool learnedToday,
  int daysAhead = reminderDaysAhead,
  int cap = reminderCap,
}) {
  if (!s.on || !s.days.contains(true)) return const [];
  final local = now.toLocal();
  final todayStart = learningDayStart(local);
  final out = <PlannedReminder>[];
  for (var d = 0; d <= daysAhead && out.length < cap; d++) {
    final date = DateTime(local.year, local.month, local.day + d);
    if (!s.days[date.weekday - 1]) continue;
    final main = DateTime(date.year, date.month, date.day, s.hour, s.minute);
    final times = [
      main,
      if (s.repeat)
        for (var k = 1; k <= s.repeatTimes; k++)
          main.add(Duration(minutes: s.repeatEvery * k)),
    ];
    for (var k = 0; k < times.length && out.length < cap; k++) {
      final at = times[k];
      if (!at.isAfter(local)) continue;
      if (learnedToday && learningDayStart(at) == todayStart) continue;
      out.add(PlannedReminder(at, repeat: k));
    }
  }
  return out;
}

/// The "Next ones: …" line of the reminder page: the repeat times after the
/// day's reminder, e.g. "20:00, 20:30".
String repeatTimesText(ReminderSettings s) => [
      for (var k = 1; k <= s.repeatTimes; k++)
        hhmm(s.minuteOfDay + s.repeatEvery * k),
    ].join(', ');

/// The notification's title for [s].
String reminderTitle(ReminderSettings s) =>
    'Time for ${s.goalMinutes} minutes of English';

/// The notification's text.
const reminderBody = 'Your words are waiting for a review.';
