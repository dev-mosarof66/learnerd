import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/core/services/push.dart';
import 'package:learnerd/core/services/reminders.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/core/widgets/widgets.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/home/home_api.dart';
import 'package:learnerd/features/notifications/notifications_api.dart';
import 'package:learnerd/features/notifications/notifications_screen.dart';
import 'package:learnerd/features/notifications/notifications_state.dart';
import 'package:learnerd/state/auth_session.dart';

import '../support/fake_auth.dart';
import '../support/fake_notifications.dart';
import '../support/fake_reminders.dart';

void main() {
  late FakeNotificationsApi api;
  late FakePush push;
  late FakeReminders reminders;

  setUp(() {
    api = FakeNotificationsApi();
    push = FakePush();
    reminders = FakeReminders();
  });

  Future<ProviderContainer> signedIn() async {
    final c = ProviderContainer(
      overrides: [
        authApiProvider.overrideWithValue(FakeAuthApi()),
        homeApiProvider.overrideWithValue(FakeHomeApi()),
        sessionStoreProvider.overrideWithValue(FakeSessionStore(jsonEncode(fakeAccount.toStored()))),
        notificationsApiProvider.overrideWithValue(api),
        pushProvider.overrideWithValue(push),
        remindersProvider.overrideWithValue(reminders),
      ],
    );
    addTearDown(c.dispose);
    await c.read(authSessionProvider.notifier).restore();
    return c;
  }

  test('timeAgo counts calendar days', () {
    final now = DateTime(2026, 12, 25, 9);
    expect(timeAgo(DateTime(2026, 12, 25, 8, 59, 30), now), 'Just now');
    expect(timeAgo(DateTime(2026, 12, 25, 8, 40), now), '20 min ago');
    expect(timeAgo(DateTime(2026, 12, 25, 2), now), '7 h ago');
    expect(timeAgo(DateTime(2026, 12, 24, 20), now), 'Yesterday');
    expect(timeAgo(DateTime(2026, 12, 21), now), '4 days ago');
    expect(timeAgo(DateTime(2026, 12, 2), now), '2 Dec');
  });

  group('push', () {
    test('registers the phone; the app then drops its own reminder', () async {
      push.address = 'device-token';
      final c = await signedIn();
      c.read(pushSyncProvider);
      await pumpEventQueue();
      expect(api.registered, ['device-token']);
      expect(reminders.disabled, 1);
    });

    test("keeps the phone's reminder when the server can't push", () async {
      push.address = 'device-token';
      api.serverPush = false;
      final c = await signedIn();
      c.read(pushSyncProvider);
      await pumpEventQueue();
      expect(api.registered, hasLength(1));
      expect(reminders.disabled, 0);
    });

    test('does nothing in a build without Firebase', () async {
      final c = await signedIn();
      c.read(pushSyncProvider);
      await pumpEventQueue();
      expect(api.registered, isEmpty);
      expect(reminders.disabled, 0);
    });

    test('logging out stops push to this phone', () async {
      push.address = 'device-token';
      final c = await signedIn();
      c.read(pushSyncProvider);
      await pumpEventQueue();
      await c.read(pushSyncProvider.notifier).stop();
      expect(api.removed, ['device-token']);
      expect(push.forgotten, 1);
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String here() => appRouter.routerDelegate.currentConfiguration.last.matchedLocation;

    Future<void> openHome(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final c = await signedIn();
      appRouter.go(Routes.home);
      await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const LearnerdApp()));
      await settle(tester);
    }

    testWidgets('the bell opens the inbox; tapping an entry reads it', (tester) async {
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications, 2 new'));
      await settle(tester);
      expect(here(), Routes.notifications);
      expect(find.text('Your new plan is ready'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(api.read, isEmpty);

      await tester.tap(find.textContaining('lesson is ready'));
      await settle(tester);
      expect(api.read, ['n3']);
      expect(here(), Routes.home);
      expect(find.bySemanticsLabel('Notifications, 1 new'), findsOneWidget);
    });

    testWidgets('swiping left shows mark as read and delete', (tester) async {
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications, 2 new'));
      await settle(tester);
      Future<void> swipe(String text) async {
        await tester.drag(find.text(text), const Offset(-200, 0));
        await settle(tester);
      }

      await swipe('Your new plan is ready');
      expect(find.byTooltip('Delete'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark as read'));
      await settle(tester);
      expect(api.read, ['n2']);
      expect(find.byTooltip('Delete'), findsNothing);

      // Already read, so only delete is left.
      await swipe('Your new plan is ready');
      expect(find.byTooltip('Mark as read'), findsNothing);
      // Another one opening closes the first.
      await swipe('Welcome to LearNerd!');
      expect(find.byTooltip('Delete'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete'));
      await settle(tester);
      expect(api.deleted, ['n1']);
      expect(find.text('Welcome to LearNerd!'), findsNothing);
      expect(here(), Routes.notifications);
    });

    testWidgets('an entry comes back when it could not be deleted', (tester) async {
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications, 2 new'));
      await settle(tester);
      await tester.drag(find.text('Your new plan is ready'), const Offset(-200, 0));
      await settle(tester);
      api.error = const ApiException(0, 'offline', "Can't reach LearNerd.");
      await tester.tap(find.byTooltip('Delete'));
      await tester.pump();
      api.error = null;
      await settle(tester);
      expect(find.text("Can't reach LearNerd."), findsOneWidget);
      expect(find.text('Your new plan is ready'), findsOneWidget);
    });

    testWidgets('a push that arrives while the app is open updates the badge', (tester) async {
      api.items = [];
      await openHome(tester);
      api.items = FakeNotificationsApi.sample();
      push.arrivals.add(null);
      await settle(tester);
      expect(find.bySemanticsLabel('Notifications, 2 new'), findsOneWidget);
    });

    testWidgets('tapping a push opens the inbox', (tester) async {
      await openHome(tester);
      push.taps.add(null);
      await settle(tester);
      expect(here(), Routes.notifications);
    });

    testWidgets('offers to turn notifications on when they are off', (tester) async {
      push
        ..address = 'device-token'
        ..isAllowed = false;
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications, 2 new'));
      await settle(tester);
      await tester.tap(find.text('Turn on'));
      await settle(tester);
      expect(push.asked, 1);
      expect(find.text('Turn on'), findsNothing);
    });

    testWidgets('empty state', (tester) async {
      api.items = [];
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await settle(tester);
      expect(find.text("You're all caught up"), findsOneWidget);
    });

    testWidgets('an error can be retried', (tester) async {
      api.error = const ApiException(0, 'offline', "Can't reach LearNerd.");
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await settle(tester);
      expect(find.text("Can't reach LearNerd."), findsOneWidget);
      api.error = null;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Your new plan is ready'), findsOneWidget);
    });

    testWidgets('the test button says the push is on its way', (tester) async {
      api.items = [];
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await settle(tester);
      await tester.tap(find.text('Send test notification'));
      await settle(tester);
      expect(api.tests, 1);
      expect(find.textContaining('On its way'), findsOneWidget);
    });

    testWidgets('without push the test entry shows in the list', (tester) async {
      api
        ..items = []
        ..serverPush = false;
      await openHome(tester);
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await settle(tester);
      await tester.tap(find.text('Send test notification'));
      await settle(tester);
      expect(find.text('Test notification'), findsOneWidget);
      expect(find.textContaining('Added to this list only'), findsOneWidget);
    });

    testWidgets('the reminder screen drops the onboarding steps when editing', (tester) async {
      await openHome(tester);
      appRouter.push('${Routes.reminder}?edit=1');
      await settle(tester);
      expect(find.text('Save reminder'), findsOneWidget);
      expect(find.text('Turn off reminders'), findsOneWidget);
      expect(find.textContaining('of 4'), findsNothing);
    });
  });
}
