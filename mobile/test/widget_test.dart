import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/core/widgets/widgets.dart';

void main() {
  testWidgets('chunky button calls back and can be disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Column(
              children: [
                ChunkyButton(label: 'Continue', onPressed: () => taps++),
                const ChunkyButton(label: 'Check', onPressed: null),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('CONTINUE'));
    await tester.tap(find.text('CHECK'));
    expect(taps, 1);
  });

  testWidgets('Sora renders every mood', (tester) async {
    for (final mood in SoraMood.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: Sora(mood: mood, width: 100, height: 130)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel('Sora'), findsOneWidget);
    }
  });
}
