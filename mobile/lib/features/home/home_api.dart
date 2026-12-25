import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_api.dart';
import '../plan/plan_api.dart';

/// What the server knows about the learner: profile, level, answers and plan.
@immutable
class HomeData {
  const HomeData({
    this.name = '',
    this.mode,
    this.levelLabel,
    this.levelScore,
    this.interests = const {},
    this.daysPerWeek = 5,
    this.minutesPerDay = 15,
    this.reminder,
    this.planStatus,
    this.plan,
  });

  final String name;

  /// Null until a level check is saved to the account.
  final LearningMode? mode;
  final String? levelLabel;
  final int? levelScore;
  final Set<String> interests;
  final int daysPerWeek;
  final int minutesPerDay;
  final TimeOfDay? reminder;

  /// "building", "ready", "active" or "failed"; null without a plan.
  final String? planStatus;

  /// Week 1, once built.
  final BuiltPlan? plan;
}

abstract class HomeApi {
  /// [confirmPlanId] is a plan just built on this device: it becomes the
  /// active one, even if the account already had another.
  Future<HomeData> load(AuthSession session, {String? confirmPlanId});

  /// Saves a changed reminder to the account; null turns it off.
  Future<void> saveReminder(AuthSession session, TimeOfDay? time);

  /// Changes the learner's name.
  Future<void> saveName(AuthSession session, String name);
}

class HttpHomeApi implements HomeApi {
  HttpHomeApi(this._api);

  final ApiClient _api;

  static Map<String, dynamic> _map(Object? d) => Map<String, dynamic>.from(d! as Map);

  @override
  Future<HomeData> load(AuthSession session, {String? confirmPlanId}) async {
    final auth = session.headers;
    if (confirmPlanId != null) {
      try {
        await _api.post('/learning-plans/$confirmPlanId/confirm', headers: auth);
      } on ApiException catch (e) {
        // Replaced by a newer plan: show that one.
        if (e.status != 404 && e.status != 409) rethrow;
      }
    }
    final [profile, mode, prefs] = await Future.wait([
      _api.get('/profile', headers: auth),
      _api.get('/profile/mode', headers: auth),
      _api.get('/profile/preferences', headers: auth),
    ]);
    final p = _map(prefs);
    // The server has no current plan (404) before there is a mode.
    var plan = mode == null ? null : await _api.get('/learning-plans/current', headers: auth) as Map?;
    // A guest's plan is confirmed by signing in.
    if (plan?['status'] == 'ready' && !session.isGuest) {
      plan = await _api.post('/learning-plans/${plan!['id']}/confirm', headers: auth) as Map;
    }
    final status = plan?['status'] as String?;
    final built = status == 'ready' || status == 'active'
        ? BuiltPlan.fromJson(_map(plan), await _api.get('/learning-plans/${plan!['id']}/activities', headers: auth) as List)
        : null;
    return HomeData(
      name: (_map(profile)['displayName'] as String?) ?? '',
      mode: mode == null ? null : LearningMode.values.asNameMap()[(mode as Map)['mode']],
      levelLabel: (mode as Map?)?['levelLabel'] as String?,
      levelScore: (mode?['levelScore'] as num?)?.toInt(),
      interests: {...(p['interests'] as List).cast<String>()},
      daysPerWeek: (p['daysPerWeek'] as num).toInt(),
      minutesPerDay: (p['minutesPerDay'] as num).toInt(),
      reminder: p['remindersEnabled'] == true ? _time(p['reminderTime'] as String?) : null,
      planStatus: status,
      plan: built,
    );
  }

  @override
  Future<void> saveName(AuthSession session, String name) async {
    await _api.patch('/profile', headers: session.headers, body: {'displayName': name});
  }

  @override
  Future<void> saveReminder(AuthSession session, TimeOfDay? time) => _api.patch(
    '/notification-preferences',
    headers: session.headers,
    body: {'remindersEnabled': time != null, if (time != null) 'reminderTime': hhmm(time)},
  );

  /// "20:00" or "20:00:00".
  static TimeOfDay? _time(String? s) {
    final parts = s?.split(':');
    return parts == null || parts.length < 2 ? null : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}

final homeApiProvider = Provider<HomeApi>((ref) => HttpHomeApi(ref.watch(apiClientProvider)));
