import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/core/theme/app_theme.dart';
import 'package:learnerd/features/resources/phrases_screen.dart';
import 'package:learnerd/features/resources/resources_data.dart';
import 'package:learnerd/features/resources/resources_screen.dart';
import 'package:learnerd/features/resources/vocabulary_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Material(child: child),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('search filters topic tiles and shows the empty card', (tester) async {
    await _pump(tester, const ResourcesScreen());
    expect(find.text('Learn by topic'), findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'grammar');
    await tester.pump();
    expect(find.text('Grammar rules'), findsOneWidget);
    expect(find.text('Vocabulary'), findsNothing);
    expect(find.text('deadline'), findsNothing);

    await tester.enterText(find.byType(TextField), 'dead');
    await tester.pump();
    expect(find.text('deadline'), findsOneWidget);
    expect(find.text('Learn by topic'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.textContaining('Nothing matches'), findsOneWidget);
  });

  testWidgets('saving a word shows it under the Saved filter', (tester) async {
    await _pump(tester, const VocabularyScreen());
    expect(find.text('12'), findsNothing); // count lives on the hub

    await tester.tap(find.bySemanticsLabel('Save agenda'));
    await tester.pump();
    // "Saved" is the last chip in a horizontal scroller, off-screen at 390 wide.
    final chipRow = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right);
    await tester.scrollUntilVisible(find.text('Saved'), 80, scrollable: chipRow);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Show Saved'));
    await tester.pump();

    expect(find.text('agenda'), findsOneWidget);
    expect(find.text('deadline'), findsOneWidget); // saved by default in the demo
    expect(find.text('attach'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Remove agenda'));
    await tester.tap(find.bySemanticsLabel('Remove deadline'));
    await tester.pump();
    expect(find.textContaining('No saved words yet'), findsOneWidget);
  });

  testWidgets('Phrases tabs switch the list', (tester) async {
    await _pump(tester, const PhrasesScreen());
    expect(find.text('How’s it going?'), findsOneWidget);

    await tester.tap(find.text('Idioms'));
    await tester.pump();
    expect(find.text('Touch base'), findsOneWidget);
    expect(find.text('How’s it going?'), findsNothing);

    await tester.tap(find.text('Phrasal verbs'));
    await tester.pump();
    expect(find.text('Set up'), findsOneWidget);
  });

  testWidgets('Phrases can open on a given tab', (tester) async {
    await _pump(tester, const PhrasesScreen(initialTab: PhraseKind.verbs));
    expect(find.text('Look into'), findsOneWidget);
  });
}
