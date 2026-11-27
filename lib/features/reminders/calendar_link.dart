import 'reminder_settings.dart';

/// The Google Calendar link of the learning reminder (learning-reminders,
/// owner 2026-11-27): no API and no sign-in; Google Calendar opens with the
/// event filled in and the user confirms it there.

const calendarEventTitle = 'Learn English';
const calendarEventDetails =
    'Open the vocabulary app and learn your words for today.';

/// The first time on or after [now] that [s] reminds: today when its time is
/// still ahead and today is a chosen day, else the next chosen day. Null when
/// no day is chosen.
DateTime? nextOccurrence(ReminderSettings s, DateTime now) {
  if (!s.days.contains(true)) return null;
  final local = now.toLocal();
  for (var d = 0; d <= 7; d++) {
    final date = DateTime(local.year, local.month, local.day + d);
    if (!s.days[date.weekday - 1]) continue;
    final at = DateTime(date.year, date.month, date.day, s.hour, s.minute);
    if (at.isAfter(local)) return at;
  }
  return null;
}

const _byDay = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// The RRULE of [s]: every day, or weekly on the chosen days.
String calendarRule(ReminderSettings s) => s.days.every((d) => d)
    ? 'RRULE:FREQ=DAILY'
    : 'RRULE:FREQ=WEEKLY;BYDAY=${[
        for (var i = 0; i < 7; i++)
          if (s.days[i]) _byDay[i],
      ].join(',')}';

String _stamp(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}${t.month.toString().padLeft(2, '0')}'
    '${t.day.toString().padLeft(2, '0')}T${t.hour.toString().padLeft(2, '0')}'
    '${t.minute.toString().padLeft(2, '0')}00';

/// The link that opens Google Calendar's new-event page with a repeating
/// [ReminderSettings.goalMinutes]-minute event at the next occurrence (local
/// time, the calendar's own time zone). Null when no day is chosen.
Uri? googleCalendarUrl(ReminderSettings s, DateTime now) {
  final start = nextOccurrence(s, now);
  if (start == null) return null;
  final end = start.add(Duration(minutes: s.goalMinutes));
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': calendarEventTitle,
    'dates': '${_stamp(start)}/${_stamp(end)}',
    'recur': calendarRule(s),
    'details': calendarEventDetails,
  });
}

/// The sheet's summary line: "19:30–19:40, every day" or "…, on Mon, Wed".
String calendarSummary(ReminderSettings s) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final when = s.days.every((d) => d)
      ? 'every day'
      : 'on ${[
          for (var i = 0; i < 7; i++)
            if (s.days[i]) names[i]
        ].join(', ')}';
  return '${hhmm(s.minuteOfDay)}–${hhmm(s.minuteOfDay + s.goalMinutes)}, $when';
}
