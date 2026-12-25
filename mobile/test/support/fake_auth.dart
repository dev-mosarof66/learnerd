import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/home/home_api.dart';
import 'package:flutter/material.dart';
import 'package:learnerd/core/theme/app_colors.dart';

import 'fake_plan_api.dart';

/// A signed-in learner for tests and screenshots.
final fakeAccount = AuthSession(
  accessToken: 'account-access',
  refreshToken: 'account-refresh',
  isGuest: false,
  userId: 'u1',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
);

class FakeSessionStore implements SessionStore {
  FakeSessionStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;

  @override
  Future<void> clear() async => value = null;
}

/// Accepts the code 123456, and records what it was sent.
class FakeAuthApi implements AuthApi {
  var guests = 0;
  final refreshed = <String>[];
  final phones = <String>[];
  final guestTokens = <String?>[];
  final loggedOut = <String>[];

  /// Thrown by every refresh while set.
  ApiException? refreshError;

  @override
  Future<AuthSession> startGuest({String? name}) async {
    guests++;
    return AuthSession(accessToken: 'guest-access-$guests', refreshToken: 'guest-refresh-$guests', isGuest: true, userId: 'g$guests');
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    refreshed.add(refreshToken);
    await Future<void>.delayed(Duration.zero);
    if (refreshError case final e?) throw e;
    final guest = refreshToken.startsWith('guest');
    return AuthSession(
      accessToken: '$refreshToken-access-r${refreshed.length}',
      refreshToken: '$refreshToken-r${refreshed.length}',
      isGuest: guest,
      userId: guest ? 'g1' : 'u1',
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
  }

  @override
  Future<Duration> startPhone(String phone) async {
    phones.add(phone);
    return const Duration(seconds: 30);
  }

  @override
  Future<AuthSession> verifyPhone(String phone, String code, {String? guestToken}) async {
    if (code != '123456') throw const ApiException(400, 'code_invalid', 'That code is not right.');
    guestTokens.add(guestToken);
    return fakeAccount;
  }

  @override
  Future<void> logout(String refreshToken) async => loggedOut.add(refreshToken);

  @override
  Future<LinkedLogins> logins(AuthSession session) async => const LinkedLogins(phone: '+8801712345678', providers: ['phone']);
}

class FakeHomeApi implements HomeApi {
  HomeData data = const HomeData(
    name: 'Rafi',
    mode: LearningMode.professional,
    levelLabel: 'B2',
    levelScore: 62,
    minutesPerDay: 20,
    planStatus: 'active',
    plan: FakePlanApi.plan,
  );
  ApiException? error;
  final confirmed = <String?>[];

  @override
  Future<HomeData> load(AuthSession session, {String? confirmPlanId}) async {
    confirmed.add(confirmPlanId);
    if (error case final e?) throw e;
    return data;
  }

  final savedNames = <String>[];

  @override
  Future<void> saveName(AuthSession session, String name) async {
    if (error case final e?) throw e;
    savedNames.add(name);
  }

  @override
  Future<void> saveReminder(AuthSession session, TimeOfDay? time) async {}
}
