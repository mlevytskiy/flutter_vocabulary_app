import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The learning reminder's settings (learning-reminders, owner 2026-11-27):
/// kept in one shared_preferences value, no domain model.
class ReminderSettings {
  const ReminderSettings({
    this.on = false,
    this.goalMinutes = 10,
    this.minuteOfDay = 19 * 60 + 30,
    this.days = const [true, true, true, true, true, true, true],
    this.repeat = false,
    this.repeatEvery = 30,
    this.repeatTimes = 2,
  });

  /// "Remind me to learn".
  final bool on;

  /// "How long do you want to learn a day?": 5, 10, 15, 20 or 30. Used in
  /// the notification's text and as the calendar event's length only.
  final int goalMinutes;

  /// The reminder's time, minutes after local midnight.
  final int minuteOfDay;

  /// The chosen days, Monday first (7 values).
  final List<bool> days;

  /// "Remind me again if I ignore it".
  final bool repeat;

  /// "Again after": 15, 30 or 60 minutes.
  final int repeatEvery;

  /// "At most": 1, 2 or 3 more times.
  final int repeatTimes;

  static const goalChoices = [5, 10, 15, 20, 30];
  static const everyChoices = [15, 30, 60];
  static const timesChoices = [1, 2, 3];

  int get hour => minuteOfDay ~/ 60;
  int get minute => minuteOfDay % 60;

  ReminderSettings copyWith({
    bool? on,
    int? goalMinutes,
    int? minuteOfDay,
    List<bool>? days,
    bool? repeat,
    int? repeatEvery,
    int? repeatTimes,
  }) =>
      ReminderSettings(
        on: on ?? this.on,
        goalMinutes: goalMinutes ?? this.goalMinutes,
        minuteOfDay: minuteOfDay ?? this.minuteOfDay,
        days: days ?? this.days,
        repeat: repeat ?? this.repeat,
        repeatEvery: repeatEvery ?? this.repeatEvery,
        repeatTimes: repeatTimes ?? this.repeatTimes,
      );

  Map<String, dynamic> toJson() => {
        'on': on,
        'goal': goalMinutes,
        'time': minuteOfDay,
        'days': [for (final d in days) d ? 1 : 0],
        'repeat': repeat,
        'every': repeatEvery,
        'times': repeatTimes,
      };

  factory ReminderSettings.fromJson(Map<String, dynamic> j) {
    int pick(Object? v, List<int> allowed, int fallback) =>
        v is int && allowed.contains(v) ? v : fallback;
    final rawDays = j['days'];
    final days = rawDays is List && rawDays.length == 7
        ? [for (final d in rawDays) d == 1 || d == true]
        : const [true, true, true, true, true, true, true];
    final time = j['time'];
    return ReminderSettings(
      on: j['on'] == true,
      goalMinutes: pick(j['goal'], goalChoices, 10),
      minuteOfDay:
          time is int && time >= 0 && time < 24 * 60 ? time : 19 * 60 + 30,
      days: days,
      repeat: j['repeat'] == true,
      repeatEvery: pick(j['every'], everyChoices, 30),
      repeatTimes: pick(j['times'], timesChoices, 2),
    );
  }
}

/// "HH:MM" for minutes after midnight.
String hhmm(int minuteOfDay) {
  final m = minuteOfDay % (24 * 60);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

/// Reads and writes [ReminderSettings] in shared_preferences
/// (`learning_reminder`). Never throws: a bad value reads as the defaults.
class ReminderStore {
  static const key = 'learning_reminder';

  Future<ReminderSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return const ReminderSettings();
      return ReminderSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ReminderSettings();
    }
  }

  Future<void> save(ReminderSettings s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(s.toJson()));
    } catch (_) {
      // ignored on purpose: a failed write keeps the old reminder
    }
  }
}
