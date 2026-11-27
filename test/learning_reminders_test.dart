import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/review_log.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/features/reminders/calendar_link.dart';
import 'package:flutter_vocabulary_app/features/reminders/notification_scheduler.dart';
import 'package:flutter_vocabulary_app/features/reminders/reminder_schedule.dart';
import 'package:flutter_vocabulary_app/features/reminders/reminder_screen.dart';
import 'package:flutter_vocabulary_app/features/reminders/reminder_service.dart';
import 'package:flutter_vocabulary_app/features/reminders/reminder_settings.dart';

/// learning-reminders (owner Maksym, 2026-11-27): the reminder plan (the
/// day's reminder and its repeats on the chosen days, none today once today
/// has an answer, at most 60 pending), the Google Calendar link, the
/// settings value, the service setting reminders again after an answer, and
/// the R1 page.

final now = DateTime(2026, 11, 27, 12); // a Friday
const everyDay = ReminderSettings(on: true);
const withRepeats =
    ReminderSettings(on: true, repeat: true, repeatEvery: 30, repeatTimes: 2);

class FakeNotifications implements ReminderNotifications {
  final scheduled = <DateTime>[];
  var cancels = 0;
  var asked = 0;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  Future<void> cancelAll() async {
    cancels++;
    scheduled.clear();
  }

  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async =>
      scheduled.add(at);
}

