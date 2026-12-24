import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/app.dart';
import 'package:learnerd/core/router/app_router.dart';
import 'package:learnerd/core/theme/app_colors.dart';

void main() {
  testWidgets('Settings theme switch recolours the open screen', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: LearnerdApp()));
    appRouter.go('/settings');
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    Color titleColor() => tester.widget<Text>(find.text('Settings').first).style!.color!;
    expect(AppColors.dark, isFalse, reason: 'System default follows the light test phone');
    final light = titleColor();

    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pump();
    expect(AppColors.dark, isTrue);
    expect(titleColor(), isNot(light));
    expect(titleColor(), AppColors.ink);

    await tester.tap(find.text('Light'));
    await tester.pump();
    await tester.pump();
    expect(titleColor(), light);
  });
}
