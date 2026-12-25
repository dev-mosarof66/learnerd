import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

/// The learner's tokens: a guest's (made when the first plan is built) or a
/// signed-in account's. Sign-in sends a guest's [accessToken] as its
/// `guestToken`, so the server moves the level check and plan into the account.
@immutable
class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.isGuest, this.userId, this.expiresAt});

  /// From the server's token response.
  factory AuthSession.fromJson(Map<String, dynamic> j) {
    final user = j['user'] as Map?;
    final seconds = j['expiresIn'] as num?;
    return AuthSession(
      accessToken: j['accessToken'] as String,
      refreshToken: j['refreshToken'] as String,
      isGuest: user?['status'] == 'guest',
      userId: user?['id'] as String?,
      expiresAt: seconds == null ? null : DateTime.now().add(Duration(seconds: seconds.toInt())),
    );
  }

  /// From the copy kept on the device.
  factory AuthSession.fromStored(Map<String, dynamic> j) => AuthSession(
    accessToken: j['accessToken'] as String,
    refreshToken: j['refreshToken'] as String,
    isGuest: j['isGuest'] as bool,
    userId: j['userId'] as String?,
    expiresAt: DateTime.tryParse(j['expiresAt'] as String? ?? ''),
  );

  final String accessToken;
  final String refreshToken;
  final bool isGuest;
  final String? userId;

  /// When [accessToken] stops working, by this device's clock.
  final DateTime? expiresAt;

  Map<String, String> get headers => {'authorization': 'Bearer $accessToken'};

  Map<String, dynamic> toStored() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'isGuest': isGuest,
    'userId': userId,
    'expiresAt': expiresAt?.toIso8601String(),
  };
}

/// How the learner signs in, for Settings.
@immutable
class LinkedLogins {
  const LinkedLogins({this.phone, this.providers = const []});

  /// International format, or null without a phone sign-in.
  final String? phone;

  /// "google", "apple" or "phone".
  final List<String> providers;
}

abstract class AuthApi {
  Future<AuthSession> startGuest({String? name});

  /// Swaps the refresh token for a new pair. Each token works only once.
  Future<AuthSession> refresh(String refreshToken);

  /// Texts a code to [phone] (e.g. "+8801712345678"). Returns the wait before another can be sent.
  Future<Duration> startPhone(String phone);

  Future<AuthSession> verifyPhone(String phone, String code, {String? guestToken});
  Future<void> logout(String refreshToken);
  Future<LinkedLogins> logins(AuthSession session);
}

class HttpAuthApi implements AuthApi {
  HttpAuthApi(this._api);

  final ApiClient _api;

  Future<AuthSession> _tokens(String path, Map<String, Object> body) async =>
      AuthSession.fromJson(Map<String, dynamic>.from(await _api.post(path, body: body) as Map));

  @override
  Future<AuthSession> startGuest({String? name}) =>
      _tokens('/auth/guest', {if (name != null && name.trim().isNotEmpty) 'displayName': name.trim()});

  @override
  Future<AuthSession> refresh(String refreshToken) => _tokens('/auth/refresh', {'refreshToken': refreshToken});

  @override
  Future<Duration> startPhone(String phone) async {
    final d = await _api.post('/auth/phone/start', body: {'phone': phone}) as Map;
    return Duration(seconds: (d['resendIn'] as num).toInt());
  }

  @override
  Future<AuthSession> verifyPhone(String phone, String code, {String? guestToken}) =>
      _tokens('/auth/phone/verify', {'phone': phone, 'code': code, 'guestToken': ?guestToken});

  @override
  Future<void> logout(String refreshToken) => _api.post('/auth/logout', body: {'refreshToken': refreshToken});

  @override
  Future<LinkedLogins> logins(AuthSession session) async {
    final accounts = (await _api.get('/auth/me', headers: session.headers) as Map)['accounts'] as List;
    String? phone;
    for (final a in accounts) {
      phone ??= (a as Map)['phone'] as String?;
    }
    return LinkedLogins(phone: phone, providers: [for (final a in accounts) (a as Map)['provider'] as String]);
  }
}

final authApiProvider = Provider<AuthApi>((ref) => HttpAuthApi(ref.watch(apiClientProvider)));
