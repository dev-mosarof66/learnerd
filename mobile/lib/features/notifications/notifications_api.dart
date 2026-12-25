import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../auth/auth_api.dart';

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    type: j['type'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    read: j['read'] as bool,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );

  final String id;

  /// "welcome", "plan_ready" or "daily_reminder"; newer servers may add more.
  final String type;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  AppNotification asRead() => AppNotification(id: id, type: type, title: title, body: body, read: true, createdAt: createdAt);
}

@immutable
class Inbox {
  const Inbox({this.items = const [], this.unread = 0});

  /// Newest first.
  final List<AppNotification> items;
  final int unread;
}

abstract class NotificationsApi {
  Future<Inbox> load(AuthSession session);

  Future<void> markRead(AuthSession session, String id);
  Future<void> delete(AuthSession session, String id);

  /// Sends push to this phone. True when the server has push turned on.
  Future<bool> registerDevice(AuthSession session, String token);
  Future<void> removeDevice(AuthSession session, String token);

  /// TODO(remove): asks for a test entry. True when it is also on its way to a phone.
  Future<bool> sendTest(AuthSession session);
}

class HttpNotificationsApi implements NotificationsApi {
  HttpNotificationsApi(this._api);

  final ApiClient _api;

  @override
  Future<Inbox> load(AuthSession session) async {
    final d = await _api.get('/notifications', headers: session.headers) as Map;
    return Inbox(
      items: [for (final n in d['items'] as List) AppNotification.fromJson(Map<String, dynamic>.from(n as Map))],
      unread: (d['unread'] as num).toInt(),
    );
  }

  @override
  Future<void> markRead(AuthSession session, String id) => _api.post('/notifications/$id/read', headers: session.headers);

  @override
  Future<void> delete(AuthSession session, String id) => _api.delete('/notifications/$id', headers: session.headers);

  @override
  Future<bool> registerDevice(AuthSession session, String token) async {
    final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    final d = await _api.post('/notifications/devices', headers: session.headers, body: {'token': token, 'platform': platform}) as Map;
    return d['pushEnabled'] == true;
  }

  @override
  Future<void> removeDevice(AuthSession session, String token) =>
      _api.post('/notifications/devices/remove', headers: session.headers, body: {'token': token});

  @override
  Future<bool> sendTest(AuthSession session) async =>
      (await _api.post('/notifications/test', headers: session.headers) as Map)['pushed'] == true;
}

final notificationsApiProvider = Provider<NotificationsApi>((ref) => HttpNotificationsApi(ref.watch(apiClientProvider)));
