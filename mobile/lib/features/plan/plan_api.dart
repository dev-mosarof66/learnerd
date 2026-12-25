import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../auth/auth_api.dart';
import '../level_check/level_check_api.dart';

/// One day of week 1, as the server wrote it.
@immutable
class PlanDay {
  const PlanDay({required this.dayIndex, required this.kind, required this.title, this.skill, required this.minutes, this.description});

  factory PlanDay.fromJson(Map<String, dynamic> j) => PlanDay(
    dayIndex: (j['dayIndex'] as num).toInt(),
    kind: j['kind'] as String,
    title: j['title'] as String,
    skill: j['skill'] as String?,
    minutes: (j['minutes'] as num).toInt(),
    description: j['description'] as String?,
  );

  final int dayIndex;

  /// "lesson", "check_in" or "weekly_test".
  final String kind;
  final String title;
  final String? skill;
  final int minutes;

  /// Why it is in the plan, e.g. `You wrote "I go yesterday": ...`.
  final String? description;
}

/// The 12-week forecast the server worked out with the plan.
@immutable
class PlanForecast {
  const PlanForecast({required this.withPractice, required this.withoutPractice});

  factory PlanForecast.fromJson(Map<String, dynamic> j) {
    List<double> nums(Object? v) => [for (final x in (v as List? ?? const [])) (x as num).toDouble()];
    return PlanForecast(withPractice: nums(j['withPractice']), withoutPractice: nums(j['withoutPractice']));
  }

  final List<double> withPractice;
  final List<double> withoutPractice;
}

/// A built plan: week 1 and the forecast.
@immutable
class BuiltPlan {
  const BuiltPlan({required this.id, required this.title, this.summary, required this.byAi, this.forecast, required this.days});

  factory BuiltPlan.fromJson(Map<String, dynamic> plan, List<dynamic> activities) {
    final forecast = plan['forecast'];
    return BuiltPlan(
      id: plan['id'] as String,
      title: (plan['title'] as String?) ?? 'Your first week',
      summary: plan['summary'] as String?,
      byAi: plan['source'] == 'ai',
      forecast: forecast is Map ? PlanForecast.fromJson(Map<String, dynamic>.from(forecast)) : null,
      days: [for (final a in activities) PlanDay.fromJson(Map<String, dynamic>.from(a as Map))],
    );
  }

  final String id;
  final String title;

  /// Sora's note to the learner; null for a starter plan.
  final String? summary;

  /// Written by Gemini from the learner's answers (false: the fixed starter plan).
  final bool byAi;
  final PlanForecast? forecast;
  final List<PlanDay> days;
}

/// Everything the plan is built from.
@immutable
class PlanRequest {
  const PlanRequest({
    required this.check,
    required this.name,
    required this.interests,
    required this.daysPerWeek,
    required this.minutesPerDay,
    this.reminder,
    this.referral,
    this.timezone,
    this.language = 'bn',
  });

  final CheckSession check;
  final String name;
  final Set<String> interests;
  final int daysPerWeek;
  final int minutesPerDay;
  final TimeOfDay? reminder;
  final String? referral;

  /// IANA zone, e.g. "Asia/Dhaka", so server-side times are the learner's.
  final String? timezone;

  /// The learner's own language code; the server only takes open ones.
  final String language;
}

/// Builds the first plan on the server, usually before sign-in.
abstract class PlanApi {
  /// Saves the level check and the answers to the learner (a guest, or an
  /// account that had no plan), then builds the plan and waits until it is ready.
  Future<BuiltPlan> build(AuthSession session, PlanRequest request);
}

/// 24-hour "HH:MM", as the API wants it.
String hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class HttpPlanApi implements PlanApi {
  HttpPlanApi(this._api, {this.pollEvery = const Duration(seconds: 1), this.giveUpAfter = const Duration(seconds: 90)});

  final ApiClient _api;
  final Duration pollEvery;

  /// The worker waits up to 30 s for Gemini and retries a failed build, so
  /// allow for a slow first try.
  final Duration giveUpAfter;

  Map<String, dynamic> _map(Object? d) => Map<String, dynamic>.from(d! as Map);

  @override
  Future<BuiltPlan> build(AuthSession session, PlanRequest r) async {
    final auth = session.headers;
    // The check was taken before there was an account: give it to the guest.
    // This also sets the mode's level and makes the mode active.
    await _api.post('/assessments/${r.check.id}/claim', headers: auth, body: {'token': r.check.token});
    final profile = {
      'explanationLanguage': r.language,
      'timezone': ?r.timezone,
      // A guest is created with the name; an account may not have one yet.
      if (!session.isGuest && r.name.isNotEmpty) 'displayName': r.name,
    };
    await _api.patch('/profile', headers: auth, body: profile);
    await _api.patch(
      '/profile/preferences',
      headers: auth,
      body: {
        'interests': r.interests.take(30).toList(),
        'daysPerWeek': r.daysPerWeek,
        'minutesPerDay': r.minutesPerDay,
        'reminderTime': r.reminder == null ? null : hhmm(r.reminder!),
        'remindersEnabled': r.reminder != null,
        if (r.referral != null) 'referralSource': r.referral,
      },
    );

    var plan = _map(await _api.post('/learning-plans/initial', headers: auth));
    final id = plan['id'] as String;
    final deadline = DateTime.now().add(giveUpAfter);
    while (plan['status'] == 'building') {
      if (DateTime.now().isAfter(deadline)) {
        throw const ApiException(0, 'timeout', 'Your plan is taking too long. Try again.');
      }
      await Future<void>.delayed(pollEvery);
      plan = _map(await _api.get('/learning-plans/$id', headers: auth));
    }
    if (plan['status'] == 'failed') {
      throw const ApiException(0, 'plan_failed', "Sora couldn't build your plan. Try again.");
    }

    return BuiltPlan.fromJson(plan, await _api.get('/learning-plans/$id/activities', headers: auth) as List);
  }
}

final planApiProvider = Provider<PlanApi>((ref) => HttpPlanApi(ref.watch(apiClientProvider)));

/// Where the build is.
sealed class PlanBuild {
  const PlanBuild();
}

class PlanIdle extends PlanBuild {
  const PlanIdle();
}

class PlanBuilding extends PlanBuild {
  const PlanBuilding();
}

class PlanReady extends PlanBuild {
  const PlanReady(this.plan);

  final BuiltPlan plan;
}

class PlanFailed extends PlanBuild {
  const PlanFailed(this.message);

  final String message;
}

/// The learner's plan once built (null before), for the plan screens.
BuiltPlan? builtPlan(PlanBuild s) => s is PlanReady ? s.plan : null;
