import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:learnerd/core/router/routes.dart';
import 'package:learnerd/core/services/reminders.dart';
import 'package:learnerd/core/theme/app_theme.dart';
import 'package:learnerd/features/customise/reminder_screen.dart';
import 'package:learnerd/state/session.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_reminders.dart';

void main() {
  group('nextAt', () {
    setUpAll(tzdata.initializeTimeZones);

    test('later today, or tomorrow once the time has passed, in local time', () {
      final dhaka = tz.getLocation('Asia/Dhaka');
      final morning = tz.TZDateTime(dhaka, 2026, 12, 25, 9, 0);
      expect(nextAt(const TimeOfDay(hour: 21, minute: 20), dhaka, morning), tz.TZDateTime(dhaka, 2026, 12, 25, 21, 20));
      expect(nextAt(const TimeOfDay(hour: 9, minute: 0), dhaka, morning), tz.TZDateTime(dhaka, 2026, 12, 26, 9, 0));
      expect(nextAt(const TimeOfDay(hour: 7, minute: 30), dhaka, morning), tz.TZDateTime(dhaka, 2026, 12, 26, 7, 30));
    });
  });

  group('Reminder screen', () {
    late FakeReminders reminders;
    late ProviderContainer container;

    Future<void> pump(WidgetTester tester) async {
      container = ProviderContainer(overrides: [remindersProvider.overrideWithValue(reminders)]);
      addTearDown(container.dispose);
      container.read(onboardingProvider.notifier)
        ..setName('Mosarof')
        ..setSchedule(minutes: 10);
      final router = GoRouter(
        initialLocation: Routes.reminder,
        routes: [
          GoRoute(path: Routes.reminder, builder: (_, _) => const ReminderScreen()),
          GoRoute(
            path: Routes.referral,
            builder: (_, _) => const Scaffold(body: Text('Referral')),
          ),
        ],
      );
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Turn on reminders schedules the notification the preview shows', (tester) async {
      reminders = FakeReminders();
      await pump(tester);
      await tester.tap(find.text('Turn on reminders'));
      await tester.pumpAndSettle();

      expect(reminders.scheduledAt, const TimeOfDay(hour: 20, minute: 0));
      expect(reminders.title, 'Mosarof, your 10-minute lesson is ready');
      expect(reminders.body, 'Keep your streak going. Sora saved you a spot.');
      expect(container.read(onboardingProvider).reminder, const TimeOfDay(hour: 20, minute: 0));
      expect(find.text('Referral'), findsOneWidget);
    });

    testWidgets('saying no to notifications leaves reminders off and points to Settings', (tester) async {
      reminders = FakeReminders(result: ReminderResult.denied);
      await pump(tester);
      await tester.tap(find.text('Turn on reminders'));
      await tester.pumpAndSettle();

      expect(container.read(onboardingProvider).reminder, isNull);
      expect(find.textContaining('Notifications are off'), findsOneWidget);
      await tester.tap(find.text('Settings'));
      expect(reminders.settingsOpened, 1);
    });

    testWidgets('Not now cancels any reminder', (tester) async {
      reminders = FakeReminders();
      await pump(tester);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(reminders.disabled, 1);
      expect(container.read(onboardingProvider).reminder, isNull);
    });
  });
}
