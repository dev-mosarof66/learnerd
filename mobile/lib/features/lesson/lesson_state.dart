import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Demo content for today's lesson until lessons come from the API.
abstract final class DemoLesson {
  static const title = 'Small talk before a meeting';
  static const phrase = 'How was your weekend?';
  static const phraseMeaning = 'তোমার সপ্তাহান্ত কেমন কাটল?';
  static const tip = 'Tip: answer with one detail, then ask back, “And yours?”';
  static const steps = 8;

  // Step 3: fill in the blank.
  static const questionStep = 3;
  static const questionSkill = 'GRAMMAR';
  static const before = 'I';
  static const after = 'to the office\nby train every day.';
  static const options = ['go', 'goes', 'going', 'gone'];
  static const answer = 'go';
  static const xpPerAnswer = 5;
  static const xpEarned = 15;
  static const accuracy = 92;
  static const startHearts = 5;
}

@immutable
class LessonAnswer {
  const LessonAnswer({this.pick, this.hearts = DemoLesson.startHearts});

  /// The option the learner chose, or null.
  final String? pick;
  final int hearts;

  bool get hasPick => pick != null;

  /// A missing pick (opening feedback directly) shows the correct state.
  bool get isCorrect => (pick ?? DemoLesson.answer) == DemoLesson.answer;
}

class LessonAnswerNotifier extends Notifier<LessonAnswer> {
  @override
  LessonAnswer build() => const LessonAnswer();

  void pick(String option) => state = LessonAnswer(pick: option, hearts: state.hearts);

  /// Called on CHECK: a wrong answer costs a heart.
  void check() {
    if (!state.isCorrect) state = LessonAnswer(pick: state.pick, hearts: (state.hearts - 1).clamp(0, DemoLesson.startHearts));
  }

  void reset() => state = const LessonAnswer();
}

final lessonAnswerProvider = NotifierProvider<LessonAnswerNotifier, LessonAnswer>(LessonAnswerNotifier.new);
