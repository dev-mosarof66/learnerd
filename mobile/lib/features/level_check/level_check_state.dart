import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import 'level_check_api.dart';

/// The level check as the server runs it. The app never scores: it shows the
/// item the server sends, sends the answer back, and shows the result.
/// Held in memory only, so the result can be claimed after sign-in.
@immutable
class LevelCheckState {
  const LevelCheckState({this.session, this.item, this.result});

  final CheckSession? session;

  /// The item on screen; null before the start and once the check is done.
  final CheckItem? item;
  final CheckResult? result;

  bool get done => result != null;
}

class LevelCheckNotifier extends Notifier<LevelCheckState> {
  @override
  LevelCheckState build() => const LevelCheckState();

  LevelCheckApi get _api => ref.read(levelCheckApiProvider);

  void reset() => state = const LevelCheckState();

  /// Starts a check for [mode] and loads its first item.
  Future<void> start(LearningMode mode) async {
    final session = await _api.start(mode);
    state = LevelCheckState(session: session);
    await _advance();
  }

  /// "I'm a complete beginner": the server records an A1 result.
  Future<void> startAsBeginner(LearningMode mode) async {
    final session = await _api.start(mode, beginner: true);
    state = LevelCheckState(session: session, result: await _api.result(session));
  }

  /// Sends the answer to the item on screen, then loads the next item (or
  /// the result). If the answer already reached the server on an earlier
  /// try, it just moves on.
  Future<void> answer(Map<String, Object> answer) async {
    final session = state.session, item = state.item;
    if (session == null || item == null) return;
    try {
      await _api.answer(session, item.id, answer);
    } on ApiException catch (e) {
      if (e.code != 'stale_item') rethrow;
    }
    await _advance();
  }

  Future<void> _advance() async {
    final session = state.session!;
    final step = await _api.next(session);
    if (step is CheckItem) {
      state = LevelCheckState(session: session, item: step);
    } else {
      state = LevelCheckState(session: session, result: await _api.complete(session));
    }
  }
}

final levelCheckProvider = NotifierProvider<LevelCheckNotifier, LevelCheckState>(LevelCheckNotifier.new);

/// Where the check goes next: the section screen for the current item, or
/// the result.
String levelCheckRoute(LevelCheckState s) => switch (s.item?.section) {
  'grammar' => Routes.checkGrammar,
  'listening' => Routes.checkListening,
  'speaking' => Routes.checkSpeaking,
  'writing' => Routes.checkWriting,
  _ => Routes.levelResult,
};

int countWords(String text) => RegExp(r"[A-Za-z0-9'’-]+").allMatches(text).length;

/// Shown only when a screen opens without a check (previews, screenshots).
const demoSectionScores = (grammar: 70, listening: 66, speaking: 48, writing: 58);

/// The four skills with their score (null when skipped) and colour.
List<(String, int?, Color)> sectionScores(LevelCheckState s) {
  final r = s.result?.sections;
  const d = demoSectionScores;
  return [
    ('Grammar', r == null ? d.grammar : r['grammar'], const Color(0xFF6C47FF)),
    ('Listening', r == null ? d.listening : r['listening'], const Color(0xFF2563EB)),
    ('Speaking', r == null ? d.speaking : r['speaking'], const Color(0xFFE8590C)),
    ('Writing', r == null ? d.writing : r['writing'], const Color(0xFF0F8C7E)),
  ];
}
