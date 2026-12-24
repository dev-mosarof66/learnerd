import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/features/level_check/level_check_sora.dart';
import 'package:learnerd/core/theme/app_colors.dart';
import 'package:learnerd/features/level_check/level_check_api.dart';
import 'package:learnerd/features/level_check/level_check_state.dart';

import '../support/fake_level_check_api.dart';

Finder _textCI(String s) => find.byWidgetPredicate((w) => w is Text && (w.data ?? '').toLowerCase() == s.toLowerCase());

/// Sora animates forever, so step the clock instead of settling.
Future<void> _wait(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => LevelCheckFx.instant = false);

  testWidgets('Each round opens on Sora\'s stage card; "Not sure" is sent to the server', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final api = FakeLevelCheckApi();
    await tester.pumpWidget(ProviderScope(overrides: [levelCheckApiProvider.overrideWithValue(api)], child: const LearnerdApp()));
    final container = ProviderScope.containerOf(tester.element(find.byType(LearnerdApp)));
    await tester.runAsync(() => container.read(levelCheckProvider.notifier).start(LearningMode.professional));
    appRouter.go('/level-check/grammar');
    await _wait(tester, 600);

    expect(find.text('ROUND 1 OF 4 · GRAMMAR'), findsOneWidget);
    expect(find.text('4 short rounds · about 12 min'), findsOneWidget);
    await tester.tap(_textCI("Let's go"));
    await _wait(tester, 400);
    expect(find.text('GRAMMAR · 1 OF 8'), findsOneWidget);

    await tester.tap(_textCI('Not sure'));
    await _wait(tester, 300);
    expect(find.text(notSureLines.first), findsOneWidget);

    await _wait(tester, 1800);
    expect(api.answers, [
      {'notSure': true},
    ]);
    expect(find.text('GRAMMAR · 2 OF 8'), findsOneWidget);
    expect(find.text(notSureLines.first), findsNothing);
    await _wait(tester, 3000);
  });

  testWidgets('The result opens on a drumroll, then shows the level and the Explorer badge', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: [levelCheckApiProvider.overrideWithValue(FakeLevelCheckApi())], child: const LearnerdApp()),
    );
    appRouter.go('/level-check/result');
    await _wait(tester, 500);

    expect(find.text('Drumroll, please!'), findsOneWidget);
    expect(find.text('Explorer badge'), findsNothing);

    await _wait(tester, 2400);
    expect(find.text('Drumroll, please!'), findsNothing);
    expect(find.text('Explorer badge'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    await _wait(tester, 5000);
  });

  test('Stage card times count down by round', () {
    expect(CheckRound.all.map((r) => r.meta), [
      '4 short rounds · about 12 min',
      '1 of 4 done · about 9 min left',
      '2 of 4 done · about 6 min left',
      '3 of 4 done · about 3 min left',
    ]);
  });
}
