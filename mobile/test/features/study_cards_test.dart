import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/features/profile/minutes_chart.dart';
import 'package:learnerd/features/profile/profile_avatar.dart';
import 'package:learnerd/features/profile/streak_week_card.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget card) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: card)));
    await tester.pumpAndSettle();
  }

  test('avatar looks are fixed per account and all get used', () {
    expect(avatarVariant('3f1c', 20), avatarVariant('3f1c', 20));
    final seen = {for (var i = 0; i < 400; i++) avatarVariant('user-$i', 20)};
    expect(seen, hasLength(20));
  });

  testWidgets('the streak week marks the days up to today, across a month end', (tester) async {
    // Friday 1 January 2027.
    await show(tester, StreakWeekCard(streak: 2, now: DateTime(2027)));
    expect(find.bySemanticsLabel('Monday 28, missed'), findsOneWidget);
    expect(find.bySemanticsLabel('Wednesday 30, missed'), findsOneWidget);
    expect(find.bySemanticsLabel('Thursday 31, in your streak'), findsOneWidget);
    expect(find.bySemanticsLabel('Friday 1, today, in your streak'), findsOneWidget);
    expect(find.bySemanticsLabel('Sunday 3, to come'), findsOneWidget);
  });

  testWidgets('the minutes line stops at today and has both axis names', (tester) async {
    await show(tester, MinutesCard(now: DateTime(2026, 12, 23)));
    expect(find.text('Minutes'), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);
    expect(find.bySemanticsLabel('Minutes studied: Mon 12, Tue 15, Wed 9'), findsOneWidget);
    expect(find.text('36 min'), findsOneWidget);
  });

  testWidgets('one day of data still draws, and touching empty days is safe', (tester) async {
    await show(tester, MinutesCard(now: DateTime(2026, 12, 21)));
    await tester.tapAt(tester.getCenter(find.byType(MinutesCard)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
