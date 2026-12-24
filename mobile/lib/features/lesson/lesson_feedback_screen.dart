import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import 'lesson_state.dart';
import 'lesson_widgets.dart';

/// The answer is checked: the question stays visible, locked, and a green
/// (correct) or red (wrong) sheet explains the rule with Sora.
class LessonFeedbackScreen extends ConsumerWidget {
  const LessonFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(lessonAnswerProvider);
    final correct = answer.isCorrect;
    final pick = answer.pick ?? DemoLesson.answer;

    OptionLook lookFor(String o) {
      if (o == DemoLesson.answer) return OptionLook.correct;
      if (!correct && o == pick) return OptionLook.wrong;
      return OptionLook.faded;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) confirmQuitLesson(context, ref);
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: PhoneFrame(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LessonTopBar(
                        progress: 0.5,
                        close: true,
                        onLeading: () => confirmQuitLesson(context, ref),
                        trailing: HeartsCount(answer.hearts),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 18, AppSpace.screenX, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const QuestionHeader(),
                              const SizedBox(height: 14),
                              SentenceCard(fill: pick, color: correct ? AppColors.green : AppColors.red),
                              const SizedBox(height: 22),
                              for (final o in DemoLesson.options) ...[OptionTile(text: o, look: lookFor(o)), const SizedBox(height: 10)],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _FeedbackSheet(correct: correct, onContinue: () => context.pushReplacement(Routes.lessonComplete)),
          ],
        ),
      ),
    );
  }
}

class _FeedbackSheet extends StatelessWidget {
  const _FeedbackSheet({required this.correct, required this.onContinue});

  final bool correct;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final bg = correct ? AppColors.greenBg : AppColors.redBg;
    final line = correct ? AppColors.soft(const Color(0xFFBDE8D1)) : AppColors.soft(const Color(0xFFF7C9CB));
    final strong = correct ? AppColors.green : AppColors.red;
    final titleColor = correct ? AppColors.greenDark : AppColors.redDark;
    final bodyColor = AppColors.strong(correct ? const Color(0xFF1E5C42) : const Color(0xFF7A2A26));
    const b = TextStyle(fontWeight: FontWeight.w900);

    final explanation = TextSpan(
      children: [
        if (!correct) ...[const TextSpan(text: 'Answer: '), const TextSpan(text: DemoLesson.answer, style: b), const TextSpan(text: '. ')],
        const TextSpan(text: 'With '),
        const TextSpan(text: 'I, you, we, they', style: b),
        const TextSpan(text: ' use the base verb: '),
        const TextSpan(text: 'I go', style: b),
        const TextSpan(text: '. Use '),
        const TextSpan(text: 'goes', style: b),
        const TextSpan(text: ' with he, she, it.'),
      ],
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border(top: BorderSide(color: line, width: 2)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: PhoneFrame(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 20, AppSpace.screenX, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: strong, shape: BoxShape.circle),
                                  child: AppIcon(
                                    correct ? AppIconPaths.check : AppIconPaths.close,
                                    size: correct ? 24 : 22,
                                    color: Colors.white,
                                    strokeWidth: 3.2,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      correct ? 'Correct! +${DemoLesson.xpPerAnswer} XP' : 'Not quite',
                                      style: AppText.h1.copyWith(fontSize: 24, color: titleColor),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text.rich(explanation, style: AppText.body.copyWith(color: bodyColor)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Sora(
                        mood: correct ? SoraMood.clap : SoraMood.confused,
                        width: 72,
                        height: 96,
                        label: correct ? 'Sora clapping' : 'Sora looking puzzled',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ColorChunkyButton(
                    label: 'Continue',
                    onPressed: onContinue,
                    color: strong,
                    edge: correct ? const Color(0xFF157A4F) : AppColors.redDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
