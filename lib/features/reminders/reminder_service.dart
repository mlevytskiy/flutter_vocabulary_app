import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/services/collection_store.dart';
import '../learn/srs/srs_status.dart' show learningDayStart;
import 'notification_scheduler.dart';
import 'reminder_schedule.dart';
import 'reminder_settings.dart';

/// Sets the learning reminders (learning-reminders, owner 2026-11-27): on app
/// start, on Save, and after every answer in a learning session, when the
/// rest of today's reminders go (one Learn session a day is enough).
class ReminderService {
  ReminderService({
    required this.settings,
    required this.notifications,
    required this.store,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ReminderStore settings;
  final ReminderNotifications notifications;
  final Future<CollectionStore> Function() store;
  final DateTime Function() _clock;

  StreamSubscription<void>? _sub;
  Future<void> _running = Future.value();

  /// Starts listening for answers and sets the reminders once.
  Future<void> start() async {
    try {
      final s = await store();
      _sub ??= s.reviewsWritten.listen((_) => reschedule());
    } catch (e) {
      debugPrint('VOCAB: reminders not listening ($e)');
    }
    await reschedule();
  }

  /// Removes every pending reminder and sets the ones the settings ask for,
  /// leaving out today's when today already has an answer. Calls run one
  /// after another. Never throws.
  Future<void> reschedule() => _running = _running.then((_) async {
        try {
          final s = await settings.load();
          await notifications.cancelAll();
          if (!s.on) return;
          final now = _clock();
          final learned =
              (await (await store()).reviewTimesSince(learningDayStart(now)))
                  .isNotEmpty;
          final plan = planReminders(s, now, learnedToday: learned);
          for (var i = 0; i < plan.length; i++) {
            await notifications.schedule(
                i + 1, plan[i].at, reminderTitle(s), reminderBody);
          }
        } catch (e) {
          debugPrint('VOCAB: reminders not set ($e)');
        }
      });

  void dispose() => _sub?.cancel();
}
