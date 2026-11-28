import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/collection_folder.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_level.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/activity.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/activity_section.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/learning_now_screen.dart';
import 'package:flutter_vocabulary_app/features/learn/progress/progress_providers.dart';
import 'package:flutter_vocabulary_app/features/reminders/notification_scheduler.dart';
import 'package:flutter_vocabulary_app/features/reminders/reminder_screen.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/router/routes.dart';

/// learning-reminders (owner Maksym, 2026-11-27), variant A: the activity
/// grid's counts, streaks and colour steps from the review times (a
/// learning day starts at 04:00), shown only at the root of Learning
/// progress, its bell opening the reminder page.

final now = DateTime(2026, 11, 27, 12); // a Friday

/// [count] answers on [day], each a different word.
List<ActivityAnswer> times(int day, int count, {int hour = 10}) => [
      for (var i = 0; i < count; i++)
        (at: DateTime(2026, 11, day, hour, i), word: 'w$day-$i')
    ];

ActivityAnswer at(DateTime t, [String word = 'x']) => (at: t, word: word);

class FakeNotifications implements ReminderNotifications {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {}
}

WordCollection _col(String id, {String? folderId}) => WordCollection.create()
  ..collectionId = id
  ..name = id
  ..folderId = folderId
  ..words = [WordPair(word: 'w$id', translation: 't', rowId: '${id}0')];

class _NoWords extends WordsNotifier {
  @override
  Future<WordCollection> build() async => _col('none');
}

/// Taps the "show more" / "show less" pill at the end of the streak line.
Future<void> tapToggle(WidgetTester tester, String label) async {
  expect(
      find.descendant(of: find.byKey(ActivitySection.toggleKey), matching: find.text(label)),
      findsOneWidget,
      reason: 'no "$label" pill');
  await tester.tap(find.byKey(ActivitySection.toggleKey));
  await tester.pumpAndSettle();
}

