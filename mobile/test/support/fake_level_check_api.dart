import 'package:learnerd/core/theme/app_colors.dart';
import 'package:learnerd/features/level_check/level_check_api.dart';

/// A stand-in for the level-check server in tests and screenshots: the same
/// shapes and section sizes (8 grammar, 5 listening, 2 speaking, 1 writing),
/// and it records every answer it receives. It does not score; the result is
/// fixed.
class FakeLevelCheckApi implements LevelCheckApi {
  final answers = <Map<String, Object>>[];
  final _queue = <CheckItem>[];

  static List<CheckItem> _items() => [
    for (var i = 1; i <= 8; i++)
      CheckItem(
        id: 'g$i',
        section: 'grammar',
        index: i,
        total: 8,
        content: {
          'before': 'She ',
          'after': ' to work by bus every day.',
          'options': ['go', 'goes', 'going', 'is go'],
        },
      ),
    for (var i = 1; i <= 5; i++)
      CheckItem(
        id: 'l$i',
        section: 'listening',
        index: i,
        total: 5,
        content: {
          'question': 'Where is the speaker going?',
          'script': "Hi, it's me. I'm just leaving the office now.",
          'options': ['Home', 'To the office', 'To a restaurant'],
        },
      ),
    for (var i = 1; i <= 2; i++)
      CheckItem(
        id: 's$i',
        section: 'speaking',
        index: i,
        total: 2,
        content: {'prompt': 'Tell me about your job or your studies.', 'maxSeconds': 45},
      ),
    const CheckItem(
      id: 'w1',
      section: 'writing',
      index: 1,
      total: 1,
      content: {'task': 'Write to Alex and ask to move your meeting to tomorrow.', 'minWords': 40, 'maxWords': 80},
    ),
  ];

  static const fixedResult = CheckResult(
    overall: 62,
    levelLabel: 'B2',
    rangeLow: 'B1',
    rangeHigh: 'B2',
    sections: {'grammar': 70, 'listening': 66, 'speaking': 48, 'writing': 58},
    estimates: [(LearningMode.everyday, 68, 'B2'), (LearningMode.academic, 52, 'B1'), (LearningMode.ielts, 62, 'Band 6.5')],
  );

  @override
  Future<CheckSession> start(LearningMode mode, {bool beginner = false}) async {
    _queue
      ..clear()
      ..addAll(beginner ? const [] : _items());
    return const CheckSession('fake-session', 'fake-token-fake-token-fake');
  }

  @override
  Future<CheckStep> next(CheckSession s) async => _queue.isEmpty ? const CheckDone() : _queue.first;

  @override
  Future<void> answer(CheckSession s, String itemId, Map<String, Object> answer) async {
    answers.add(answer);
    if (answer['skip'] == true) _queue.removeWhere((i) => i.section == 'speaking');
    _queue.removeWhere((i) => i.id == itemId);
  }

  @override
  Future<CheckResult> complete(CheckSession s) async => fixedResult;

  @override
  Future<CheckResult> result(CheckSession s) async => fixedResult;
}
