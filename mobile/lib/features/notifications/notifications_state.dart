import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/services/push.dart';
import '../../core/services/reminders.dart';
import '../../state/auth_session.dart';
import 'notifications_api.dart';

export 'notifications_api.dart' show AppNotification, Inbox;

/// The learner's inbox. Loads again when a push arrives or the app comes
/// back to the front.
class InboxNotifier extends AsyncNotifier<Inbox> {
  @override
  Future<Inbox> build() async {
    if (ref.watch(accountIdProvider) == null) return const Inbox();
    final received = ref.read(pushProvider).received.listen((_) => ref.invalidateSelf());
    final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(() {
      received.cancel();
      lifecycle.dispose();
    });
    final api = ref.read(notificationsApiProvider);
    return ref.read(authSessionProvider.notifier).run(api.load);
  }

  /// Marks one entry read. Throws [ApiException], with the list put back.
  Future<void> markRead(String id) =>
      _change(id, (items) => [for (final n in items) n.id == id ? n.asRead() : n], (api, session) => api.markRead(session, id));

  /// Deletes one entry. Throws [ApiException], with the list put back.
  Future<void> delete(String id) => _change(
    id,
    (items) => [
      for (final n in items)
        if (n.id != id) n,
    ],
    (api, session) => api.delete(session, id),
  );

  /// Shows the change at once, then tells the server.
  Future<void> _change(
    String id,
    List<AppNotification> Function(List<AppNotification>) edit,
    Future<void> Function(NotificationsApi, AuthSession) send,
  ) async {
    final inbox = state.value;
    if (inbox == null) return;
    // The server counts entries beyond the ones listed here, so adjust its number.
    final wasUnread = inbox.items.any((n) => n.id == id && !n.read);
    state = AsyncData(Inbox(items: edit(inbox.items), unread: wasUnread ? inbox.unread - 1 : inbox.unread));
    final api = ref.read(notificationsApiProvider);
    try {
      await ref.read(authSessionProvider.notifier).run((s) => send(api, s));
    } on ApiException {
      if (ref.mounted) state = AsyncData(inbox);
      rethrow;
    }
  }
}

final inboxProvider = AsyncNotifierProvider<InboxNotifier, Inbox>(InboxNotifier.new, retry: (_, _) => null);

/// Keeps this phone registered for push while someone is signed in.
class PushSync extends Notifier<void> {
  String? _token;

  @override
  void build() {
    if (ref.watch(accountIdProvider) == null) return;
    final changes = ref.read(pushProvider).tokenChanges.listen(_register);
    ref.onDispose(changes.cancel);
    unawaited(sync());
  }

  /// Registers this phone. Once the server sends the daily reminder here,
  /// the app's own copy goes, so it doesn't show twice.
  Future<void> sync() async {
    final token = await ref.read(pushProvider).token();
    if (token != null && ref.mounted) await _register(token);
  }

  Future<void> _register(String token) async {
    final api = ref.read(notificationsApiProvider);
    try {
      final serverSends = await ref.read(authSessionProvider.notifier).run((s) => api.registerDevice(s, token));
      _token = token;
      if (serverSends && ref.mounted) await ref.read(remindersProvider).disable();
    } on ApiException {
      // The phone's own reminder stays; the next launch tries again.
    }
  }

  /// Before logging out: the next learner on this phone must not get these.
  Future<void> stop() async {
    final token = _token;
    if (token == null) return;
    _token = null;
    final api = ref.read(notificationsApiProvider);
    final push = ref.read(pushProvider);
    try {
      await ref.read(authSessionProvider.notifier).run((s) => api.removeDevice(s, token)).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Offline: forgetting the token below stops push anyway.
    }
    unawaited(push.forget().then((_) {}, onError: (_) {}));
  }
}

final pushSyncProvider = NotifierProvider<PushSync, void>(PushSync.new);

/// Fires when the learner opens the app from a push.
final pushOpenedProvider = StreamProvider<DateTime>((ref) => ref.watch(pushProvider).opened.map((_) => DateTime.now()));

/// True when push works in this build but the learner hasn't allowed it.
final pushBlockedProvider = FutureProvider.autoDispose<bool>((ref) async {
  final push = ref.watch(pushProvider);
  return push.configured && !await push.allowed();
}, retry: (_, _) => null);
