import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/services/session_store.dart';
import '../features/auth/auth_api.dart';

export '../features/auth/auth_api.dart' show AuthSession, LinkedLogins;

/// The current session, kept in secure storage. Null before the first plan
/// is built and after logging out.
class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => null;

  AuthApi get _api => ref.read(authApiProvider);
  SessionStore get _store => ref.read(sessionStoreProvider);

  /// Reads the saved session, once, at launch.
  Future<AuthSession?> restore() async {
    if (state != null) return state;
    try {
      final saved = await _store.read();
      if (saved != null && ref.mounted) state = AuthSession.fromStored(jsonDecode(saved) as Map<String, dynamic>);
    } catch (_) {
      // Unreadable (e.g. restored to a new phone without its key): start signed out.
    }
    return state;
  }

  Future<void> _saving = Future.value();

  Future<void> _set(AuthSession? s) {
    state = s;
    final store = _store;
    // One write at a time, so an older session can't land last.
    return _saving = _saving.then((_) async {
      try {
        await (s == null ? store.clear() : store.write(jsonEncode(s.toStored())));
      } catch (_) {
        // The session still works until the app closes.
      }
    });
  }

  Future<void> startGuest({String? name}) async => _set(await _api.startGuest(name: name));

  /// Signs in with the texted code, moving any guest's work into the account.
  Future<void> signInWithPhone(String phone, String code) async {
    final guestToken = await _guestToken();
    await _set(await _api.verifyPhone(phone, code, guestToken: guestToken));
  }

  /// A guest token the server will accept. Checked before the one-time code
  /// is used up, because an expired one fails the sign-in.
  Future<String?> _guestToken() async {
    final s = state;
    if (s == null || !s.isGuest) return null;
    if (!_expired(s, unknown: true)) return s.accessToken;
    try {
      return (await _refresh()).accessToken;
    } on ApiException catch (e) {
      if (e.status == 401) return null; // The guest is gone; still let them sign in.
      rethrow;
    }
  }

  static bool _expired(AuthSession s, {bool unknown = false}) {
    final at = s.expiresAt;
    return at == null ? unknown : DateTime.now().isAfter(at.subtract(const Duration(seconds: 60)));
  }

  Future<AuthSession>? _refreshing;

  /// Shared by calls that expire together: the server treats a second use of
  /// a refresh token as theft and ends the session.
  Future<AuthSession> _refresh() => _refreshing ??= () async {
    try {
      final next = await _api.refresh(state!.refreshToken);
      await _set(next);
      return next;
    } on ApiException catch (e) {
      if (e.status != 401 && e.status != 403) rethrow;
      await _set(null);
      throw const ApiException(401, 'session_ended', 'Your session has ended. Log in again.');
    } finally {
      _refreshing = null;
    }
  }();

  /// Makes a call as the learner, getting new tokens when they have expired.
  Future<T> run<T>(Future<T> Function(AuthSession s) call) async {
    var s = state;
    if (s == null) throw const ApiException(401, 'signed_out', 'Log in to carry on.');
    if (_expired(s)) s = await _refresh();
    try {
      return await call(s);
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
    }
    // Another call may have refreshed while this one was on its way.
    final now = state;
    return call(now != null && now.accessToken != s.accessToken ? now : await _refresh());
  }

  /// Logs out here at once; telling the server is best effort.
  Future<void> signOut() async {
    final s = state;
    await _set(null);
    if (s != null) unawaited(_api.logout(s.refreshToken).then((_) {}, onError: (_) {}));
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(AuthSessionNotifier.new);

/// The signed-in account's id; null for guests and signed-out learners.
final accountIdProvider = Provider<String?>((ref) {
  final s = ref.watch(authSessionProvider);
  return s == null || s.isGuest ? null : (s.userId ?? '');
});

/// Phone number and providers for Settings; null when signed out.
final linkedLoginsProvider = FutureProvider.autoDispose<LinkedLogins?>((ref) async {
  if (ref.watch(accountIdProvider) == null) return null;
  final api = ref.read(authApiProvider);
  return ref.read(authSessionProvider.notifier).run(api.logins);
}, retry: (_, _) => null);
