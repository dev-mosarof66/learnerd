import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/core/services/reminders.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/core/theme/app_colors.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/level_check/level_check_api.dart';
import 'package:learnerd/features/level_check/level_check_state.dart';
import 'package:learnerd/features/plan/plan_api.dart';
import 'package:learnerd/features/plan/plan_state.dart';
import 'package:learnerd/features/plan/plan_summary.dart';
import 'package:learnerd/state/auth_session.dart';
import 'package:learnerd/state/session.dart';

import '../support/fake_auth.dart';
import '../support/fake_level_check_api.dart';
import '../support/fake_plan_api.dart';
import '../support/fake_reminders.dart';

http.Response _data(Object? data, [int status = 200]) =>
    http.Response(jsonEncode({'data': data}), status, headers: {'content-type': 'application/json'});

const _check = CheckSession('11111111-1111-1111-1111-111111111111', 'check-token-check-token');

const _request = PlanRequest(
  check: _check,
  name: 'Rafi',
  interests: {'Football', 'Technology'},
  daysPerWeek: 5,
  minutesPerDay: 15,
  reminder: TimeOfDay(hour: 8, minute: 5),
);

void main() {
  group('HttpPlanApi', () {
    test('claims the check, saves the answers, builds and waits for the plan', () async {
      final calls = <String>[];
      var polls = 0;
      final client = MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (!req.url.path.endsWith('/auth/guest')) expect(req.headers['authorization'], 'Bearer guest-access');
        switch ('${req.method} ${req.url.path}') {
          case 'POST /api/v1/auth/guest':
            expect(jsonDecode(req.body), {'displayName': 'Rafi'});
            return _data({
              'accessToken': 'guest-access',
              'refreshToken': 'guest-refresh',
              'user': {'id': 'g1', 'status': 'guest'},
            }, 201);
          case 'POST /api/v1/assessments/11111111-1111-1111-1111-111111111111/claim':
            expect(jsonDecode(req.body), {'token': 'check-token-check-token'});
            return _data({});
          case 'PATCH /api/v1/profile':
            expect(jsonDecode(req.body), {'explanationLanguage': 'bn'});
            return _data({});
          case 'PATCH /api/v1/profile/preferences':
            expect(jsonDecode(req.body), {
              'interests': ['Football', 'Technology'],
              'daysPerWeek': 5,
              'minutesPerDay': 15,
              'reminderTime': '08:05',
              'remindersEnabled': true,
            });
            return _data({});
          case 'POST /api/v1/learning-plans/initial':
            return _data({'id': 'p1', 'status': 'building'}, 202);
          case 'GET /api/v1/learning-plans/p1':
            polls++;
            return _data(
              polls < 2
                  ? {'id': 'p1', 'status': 'building'}
                  : {
                      'id': 'p1',
                      'status': 'ready',
                      'title': 'Past forms',
                      'summary': 'Hi Rafi!',
                      'source': 'ai',
                      'forecast': {
                        'withPractice': List.generate(13, (i) => 40.0 + i),
                        'withoutPractice': List.generate(13, (i) => 40.0 - i * 0.15),
                      },
                    },
            );
          case 'GET /api/v1/learning-plans/p1/activities':
            return _data([
              {
                'dayIndex': 0,
                'kind': 'lesson',
                'title': 'Past simple',
                'skill': 'Grammar',
                'minutes': 15,
                'description': 'You wrote "I go".',
              },
              {'dayIndex': 1, 'kind': 'weekly_test', 'title': 'Week 1 test', 'skill': 'All skills', 'minutes': 15, 'description': null},
            ]);
        }
        return _data(null, 404);
      });
      final http = ApiClient(client: client);
      final api = HttpPlanApi(http, pollEvery: Duration.zero);

      final guest = await HttpAuthApi(http).startGuest(name: ' Rafi ');
      expect(guest.isGuest, isTrue);
      final plan = await api.build(guest, _request);

      expect(calls, [
        'POST /api/v1/auth/guest',
        'POST /api/v1/assessments/11111111-1111-1111-1111-111111111111/claim',
        'PATCH /api/v1/profile',
        'PATCH /api/v1/profile/preferences',
        'POST /api/v1/learning-plans/initial',
        'GET /api/v1/learning-plans/p1',
        'GET /api/v1/learning-plans/p1',
        'GET /api/v1/learning-plans/p1/activities',
      ]);
      expect(plan.title, 'Past forms');
      expect(plan.summary, 'Hi Rafi!');
      expect(plan.byAi, isTrue);
      expect(plan.forecast!.withPractice, hasLength(13));
      expect(plan.days.first.description, 'You wrote "I go".');

      final items = planItems(plan);
      expect(items.first.detail, '15 min · Grammar');
      expect(items.first.note, 'You wrote "I go".');
      expect(items.last.tag, 'Builds week 2');
    });

    test('a failed build is an error the learner can retry', () async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/initial')) return _data({'id': 'p1', 'status': 'building'}, 202);
        if (req.url.path.endsWith('/p1')) return _data({'id': 'p1', 'status': 'failed'});
        return _data({});
      });
      final api = HttpPlanApi(ApiClient(client: client), pollEvery: Duration.zero);
      await expectLater(
        api.build(const AuthSession(accessToken: 'a', refreshToken: 'r', isGuest: true), _request),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'plan_failed')),
      );
    });
  });

  group('PlanBuildNotifier', () {
    late FakePlanApi plans;
    late FakeAuthApi auth;
    late ProviderContainer c;

    setUp(() async {
      plans = FakePlanApi();
      auth = FakeAuthApi();
      c = ProviderContainer(
        overrides: [
          planApiProvider.overrideWithValue(plans),
          authApiProvider.overrideWithValue(auth),
          sessionStoreProvider.overrideWithValue(FakeSessionStore()),
          levelCheckApiProvider.overrideWithValue(FakeLevelCheckApi()),
          remindersProvider.overrideWithValue(FakeReminders()),
        ],
      );
      addTearDown(c.dispose);
    });

    test('needs a level check first', () async {
      await c.read(planBuildProvider.notifier).start();
      expect(c.read(planBuildProvider), isA<PlanFailed>());
      expect(plans.requests, isEmpty);
    });

    test('builds from the onboarding answers as a guest', () async {
      c.read(onboardingProvider.notifier)
        ..setName('Rafi')
        ..toggleInterest('Football')
        ..setSchedule(days: 3, minutes: 20);
      await c.read(levelCheckProvider.notifier).startAsBeginner(LearningMode.professional);

      await c.read(planBuildProvider.notifier).start();

      expect(builtPlan(c.read(planBuildProvider)), same(FakePlanApi.plan));
      expect(c.read(authSessionProvider)!.accessToken, 'guest-access-1');
      final r = plans.requests.single;
      expect((r.name, r.daysPerWeek, r.minutesPerDay), ('Rafi', 3, 20));
      expect(r.interests, {'Football'});
      expect(r.timezone, 'Asia/Dhaka');
    });

    test('keeps the guest on retry and refreshes an expired token once', () async {
      await c.read(levelCheckProvider.notifier).startAsBeginner(LearningMode.professional);
      plans.failures.add(const ApiException(0, 'offline', "Can't reach LearNerd."));
      await c.read(planBuildProvider.notifier).start();
      expect((c.read(planBuildProvider) as PlanFailed).message, "Can't reach LearNerd.");

      plans.failures.add(const ApiException(401, 'unauthorized', 'expired'));
      await c.read(planBuildProvider.notifier).start();

      expect(c.read(planBuildProvider), isA<PlanReady>());
      expect(auth.guests, 1);
      expect(auth.refreshed, ['guest-refresh-1']);
      expect(c.read(authSessionProvider)!.accessToken, 'guest-refresh-1-access-r1');
    });
  });
}
