// Renders app routes to PNGs at phone size (390x844) for checking screens
// against the design. Skipped unless routes are given:
//
//   flutter test test/screenshots/screenshots_test.dart --dart-define=SHOTS=home,path,resources/vocabulary
//
// Routes may skip the leading slash (Git Bash rewrites "/home"); use "root"
// for the splash route "/".
//
// Add --dart-define=SIZE=360x640 to check a small phone.
//
// Files go to build/shots/<route>.png. Bangla text shows as boxes here
// because tests have no system fallback font; it renders on devices.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/core/services/reminders.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/core/theme/app_colors.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/home/home_api.dart';
import 'package:learnerd/features/notifications/notifications_api.dart';
import 'package:learnerd/features/level_check/level_check_api.dart';
import 'package:learnerd/features/level_check/level_check_sora.dart';
import 'package:learnerd/features/level_check/level_check_state.dart';
import 'package:learnerd/features/plan/plan_api.dart';

import 'package:learnerd/features/practice/practice_api.dart';
import 'package:learnerd/features/resources/resources_api.dart';

import '../support/fake_practice_api.dart';
import '../support/fake_resources_api.dart';
import '../support/fake_auth.dart';
import '../support/fake_level_check_api.dart';
import '../support/fake_notifications.dart';
import '../support/fake_plan_api.dart';
import '../support/fake_reminders.dart';

const _shots = String.fromEnvironment('SHOTS');

/// Logical size, e.g. --dart-define=SIZE=360x640 to check small phones.
const _size = String.fromEnvironment('SIZE', defaultValue: '390x844');

/// --dart-define=DARK=true shoots the dark variant (phone set to dark mode).
const _dark = bool.fromEnvironment('DARK');

/// INSTANT=true skips the level check's stage cards and drumroll.
const _instant = bool.fromEnvironment('INSTANT');

/// Level-check screens show the fake server's first item.
final _check = FakeLevelCheckApi();

Future<void> _loadFonts() async {
  final loader = FontLoader('Nunito');
  for (final w in [600, 700, 800, 900]) {
    loader.addFont(rootBundle.load('assets/fonts/Nunito-$w.ttf'));
  }
  await loader.load();
}

void main() {
  final routes = _shots
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .map((s) => s == 'root' ? '/' : (s.startsWith('/') ? s : '/$s'))
      .toList();

  testWidgets('screenshots', timeout: const Timeout(Duration(minutes: 30)), skip: routes.isEmpty, (tester) async {
    await tester.runAsync(_loadFonts);
    LevelCheckFx.instant = _instant;
    final wh = _size.split('x').map(double.parse).toList();
    tester.view.physicalSize = Size(wh[0] * 2, wh[1] * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    if (_dark) {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            levelCheckApiProvider.overrideWithValue(_check),
            authApiProvider.overrideWithValue(FakeAuthApi()),
            homeApiProvider.overrideWithValue(FakeHomeApi()),
            notificationsApiProvider.overrideWithValue(FakeNotificationsApi()),
            // Signed in, so Home and Path show a plan.
            sessionStoreProvider.overrideWithValue(FakeSessionStore(jsonEncode(fakeAccount.toStored()))),
            planApiProvider.overrideWithValue(FakePlanApi()),
            practiceApiProvider.overrideWithValue(FakePracticeApi()),
            resourcesApiProvider.overrideWithValue(
              FakeResourcesApi(
                mistakeList: [
                  Mistake(
                    id: 'm1',
                    source: 'polish',
                    before: 'Please do the needful.',
                    after: 'Could you take care of this, please?',
                    why: '“Do the needful” sounds old-fashioned to most readers.',
                    at: DateTime(2026, 12, 24),
                  ),
                ],
              ),
            ),
            remindersProvider.overrideWithValue(FakeReminders()),
          ],
          child: const LearnerdApp(),
        ),
      ),
    );
    Directory('build/shots').createSync(recursive: true);
    final container = ProviderScope.containerOf(tester.element(find.byType(LearnerdApp)));
    await tester.runAsync(() => container.read(levelCheckProvider.notifier).start(LearningMode.professional));

    for (final route in routes) {
      appRouter.go(route);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      // let images decode, then paint them
      await tester.runAsync(() async {
        for (final el in find.byType(Image).evaluate()) {
          final img = el.widget as Image;
          // Animated images (the waving Sora WebP) may never report "done"
          // under the test clock, so don't wait on any image for long.
          await precacheImage(img.image, el).timeout(const Duration(seconds: 3), onTimeout: () {});
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump(const Duration(milliseconds: 100));
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final bytes = await tester.runAsync(() async {
        final ui.Image image = await boundary.toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      final base = route == '/' ? 'root' : route.substring(1).replaceAll(RegExp(r'[/?=]'), '_');
      final name = _size == '390x844' ? base : '${base}_$_size';
      File('build/shots/$name.png').writeAsBytesSync(bytes!);
      // ignore: avoid_print
      print('shot $route -> build/shots/$name.png');
    }
  });
}
