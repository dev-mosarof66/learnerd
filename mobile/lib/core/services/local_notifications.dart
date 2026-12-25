import 'dart:async';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The plugin is shared by the daily reminder and by pushes that arrive while
/// the app is open, and keeps only one tap handler, so it is set up once here.
final localNotifications = FlutterLocalNotificationsPlugin();

/// Behind the small icon. The same as notification_icon in Android's colors.xml.
const notificationColor = Color(0xFF16265C);

/// Marks a notification that stands in for a push.
const pushPayload = 'push';

final _opened = StreamController<void>.broadcast();

/// The learner tapped a notification sent with [pushPayload].
Stream<void> get localPushOpened => _opened.stream;

Future<void>? _ready;

Future<void> initLocalNotifications() => _ready ??= localNotifications.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('ic_stat_sora'),
    // Ask when the learner turns reminders on, not at launch.
    iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
  ),
  onDidReceiveNotificationResponse: (r) {
    if (r.payload == pushPayload) _opened.add(null);
  },
);
