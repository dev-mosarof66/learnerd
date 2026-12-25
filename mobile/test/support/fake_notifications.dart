import 'dart:async';

import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/core/services/push.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/notifications/notifications_api.dart';

class FakePush implements Push {
  FakePush({this.address});

  /// Null: a build without Firebase settings.
  String? address;
  bool isAllowed = true;
  var asked = 0;
  var forgotten = 0;
  final arrivals = StreamController<void>.broadcast();
  final taps = StreamController<void>.broadcast();

  @override
  bool get configured => address != null;

  @override
  Future<String?> token() async => address;

  @override
  Stream<String> get tokenChanges => const Stream.empty();

  @override
  Future<bool> allowed() async => isAllowed;

  @override
  Future<bool> askPermission() async {
    asked++;
    return isAllowed = true;
  }

  @override
  Stream<void> get received => arrivals.stream;

  @override
  Stream<void> get opened => taps.stream;

  @override
  Future<void> forget() async => forgotten++;
}

class FakeNotificationsApi implements NotificationsApi {
  FakeNotificationsApi([List<AppNotification>? items]) : items = items ?? sample();

  List<AppNotification> items;
  bool serverPush = true;
  ApiException? error;
  final read = <String>[];
  final deleted = <String>[];
  final registered = <String>[];
  final removed = <String>[];

  static AppNotification entry(String id, String type, String title, String body, Duration age, {bool read = false}) =>
      AppNotification(id: id, type: type, title: title, body: body, read: read, createdAt: DateTime.now().subtract(age));

  static List<AppNotification> sample() => [
    entry('n3', 'daily_reminder', 'Rafi, your 15-minute lesson is ready', 'Sora saved you a spot.', const Duration(minutes: 5)),
    entry('n2', 'plan_ready', 'Your new plan is ready', 'This week: Past forms and polite emails', const Duration(days: 1, hours: 1)),
    entry(
      'n1',
      'welcome',
      'Welcome to LearNerd!',
      'Your account is ready. Plan updates and reminders from Sora will show up here.',
      const Duration(days: 3),
      read: true,
    ),
  ];

  @override
  Future<Inbox> load(AuthSession session) async {
    if (error case final e?) throw e;
    return Inbox(items: items, unread: items.where((n) => !n.read).length);
  }

  @override
  Future<void> markRead(AuthSession session, String id) async {
    if (error case final e?) throw e;
    read.add(id);
    items = [for (final n in items) n.id == id ? n.asRead() : n];
  }

  @override
  Future<void> delete(AuthSession session, String id) async {
    if (error case final e?) throw e;
    deleted.add(id);
    items = [
      for (final n in items)
        if (n.id != id) n,
    ];
  }

  @override
  Future<bool> registerDevice(AuthSession session, String token) async {
    registered.add(token);
    return serverPush;
  }

  @override
  Future<void> removeDevice(AuthSession session, String token) async => removed.add(token);

  var tests = 0;

  @override
  Future<bool> sendTest(AuthSession session) async {
    if (error case final e?) throw e;
    tests++;
    items = [entry('t$tests', 'daily_reminder', 'Test notification', 'It works!', Duration.zero), ...items];
    return serverPush;
  }
}
