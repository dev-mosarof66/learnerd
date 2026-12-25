import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/practice/practice_api.dart';

/// A stand-in for the recommendation engine and practice tools in tests and screenshots.
class FakePracticeApi implements PracticeApi {
  final polished = <String>[];

  static const recs = Recommendations(
    skills: {'grammar': 70, 'listening': 66, 'speaking': 48, 'writing': 58},
    focus: 'speaking',
    levelLabel: 'B2',
    nextCheckInDays: 26,
    items: [
      Recommendation(
        id: 'focus-speaking',
        kind: 'situation',
        title: 'Practise a meeting update',
        reason: 'Speaking is your lowest skill',
        situation: Situation.meeting,
      ),
      Recommendation(id: 'polish', kind: 'polish', title: 'Polish a work message', reason: 'Clear emails in seconds'),
    ],
  );

  @override
  Future<Recommendations> recommendations(AuthSession session) async => recs;

  @override
  Future<Polished> polish(AuthSession session, String text, {String tone = 'polite'}) async {
    polished.add(text);
    return const Polished(
      text: "I'm sorry, but I won't be able to come in tomorrow.",
      changes: [(before: 'I am not able to come', after: "I won't be able to come in", why: 'Sounds more natural at work.')],
    );
  }

  @override
  Future<SituationPack> situation(AuthSession session, Situation situation) async => SituationPack(
    situation: situation,
    intro: 'Give a short, clear update.',
    phrases: const [
      (phrase: 'Let me walk you through it.', meaning: 'I will explain step by step.', bangla: 'আমি ধাপে ধাপে বুঝিয়ে বলছি।'),
    ],
    dialogue: const [(you: false, line: 'How is the project going?'), (you: true, line: "We're on track for Friday.")],
  );
}