void main() {
  group('buildActivity', () {
    test(
        'counts days, streak and best; an answer before 04:00 is the day before',
        () {
      final a = buildActivity([
        ...times(27, 3),
        at(DateTime(2026, 11, 26, 3, 30)), // learning day 25 Nov
        at(DateTime(2026, 11, 26, 20)),
        ...times(24, 12),
      ], now);
      expect(a.days, hasLength(activityWeeks * 7));
      final byDate = {
        for (final d in a.days.whereType<ActivityDay>()) d.date: d.words
      };
      expect(byDate[DateTime(2026, 11, 27)], 3);
      expect(byDate[DateTime(2026, 11, 26)], 1);
      expect(byDate[DateTime(2026, 11, 25)], 1);
      expect(byDate[DateTime(2026, 11, 24)], 12);
      expect(a.activeDays, 4);
      expect(a.streak, 4);
      expect(a.best, 4);
    });

    test('the last column holds today, Monday first; later days are empty', () {
      final a = buildActivity(const [], now);
      // Monday 23 Nov starts the last column; Friday is its 5th day.
      expect(a.days[25 * 7]!.date, DateTime(2026, 11, 23));
      expect(a.days[25 * 7 + 4]!.date, DateTime(2026, 11, 27));
      expect(a.days[25 * 7 + 5], isNull);
      expect(a.days[25 * 7 + 6], isNull);
      expect(a.days.first!.date.weekday, DateTime.monday);
      expect(
          activityStart(now),
          DateTime(a.days.first!.date.year, a.days.first!.date.month,
              a.days.first!.date.day, 4));
    });

    test('a today without answers yet does not break the streak', () {
      final a = buildActivity([
        ...times(20, 1),
        ...times(21, 1),
        ...times(22, 1),
        ...times(25, 1),
        ...times(26, 1)
      ], now);
      expect(a.streak, 2);
      expect(a.best, 3);
      expect(a.activeDays, 5);
    });

    test('an empty yesterday ends the streak', () {
      final a = buildActivity([...times(25, 1)], now);
      expect(a.streak, 0);
      expect(a.best, 1);
    });

    test('a word answered several times a day counts once', () {
      final a = buildActivity([
        at(DateTime(2026, 11, 27, 9), 'cat'),
        at(DateTime(2026, 11, 27, 10), 'cat'),
        at(DateTime(2026, 11, 27, 11), 'dog'),
        at(DateTime(2026, 11, 26, 11), 'cat'),
      ], now);
      final byDate = {
        for (final d in a.days.whereType<ActivityDay>()) d.date: d.words
      };
      expect(byDate[DateTime(2026, 11, 27)], 2);
      expect(byDate[DateTime(2026, 11, 26)], 1);
    });

    test('answers outside the grid are ignored', () {
      final a =
          buildActivity(
          [at(DateTime(2025, 1, 1)), at(DateTime(2026, 12, 1))], now);
      expect(a.activeDays, 0);
    });
  });

  test('colour steps: none, 1–4, 5–12, 13–24, 25+', () {
    expect([0, 1, 4, 5, 12, 13, 24, 25, 300].map(activityLevel),
        [0, 1, 1, 2, 2, 3, 3, 4, 4]);
  });

  test('the tapped day line', () {
    expect(activityDayText(ActivityDay(DateTime(2026, 11, 26), 34)),
        'Thu, 26 Nov: 34 words');
    expect(activityDayText(ActivityDay(DateTime(2026, 11, 26), 1)),
        'Thu, 26 Nov: 1 word');
    expect(activityDayText(ActivityDay(DateTime(2026, 11, 22), 0)),
        'Sun, 22 Nov: no learning');
  });

  testWidgets(
      'the activity part shows at the root only, above the current collection',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final folder = CollectionFolder()
      ..folderId = 'f'
      ..name = 'Folder f';
    final cols = [for (var i = 0; i < 3; i++) _col('a$i')];
    final inside = _col('in', folderId: 'f');
    final container = ProviderContainer(overrides: [
      learningDataProvider.overrideWith((ref) =>
          Stream.value((collections: [...cols, inside], folders: [folder]))),
      collectionLevelProvider(null).overrideWith((ref) => Stream.value([
            for (final c in cols) LevelItem.collection(c),
            LevelItem.folder(folder),
          ])),
      collectionLevelProvider('f')
          .overrideWith((ref) => Stream.value([LevelItem.collection(inside)])),
      wordsProvider.overrideWith(_NoWords.new),
      progressClockProvider.overrideWithValue(() => now),
      learningActivityProvider.overrideWith((ref) async =>
          buildActivity([...times(26, 34), ...times(27, 2)], now)),
      reminderNotificationsProvider.overrideWithValue(FakeNotifications()),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: LearningNowScreen()),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    await tapToggle(tester, 'more');
    final sentence = tester.widget<RichText>(find
        .descendant(
            of: find.byKey(ActivitySection.sentenceKey),
            matching: find.byType(RichText))
        .first);
    expect(sentence.text.toPlainText(),
        contains('You learned on 2 days in the last 6 months.'));
    expect(find.textContaining('Streak now: '), findsOneWidget);
    expect(find.byKey(ActivitySection.bellKey), findsOneWidget);

    // A tap on a day shows it.
    await tester.tap(find.byKey(ActivitySection.dayKey(25 * 7 + 3)));
    await tester.pump();
    expect(find.text('Thu, 26 Nov: 34 words'), findsOneWidget);

    await tester.tap(find.text('Folder f'));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(find.byType(ActivitySection), findsNothing);
  });

  testWidgets('the bell opens the Learning reminder page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: ActivitySection())),
      $learningReminderRoute,
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        learningActivityProvider
            .overrideWith((ref) async => buildActivity(const [], now)),
        reminderNotificationsProvider.overrideWithValue(FakeNotifications()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    await tapToggle(tester, 'more');
    await tester.tap(find.byKey(ActivitySection.bellKey));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderScreen), findsOneWidget);
    expect(find.text('How long do you want to learn a day?'), findsOneWidget);
    expect(const LearningReminderRoute().location, '/reminder');
  });

  testWidgets('collapsed by default: streak and show more; toggles',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        learningActivityProvider
            .overrideWith((ref) async => buildActivity(const [], now)),
        reminderNotificationsProvider.overrideWithValue(FakeNotifications()),
      ],
      child: const MaterialApp(home: Scaffold(body: ActivitySection())),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Streak now: ', findRichText: true),
        findsOneWidget);
    expect(
        find.textContaining('more', findRichText: true), findsOneWidget);
    expect(find.byKey(ActivitySection.sentenceKey), findsNothing);
    expect(find.byKey(ActivitySection.bellKey), findsNothing);
    expect(find.byKey(ActivitySection.dayLineKey), findsNothing);
    expect(find.byKey(ActivitySection.dayKey(25 * 7 + 3)), findsNothing);

    await tapToggle(tester, 'more');
    expect(find.byKey(ActivitySection.sentenceKey), findsOneWidget);
    expect(find.byKey(ActivitySection.bellKey), findsOneWidget);
    expect(find.byKey(ActivitySection.dayLineKey), findsOneWidget);
    expect(
        find.textContaining('less', findRichText: true), findsOneWidget);

    await tapToggle(tester, 'less');
    expect(find.byKey(ActivitySection.sentenceKey), findsNothing);
    expect(find.byKey(ActivitySection.bellKey), findsNothing);
    expect(
        find.textContaining('more', findRichText: true), findsOneWidget);
  });

  testWidgets('How many words you try to learn per day opens and closes the colour key',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        learningActivityProvider
            .overrideWith((ref) async => buildActivity(const [], now)),
        reminderNotificationsProvider.overrideWithValue(FakeNotifications()),
      ],
      child: const MaterialApp(home: Scaffold(body: ActivitySection())),
    ));
    await tester.pumpAndSettle();
    await tapToggle(tester, 'more');
    expect(find.text('How many words\nyou try to learn per day'), findsOneWidget);
    expect(find.byKey(ActivitySection.keyKey), findsNothing);

    await tester.tap(find.byKey(ActivitySection.keyLinkKey));
    await tester.pumpAndSettle();
    expect(find.byKey(ActivitySection.keyKey), findsOneWidget);
    for (final r in ['0', '1–4', '5–12', '13–24', '25+']) {
      expect(find.text(r), findsOneWidget, reason: r);
    }

    await tester.tap(find.byKey(ActivitySection.keyLinkKey));
    await tester.pumpAndSettle();
    expect(find.byKey(ActivitySection.keyKey), findsNothing);
  });
}
