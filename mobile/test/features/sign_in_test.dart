import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/core/widgets/widgets.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/home/home_api.dart';
import 'package:learnerd/features/home/home_state.dart';
import 'package:learnerd/features/notifications/notifications_api.dart';
import 'package:learnerd/features/plan/plan_state.dart';
import 'package:learnerd/state/auth_session.dart';
import 'package:learnerd/state/session.dart';

import '../support/fake_auth.dart';
import '../support/fake_notifications.dart';
import '../support/fake_plan_api.dart';

void main() {
  late FakeAuthApi auth;
  late FakeHomeApi home;
  late FakeSessionStore store;

  setUp(() {
    auth = FakeAuthApi();
    home = FakeHomeApi();
    store = FakeSessionStore();
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        authApiProvider.overrideWithValue(auth),
        homeApiProvider.overrideWithValue(home),
        notificationsApiProvider.overrideWithValue(FakeNotificationsApi()),
        sessionStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  String saved(AuthSession s) => jsonEncode(s.toStored());
  AuthSession expired({bool guest = false}) => AuthSession(
    accessToken: 'old',
    refreshToken: guest ? 'guest-refresh' : 'account-refresh',
    isGuest: guest,
    userId: guest ? 'g1' : 'u1',
    expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
  );

  group('session', () {
    test('survives a restart', () async {
      await container().read(authSessionProvider.notifier).signInWithPhone('+8801712345678', '123456');
      final s = await container().read(authSessionProvider.notifier).restore();
      expect((s!.accessToken, s.isGuest, s.userId), ('account-access', false, 'u1'));
    });

    test('an unreadable copy starts signed out', () async {
      store.value = 'not json';
      expect(await container().read(authSessionProvider.notifier).restore(), isNull);
    });

    test('calls that expire together share one refresh', () async {
      store.value = saved(expired());
      final n = container().read(authSessionProvider.notifier);
      await n.restore();
      final used = await Future.wait([for (var i = 0; i < 3; i++) n.run((s) async => s.accessToken)]);
      expect(auth.refreshed, ['account-refresh']);
      expect(used.toSet(), hasLength(1));
      expect(store.value, contains('account-refresh-r1'));
    });

    test('a rejected refresh signs out; being offline does not', () async {
      store.value = saved(expired());
      final c = container();
      final n = c.read(authSessionProvider.notifier);
      await n.restore();

      auth.refreshError = const ApiException(0, 'offline', 'Offline.');
      await expectLater(n.run((s) async => 1), throwsA(isA<ApiException>()));
      expect(c.read(authSessionProvider), isNotNull);

      auth.refreshError = const ApiException(401, 'unauthorized', 'Revoked.');
      await expectLater(n.run((s) async => 1), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'session_ended')));
      expect(c.read(authSessionProvider), isNull);
      expect(store.value, isNull);
    });

    test('sign-in refreshes an expired guest first, so its plan moves over', () async {
      store.value = saved(expired(guest: true));
      final n = container().read(authSessionProvider.notifier);
      await n.restore();
      await n.signInWithPhone('+8801712345678', '123456');
      expect(auth.guestTokens, ['guest-refresh-access-r1']);
    });

    test('logging out clears the device and tells the server', () async {
      final c = container();
      final n = c.read(authSessionProvider.notifier);
      await n.signInWithPhone('+8801712345678', '123456');
      await n.signOut();
      expect(c.read(authSessionProvider), isNull);
      expect(store.value, isNull);
      expect(auth.loggedOut, ['account-refresh']);
    });
  });

  group('home', () {
    test('loads after sign-in, confirms the plan just built and fills the learner', () async {
      final c = container();
      expect(await c.read(homeProvider.future), isNull);
      c.read(planBuildProvider.notifier).restore(FakePlanApi.plan);
      await c.read(authSessionProvider.notifier).signInWithPhone('+8801712345678', '123456');
      await c.read(homeProvider.future);
      expect(home.confirmed, ['fake-plan']);
      final l = c.read(learnerProvider);
      expect((l.name, l.level, l.xp, l.streak), ('Rafi', 'B2', 0, 0));
      expect(c.read(onboardingProvider).minutesPerDay, 20);
    });

    test('HttpHomeApi confirms a ready plan and reads week 1', () async {
      final calls = <String>[];
      http.Response data(Object? d) => http.Response(jsonEncode({'data': d}), 200, headers: {'content-type': 'application/json'});
      final api = HttpHomeApi(
        ApiClient(
          client: MockClient((req) async {
            final path = req.url.path.replaceFirst('/api/v1', '');
            calls.add('${req.method} $path');
            return switch (path) {
              '/profile' => data({'displayName': null}),
              '/profile/mode' => data({'mode': 'professional', 'levelLabel': 'A2', 'levelScore': 31}),
              '/profile/preferences' => data({
                'interests': ['Music'],
                'daysPerWeek': 3,
                'minutesPerDay': 10,
                'reminderTime': '07:30:00',
                'remindersEnabled': true,
              }),
              '/learning-plans/current' => data({'id': 'p1', 'status': 'ready', 'title': 'T'}),
              '/learning-plans/p1/confirm' => data({'id': 'p1', 'status': 'active', 'title': 'T'}),
              _ => data([
                {'dayIndex': 0, 'kind': 'lesson', 'title': 'One', 'skill': 'Grammar', 'minutes': 10, 'description': null},
              ]),
            };
          }),
        ),
      );
      final d = await api.load(fakeAccount);
      expect(calls, contains('POST /learning-plans/p1/confirm'));
      expect((d.name, d.levelLabel, d.planStatus, d.plan!.days.single.title), ('', 'A2', 'active', 'One'));
      expect(d.reminder, const TimeOfDay(hour: 7, minute: 30));
    });
  });

  group('screens', () {
    Future<ProviderContainer> open(WidgetTester tester, String route) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final c = container();
      appRouter.go(route);
      await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const LearnerdApp()));
      await tester.pump(const Duration(milliseconds: 100));
      return c;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String here() => appRouter.routerDelegate.currentConfiguration.last.matchedLocation;

    testWidgets('phone: a wrong code stays, the right one signs in', (tester) async {
      final c = await open(tester, Routes.phone);
      await tester.enterText(find.byType(TextField), '01712345678');
      await tester.pump();
      await tester.tap(find.text('Send code'));
      await settle(tester);
      expect(auth.phones, ['+8801712345678']);
      expect(here(), Routes.otp);

      await tester.enterText(find.byType(TextField), '000000');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await settle(tester);
      expect(here(), Routes.otp);
      expect(find.text('That code is not right.'), findsOneWidget);
      expect(c.read(authSessionProvider), isNull);
      // Let the error leave: it covers the button.
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.tap(find.text('Verify'));
      await settle(tester);
      expect(here(), Routes.paywall);
      expect(c.read(accountIdProvider), 'u1');
    });

    testWidgets('Google and Apple are upcoming and do nothing', (tester) async {
      await open(tester, Routes.signIn);
      expect(find.text('Upcoming'), findsNWidgets(2));
      for (final label in ['Continue with Google', 'Continue with Apple']) {
        await tester.tap(find.text(label));
        await settle(tester);
        expect(here(), Routes.signIn);
      }
    });

    testWidgets('splash opens Home with the saved plan', (tester) async {
      store.value = saved(fakeAccount);
      await open(tester, Routes.splash);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(here(), Routes.home);
      expect(find.text('Rafi'), findsOneWidget);
      expect(find.text('Past simple for status updates'), findsOneWidget);
    });

    testWidgets('splash brings a guest back to the plan they had not saved', (tester) async {
      store.value = saved(
        AuthSession(accessToken: 'g', refreshToken: 'guest-r', isGuest: true, userId: 'g1', expiresAt: fakeAccount.expiresAt),
      );
      await open(tester, Routes.splash);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(here(), Routes.forecast);
      expect(find.text('Save my plan'), findsOneWidget);
    });

    testWidgets('Home shows an error with a retry', (tester) async {
      home.error = const ApiException(0, 'offline', "Can't reach LearNerd.");
      store.value = saved(fakeAccount);
      await open(tester, Routes.splash);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(find.text("Can't reach LearNerd."), findsOneWidget);
      home.error = null;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Rafi'), findsOneWidget);
    });

    testWidgets('an account without a plan is sent to the level check', (tester) async {
      home.data = const HomeData();
      store.value = saved(fakeAccount);
      await open(tester, Routes.splash);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(find.text("You don't have a plan yet"), findsOneWidget);
    });
  });
}
