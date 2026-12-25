import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/core/widgets/widgets.dart';
import 'package:learnerd/features/profile/achievements_carousel.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/home/home_api.dart';
import 'package:learnerd/features/notifications/notifications_api.dart';
import 'package:learnerd/state/auth_session.dart';
import 'package:learnerd/features/resources/resources_api.dart';
import 'package:learnerd/state/session.dart';

import '../support/fake_auth.dart';
import '../support/fake_notifications.dart';
import '../support/fake_resources_api.dart';

void main() {
  late ProviderContainer container;
  late FakeHomeApi home;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> start(WidgetTester tester, String route) async {
    tester.view.physicalSize = const Size(360 * 2, 640 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    home = FakeHomeApi();
    container = ProviderContainer(
      overrides: [
        authApiProvider.overrideWithValue(FakeAuthApi()),
        homeApiProvider.overrideWithValue(home),
        sessionStoreProvider.overrideWithValue(FakeSessionStore(jsonEncode(fakeAccount.toStored()))),
        notificationsApiProvider.overrideWithValue(FakeNotificationsApi()),
        resourcesApiProvider.overrideWithValue(FakeResourcesApi()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authSessionProvider.notifier).restore();
    appRouter.go(route);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LearnerdApp()));
    await settle(tester);
  }

  for (final tab in [Routes.path, Routes.resources, Routes.progress]) {
    testWidgets('$tab shows its title and no back button', (tester) async {
      await start(tester, tab);
      // The Resources tab is titled by what it holds, not by the learner.
      final name = tab == Routes.resources ? 'Your Library' : container.read(learnerProvider).name;
      expect(tester.widget<TabHeader>(find.byType(TabHeader)).name, name);
      expect(find.byTooltip('Back'), findsNothing);
    });
  }

  const nested = {
    Routes.notifications: 'Notifications',
    Routes.settings: 'Settings',
    Routes.weeklyReview: 'Weekly review',
    Routes.leagues: 'Leagues',
    Routes.quests: 'Quests',
    Routes.vocabulary: 'Vocabulary',
    Routes.phrases: 'Phrases',
    Routes.saved: 'Saved',
    Routes.mistakes: 'Review Mistakes',
    '${Routes.reminder}?edit=1': 'Daily reminder',
    '${Routes.language}?edit=1': 'Language',
    '${Routes.name}?edit=1': 'Edit profile',
  };
  for (final MapEntry(key: route, value: title) in nested.entries) {
    testWidgets('$route shows a back button and "$title"', (tester) async {
      await start(tester, Routes.profile);
      appRouter.push(route);
      await settle(tester);
      expect(find.descendant(of: find.byType(TopBar), matching: find.text(title)), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(appRouter.routerDelegate.currentConfiguration.last.matchedLocation, Routes.profile);
    });
  }

  testWidgets('Profile shows progress only, and app options are in Settings', (tester) async {
    await start(tester, Routes.profile);
    // Tall enough for the whole page, so nothing is left unbuilt.
    tester.view.physicalSize = const Size(360 * 2, 1500 * 2);
    await settle(tester);
    expect(tester.widget<TabHeader>(find.byType(TabHeader)).name, 'Profile');
    expect(find.byTooltip('Back'), findsNothing);
    expect(tester.widgetList<ListRow>(find.byType(ListRow)).map((r) => r.label), ['Leagues']);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      for (final t in ['Day streak', 'Weekly streak', 'Minutes this week', 'Skills', 'Achievements', 'Leagues']) top(t),
    ];
    expect(order, [...order]..sort());
    // The last badge starts off screen and is reached by swiping.
    expect(find.text('30-day streak').hitTestable(), findsNothing);
    await tester.drag(find.text('7-day streak'), const Offset(-1500, 0));
    await settle(tester);
    expect(find.text('30-day streak').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    for (final label in ['Edit profile', 'Your language', 'Daily reminder', 'Help & support']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('badges are locked until their streak is reached', (tester) async {
    Future<void> show(int streak) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AchievementsCarousel(streak: streak)),
      ),
    );
    await show(6);
    expect(find.bySemanticsLabel(RegExp(r', locked$')), findsNWidgets(6));
    await show(7);
    expect(find.bySemanticsLabel(RegExp(r', unlocked$')), findsOneWidget);
    expect(find.bySemanticsLabel('7-day streak, unlocked'), findsOneWidget);
  });

  testWidgets('saving the name returns to where it was opened', (tester) async {
    await start(tester, Routes.profile);
    await tester.tap(find.bySemanticsLabel('Edit profile'));
    await settle(tester);
    expect(find.text('Already have an account?'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Mina');
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.last.matchedLocation, Routes.profile);
    expect(home.savedNames, ['Mina']);
    expect(find.text('Mina'), findsOneWidget);
  });
}
