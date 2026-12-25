import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_notifications.dart';

/// Push notifications from the server.
abstract class Push {
  /// False when this build has no Firebase settings.
  bool get configured;

  /// This phone's address for push, or null when push is off or unreachable.
  Future<String?> token();

  /// New addresses, when Firebase replaces the old one.
  Stream<String> get tokenChanges;

  /// Whether the learner lets the app show notifications.
  Future<bool> allowed();

  /// Shows the system prompt when it can still be shown; returns [allowed].
  Future<bool> askPermission();

  /// A push arrived while the app is open.
  Stream<void> get received;

  /// The learner opened the app from a push.
  Stream<void> get opened;

  /// Stops push to this phone.
  Future<void> forget();
}

/// Firebase Cloud Messaging. The settings are the public client values from
/// the Firebase console, given with --dart-define.
///
/// Uses device tokens, which Firebase has deprecated but still supports. The
/// newer installation IDs need a setting per platform and a server change.
class FirebasePush implements Push {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// The server sends to this channel; Android 8+ needs it to exist.
  static const _channel = AndroidNotificationChannel(
    'updates',
    'LearNerd updates',
    description: 'Reminders and plan updates from Sora',
    importance: Importance.high,
  );

  @override
  bool get configured =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) &&
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _senderId.isNotEmpty &&
      _projectId.isNotEmpty;

  Future<bool>? _ready;

  Future<bool> _init() => _ready ??= () async {
    if (!configured) return false;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(apiKey: _apiKey, appId: _appId, messagingSenderId: _senderId, projectId: _projectId),
      );
      await initLocalNotifications();
      await localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(
        _channel,
      );
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _fcm.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      } else {
        FirebaseMessaging.onMessage.listen(_show);
      }
      return true;
    } catch (_) {
      _ready = null; // Try again next time.
      return false;
    }
  }();

  /// Android doesn't show a push while the app is open, so the app does.
  Future<void> _show(RemoteMessage m) async {
    final n = m.notification;
    if (n == null) return;
    await localNotifications.show(
      // The tag tells entries apart; it is the one the system uses for pushes.
      id: 0,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          color: notificationColor,
          tag: n.android?.tag ?? m.messageId,
        ),
      ),
      payload: pushPayload,
    );
  }

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  Future<String?> token() async {
    if (!await _init()) return null;
    try {
      // ignore: deprecated_member_use
      return await _fcm.getToken();
    } catch (_) {
      return null; // No Google Play services, or offline.
    }
  }

  @override
  Stream<String> get tokenChanges async* {
    // ignore: deprecated_member_use
    if (await _init()) yield* _fcm.onTokenRefresh;
  }

  static bool _granted(NotificationSettings s) =>
      s.authorizationStatus == AuthorizationStatus.authorized || s.authorizationStatus == AuthorizationStatus.provisional;

  @override
  Future<bool> allowed() async => await _init() && _granted(await _fcm.getNotificationSettings());

  @override
  Future<bool> askPermission() async => await _init() && _granted(await _fcm.requestPermission());

  @override
  Stream<void> get received async* {
    if (await _init()) yield* FirebaseMessaging.onMessage;
  }

  @override
  Stream<void> get opened async* {
    if (!await _init()) return;
    if (await _fcm.getInitialMessage() case final first?) yield first;
    yield* Stream<void>.multi((c) {
      final subs = [FirebaseMessaging.onMessageOpenedApp.listen(c.add), localPushOpened.listen(c.add)];
      c.onCancel = () => Future.wait([for (final s in subs) s.cancel()]);
    });
  }

  @override
  Future<void> forget() async {
    // ignore: deprecated_member_use
    if (await _init()) await _fcm.deleteToken();
  }
}

final pushProvider = Provider<Push>((ref) => FirebasePush());
