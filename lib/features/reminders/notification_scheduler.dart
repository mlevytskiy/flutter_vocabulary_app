import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The phone's notifications as the learning reminder needs them
/// (learning-reminders). The only file that imports
/// flutter_local_notifications; tests use a fake.
abstract class ReminderNotifications {
  /// Asks for the right to show notifications; true when granted.
  Future<bool> requestPermission();

  /// Removes every pending learning reminder.
  Future<void> cancelAll();

  /// Sets one reminder at the local time [at].
  Future<void> schedule(int id, DateTime at, String title, String body);
}

/// [ReminderNotifications] with flutter_local_notifications. Each reminder is
/// a one-off notification at an absolute moment (set in UTC, so no device
/// time-zone lookup is needed); they are set again often enough that a
/// daylight-saving change cannot drift them. Never throws.
class LocalReminderNotifications implements ReminderNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'learning_reminder',
      'Learning reminder',
      channelDescription: 'Reminds you to learn your words',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<bool> _init() => _ready ??= () async {
        try {
          tzdata.initializeTimeZones();
          await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
          );
          return true;
        } catch (e) {
          debugPrint('VOCAB: notifications unavailable ($e)');
          return false;
        }
      }();

  @override
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission() ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                    IOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, sound: true, badge: true) ??
            false;
      }
      return false;
    } catch (e) {
      debugPrint('VOCAB: notification permission failed ($e)');
      return false;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (e) {
      debugPrint('VOCAB: reminders not cancelled ($e)');
    }
  }

  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {
    if (!await _init()) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      // Exact when the phone allows it, else Android picks a moment close by.
      final exact = android == null ||
          (await android.canScheduleExactNotifications() ?? false);
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('VOCAB: reminder not set ($e)');
    }
  }
}