void main() {
  group('planReminders', () {
    test(
        'the day’s reminder and its repeats, every chosen day for 7 days ahead',
        () {
      final plan = planReminders(withRepeats, now, learnedToday: false);
      expect(plan.take(3).map((p) => p.at), [
        DateTime(2026, 11, 27, 19, 30),
        DateTime(2026, 11, 27, 20),
        DateTime(2026, 11, 27, 20, 30),
      ]);
      expect(plan.take(3).map((p) => p.repeat), [0, 1, 2]);
      expect(plan, hasLength(8 * 3));
    });

    test('without repeats only the day’s reminder', () {
      expect(planReminders(everyDay, now, learnedToday: false), hasLength(8));
    });

    test('nothing today once today has an answer', () {
      final plan = planReminders(withRepeats, now, learnedToday: true);
      expect(plan.first.at, DateTime(2026, 11, 28, 19, 30));
      expect(plan, hasLength(7 * 3));
    });

    test('times already past are left out', () {
      final plan = planReminders(withRepeats, DateTime(2026, 11, 27, 20, 10),
          learnedToday: false);
      expect(plan.first.at, DateTime(2026, 11, 27, 20, 30));
      expect(plan.first.repeat, 2);
    });

    test('only the chosen days', () {
      const mondays = ReminderSettings(
          on: true, days: [true, false, false, false, false, false, false]);
      expect(planReminders(mondays, now, learnedToday: false).map((p) => p.at),
          [DateTime(2026, 11, 30, 19, 30)]);
      const none = ReminderSettings(
          on: true, days: [false, false, false, false, false, false, false]);
      expect(planReminders(none, now, learnedToday: false), isEmpty);
    });

    test('a reminder before 04:00 belongs to the learning day before', () {
      const night = ReminderSettings(on: true, minuteOfDay: 3 * 60 + 30);
      final plan = planReminders(night, now, learnedToday: true);
      // Sat 03:30 is still Friday's learning day, which already has an answer.
      expect(plan.first.at, DateTime(2026, 11, 29, 3, 30));
    });

    test('off asks for nothing; never more than 60 pending', () {
      expect(planReminders(const ReminderSettings(), now, learnedToday: false),
          isEmpty);
      const many = ReminderSettings(
          on: true, repeat: true, repeatEvery: 15, repeatTimes: 3);
      expect(planReminders(many, now, learnedToday: false, daysAhead: 30),
          hasLength(reminderCap));
      expect(reminderCap, lessThan(64));
    });

    test('the "Next ones" line', () {
      expect(repeatTimesText(withRepeats), '20:00, 20:30');
      expect(
          repeatTimesText(const ReminderSettings(
              minuteOfDay: 23 * 60 + 30, repeatEvery: 60, repeatTimes: 1)),
          '00:30');
    });
  });

  group('Google Calendar link', () {
    test(
        'every day: a daily event of the goal’s length, today when still ahead',
        () {
      final url = googleCalendarUrl(everyDay, now)!;
      expect(url.host, 'calendar.google.com');
      expect(url.path, '/calendar/render');
      expect(url.queryParameters['action'], 'TEMPLATE');
      expect(url.queryParameters['text'], 'Learn English');
      expect(url.queryParameters['dates'], '20261127T193000/20261127T194000');
      expect(url.queryParameters['recur'], 'RRULE:FREQ=DAILY');
    });

    test('chosen days: weekly on them, starting on the next one', () {
      const s = ReminderSettings(
          on: true,
          goalMinutes: 20,
          days: [true, false, true, false, false, false, false]);
      final url = googleCalendarUrl(s, now)!;
      expect(url.queryParameters['recur'], 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE');
      expect(url.queryParameters['dates'], '20261130T193000/20261130T195000');
      expect(calendarSummary(s), '19:30–19:50, on Mon, Wed');
    });

    test('past today’s time it starts tomorrow; no days, no link', () {
      final url = googleCalendarUrl(everyDay, DateTime(2026, 11, 27, 21))!;
      expect(url.queryParameters['dates'], startsWith('20261128T1930'));
      const none = ReminderSettings(
          days: [false, false, false, false, false, false, false]);
      expect(googleCalendarUrl(none, now), isNull);
    });
  });

  test('settings survive JSON; bad values fall back', () {
    const s = ReminderSettings(
        on: true,
        goalMinutes: 15,
        minuteOfDay: 480,
        days: [true, false, true, false, true, false, true],
        repeat: true,
        repeatEvery: 60,
        repeatTimes: 3);
    final back = ReminderSettings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.toJson(), s.toJson());
    final bad = ReminderSettings.fromJson({
      'goal': 7,
      'time': 9999,
      'days': [1],
      'every': 5,
      'times': 9
    });
    expect(bad.toJson(), const ReminderSettings().toJson());
  });

  group('with a store', () {
    late Directory dir;
    late CollectionStore store;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final saved = HttpOverrides.current;
      HttpOverrides.global = null;
      try {
        await Isar.initializeIsarCore(download: true);
      } finally {
        HttpOverrides.global = saved;
      }
      SharedPreferences.setMockInitialValues({});
      dir = Directory.systemTemp.createTempSync('learning_reminders_test');
      store = await CollectionStore.open(directory: dir.path);
    });

    tearDownAll(() async {
      await store.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    ReminderService service(FakeNotifications fake) => ReminderService(
          settings: ReminderStore(),
          notifications: fake,
          store: () async => store,
          clock: () => now,
        );

    test(
        'an answer in a session takes today’s reminders away; imported logs do not count',
        () async {
      SharedPreferences.setMockInitialValues({});
      await ReminderStore().save(withRepeats);
      final c = await store.create(keep: true);
      final fake = FakeNotifications();
      final s = service(fake);
      await s.start();
      expect(fake.scheduled.first, DateTime(2026, 11, 27, 19, 30));

      // An imported log (the move from Leitner boxes) is no learning.
      await store.updateWithLogs(
          c.collectionId,
          (_) => [
                ReviewLog()
                  ..rowId = 'r0'
                  ..rating = 3
                  ..reviewedAt = DateTime(2026, 11, 27, 11).toUtc()
                  ..imported = true,
              ]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await s.reschedule();
      expect(fake.scheduled.first, DateTime(2026, 11, 27, 19, 30));

      final before = fake.cancels;
      await store.updateWithLogs(
          c.collectionId,
          (_) => [
                ReviewLog()
                  ..rowId = 'r1'
                  ..rating = 3
                  ..reviewedAt = DateTime(2026, 11, 27, 11, 30).toUtc(),
              ]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await s.reschedule(); // waits for the one the answer started
      expect(fake.cancels, greaterThanOrEqualTo(before + 2),
          reason: 'the answer set them again by itself');
      expect(fake.scheduled.first, DateTime(2026, 11, 28, 19, 30));
      expect(fake.scheduled, hasLength(7 * 3));
      s.dispose();
    });

    test('turned off, every pending reminder goes', () async {
      SharedPreferences.setMockInitialValues({});
      await ReminderStore().save(const ReminderSettings());
      final fake = FakeNotifications()..scheduled.add(DateTime(2030));
      await service(fake).reschedule();
      expect(fake.scheduled, isEmpty);
      expect(fake.cancels, 1);
    });

    test('a write without logs sends no answer event', () async {
      final c = await store.create(keep: true);
      var events = 0;
      final sub = store.reviewsWritten.listen((_) => events++);
      await store.updateWithLogs(c.collectionId, (_) => const []);
      await store.update(c.collectionId, (_) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(events, 0);
      await sub.cancel();
    });
  });

  group('Learning reminder page', () {
    Future<(FakeNotifications, List<Uri>)> pump(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(420, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fake = FakeNotifications();
      final opened = <Uri>[];
      await tester.pumpWidget(ProviderScope(
        overrides: [
          reminderNotificationsProvider.overrideWithValue(fake),
          reminderClockProvider.overrideWithValue(() => now),
          reminderUrlOpenerProvider.overrideWithValue((u) async {
            opened.add(u);
            return true;
          }),
        ],
        child: const MaterialApp(home: ReminderScreen()),
      ));
      await tester.pumpAndSettle();
      return (fake, opened);
    }

    testWidgets(
        'turning it on asks for notifications; repeats show the next times; Save stores it',
        (tester) async {
      final (fake, _) = await pump(tester);
      expect(find.text('Learning reminder'), findsOneWidget);
      expect(find.byKey(ReminderScreen.timeKey), findsNothing,
          reason: 'off by default');
      await tester.tap(find.byKey(ReminderScreen.onKey));
      await tester.pumpAndSettle();
      expect(fake.asked, 1);
      expect(find.text('19:30'), findsWidgets);
      await tester.tap(find.byKey(ReminderScreen.goalKey(15)));
      await tester.tap(find.byKey(ReminderScreen.dayKey(6)));
      await tester.tap(find.byKey(ReminderScreen.repeatKey));
      await tester.pumpAndSettle();
      expect(find.text('Next ones: 20:00, 20:30.'), findsOneWidget);
      await tester.tap(find.byKey(ReminderScreen.everyKey(15)));
      await tester.tap(find.byKey(ReminderScreen.timesKey(3)));
      await tester.pumpAndSettle();
      expect(find.text('Next ones: 19:45, 20:00, 20:15.'), findsOneWidget);
      expect(find.text('Time for 15 minutes of English'), findsOneWidget);
      await tester.tap(find.byKey(ReminderScreen.saveKey));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final stored = ReminderSettings.fromJson(
          jsonDecode(prefs.getString(ReminderStore.key)!)
              as Map<String, dynamic>);
      expect(stored.on, isTrue);
      expect(stored.goalMinutes, 15);
      expect(stored.days, [true, true, true, true, true, true, false]);
      expect(stored.repeatEvery, 15);
      expect(stored.repeatTimes, 3);
      expect(fake.cancels, greaterThan(0),
          reason: 'Save sets the reminders again');
    });

    testWidgets(
        'Add to Google Calendar confirms first, then opens the event link',
        (tester) async {
      final (_, opened) = await pump(tester);
      await tester.tap(find.byKey(ReminderScreen.onKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ReminderScreen.calendarKey));
      await tester.pumpAndSettle();
      expect(
          find.text('Google Calendar opens with this event'), findsOneWidget);
      expect(find.textContaining('ring even on days you already learned'),
          findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      await tester.tap(find.byKey(ReminderScreen.calendarKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ReminderScreen.calendarOpenKey));
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(opened.single.queryParameters['recur'], 'RRULE:FREQ=DAILY');
      expect(opened.single.queryParameters['dates'],
          '20261127T193000/20261127T194000');
    });
  });
}
