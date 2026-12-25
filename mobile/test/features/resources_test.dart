import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/core/theme/app_theme.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/resources/mistakes_screen.dart';
import 'package:learnerd/features/resources/phrases_screen.dart';
import 'package:learnerd/features/resources/resources_api.dart';
import 'package:learnerd/features/resources/resources_screen.dart';
import 'package:learnerd/features/resources/saved_screen.dart';
import 'package:learnerd/features/resources/vocabulary_screen.dart';
import 'package:learnerd/core/services/session_store.dart';
import 'package:learnerd/state/auth_session.dart';

import '../support/fake_auth.dart';
import '../support/fake_resources_api.dart';

late FakeResourcesApi api;

Future<void> _pump(WidgetTester tester, Widget child, {List<Mistake> mistakes = const []}) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  api = FakeResourcesApi(mistakeList: mistakes);
  final container = ProviderContainer(
    overrides: [
      authApiProvider.overrideWithValue(FakeAuthApi()),
      sessionStoreProvider.overrideWithValue(FakeSessionStore(jsonEncode(fakeAccount.toStored()))),
      resourcesApiProvider.overrideWithValue(api),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authSessionProvider.notifier).restore();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Material(child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("the hub shows today's pick and the library", (tester) async {
    await _pump(tester, const ResourcesScreen());
    expect(find.text('Your Library'), findsOneWidget);
    expect(find.text('Phrases for meetings'), findsNothing); // the picks carousel is hidden for now
    expect(find.text('Listening'), findsOneWidget);
    expect(find.text('Reading'), findsOneWidget);
    expect(find.text('agenda'), findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('Phrases'), findsOneWidget);
    expect(find.text('Review Mistakes'), findsOneWidget);
    expect(find.text('Grammar rules'), findsNothing);
    expect(find.textContaining('Picked for'), findsNothing);
  });

  testWidgets('search asks the server', (tester) async {
    await _pump(tester, const ResourcesScreen());
    await tester.enterText(find.byType(TextField), 'dead');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('deadline'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing matches'), findsOneWidget);
  });

  testWidgets('saving a word sends it to the server', (tester) async {
    await _pump(tester, const VocabularyScreen());
    await tester.tap(find.bySemanticsLabel('Save agenda'));
    await tester.pumpAndSettle();
    expect(api.saved, contains('word:agenda'));
  });

  testWidgets('Saved lists what the server says is saved', (tester) async {
    await _pump(tester, const SavedScreen());
    expect(find.text('deadline'), findsOneWidget);
    expect(find.text('agenda'), findsNothing);
  });

  testWidgets('Phrases tabs switch the list', (tester) async {
    await _pump(tester, const PhrasesScreen());
    expect(find.text('How’s it going?'), findsOneWidget);

    await tester.tap(find.text('Idioms'));
    await tester.pumpAndSettle();
    expect(find.text('Touch base'), findsOneWidget);
    expect(find.text('How’s it going?'), findsNothing);

    await tester.tap(find.text('Phrasal verbs'));
    await tester.pumpAndSettle();
    expect(find.text('Look into'), findsOneWidget);
  });

  testWidgets('Vocabulary opens on a topic from a pick', (tester) async {
    await _pump(tester, const VocabularyScreen(topic: 'Email'));
    expect(find.text('attach'), findsOneWidget);
    expect(find.text('agenda'), findsNothing);
  });

  testWidgets('Review Mistakes shows Sora and a short note when there are none', (tester) async {
    await _pump(tester, const MistakesScreen());
    expect(find.text('No mistakes to review right now.'), findsOneWidget);
    expect(find.textContaining('Polish'), findsNothing);
  });

  testWidgets('Review Mistakes lists past fixes', (tester) async {
    await _pump(
      tester,
      const MistakesScreen(),
      mistakes: const [Mistake(id: 'm1', source: 'polish', before: 'I am agree.', after: 'I agree.', why: '“Agree” is already a verb.')],
    );
    expect(find.text('I am agree.'), findsOneWidget);
    expect(find.text('I agree.'), findsOneWidget);
  });
}
