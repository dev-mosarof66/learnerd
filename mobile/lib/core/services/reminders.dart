import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'local_notifications.dart';

/// What turning reminders on came to.
enum ReminderResult {
  /// A daily notification is scheduled.
  scheduled,

  /// The learner said no to notifications (or turned them off in Settings).
  denied,

  /// This device can't show them (tests, unsupported platforms).
  unsupported,
}

/// The daily practice reminder, as a notification scheduled on the device.
/// It fires at the same local time every day, works offline and survives
/// reboots. Server push (FCM) can replace it once there's a Firebase project.
abstract class Reminders {
  /// Asks for notification permission if needed, then schedules the daily
  /// reminder at [time], replacing any earlier one.
  Future<ReminderResult> enable(TimeOfDay time, {required String title, required String body});

  /// Cancels the daily reminder.
  Future<void> disable();

  /// Opens the system notification settings for the app.
  Future<void> openSettings();

  /// The device's IANA time zone, e.g. "Asia/Dhaka", or null if unknown.
  Future<String?> timezone();
}

/// The next time the clock shows [time] in [location], from [now].
@visibleForTesting
tz.TZDateTime nextAt(TimeOfDay time, tz.Location location, tz.TZDateTime now) {
  var at = tz.TZDateTime(location, now.year, now.month, now.day, time.hour, time.minute);
  if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
  return at;
}

class LocalReminders implements Reminders {
  static const _id = 1;
  static const _channel = AndroidNotificationDetails(
    'daily_reminder',
    'Practice reminders',
    channelDescription: "Sora's daily nudge to do your lesson",
    importance: Importance.high,
    priority: Priority.high,
    color: notificationColor,
  );

  final _plugin = localNotifications;
  Future<void>? _ready;

  bool get _supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Time zones and the plugin, once.
  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    final zone = await timezone();
    try {
      tz.setLocalLocation(tz.getLocation(zone ?? 'UTC'));
    } on Exception {
      tz.setLocalLocation(tz.UTC);
    }
    await initLocalNotifications();
  }();

  Future<bool> _askPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, sound: true, badge: true) ?? false;
    }
    final android = _android;
    if (android == null) return false;
    // Shows the prompt on Android 13+; earlier versions answer at once.
    return await android.requestNotificationsPermission() ?? await android.areNotificationsEnabled() ?? false;
  }

  @override
  Future<ReminderResult> enable(TimeOfDay time, {required String title, required String body}) async {
    if (!_supported) return ReminderResult.unsupported;
    await _init();
    if (!await _askPermission()) {
      await disable();
      return ReminderResult.denied;
    }
    // On time when Android allows exact alarms; otherwise it may come a few minutes late.
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.cancel(id: _id);
    await _plugin.zonedSchedule(
      id: _id,
      title: title,
      body: body,
      scheduledDate: nextAt(time, tz.local, tz.TZDateTime.now(tz.local)),
      notificationDetails: const NotificationDetails(android: _channel, iOS: DarwinNotificationDetails()),
      androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return ReminderResult.scheduled;
  }

  @override
  Future<void> disable() async {
    if (!_supported) return;
    await _init();
    await _plugin.cancel(id: _id);
  }

  @override
  Future<void> openSettings() async {
    if (!_supported) return;
    await _init();
    await _android?.openAppNotificationSettings();
  }

  @override
  Future<String?> timezone() async {
    if (!_supported) return null;
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } on Exception {
      return null;
    }
  }
}

final remindersProvider = Provider<Reminders>((ref) => LocalReminders());
