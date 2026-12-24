import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import 'lesson_state.dart';
import 'lesson_widgets.dart';

/// Step 3: fill in the blank. CHECK stays disabled until an option is picked.
class LessonQuestionScreen extends ConsumerWidget {
  const LessonQuestionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(lessonAnswerProvider);
    final notifier = ref.read(lessonAnswerProvider.notifier);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) confirmQuitLesson(context, ref);
      },
      child: Scaffold(
        body: SafeArea(
          child: PhoneFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LessonTopBar(
                  progress: 0.38,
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
                        const SentenceCard(),
                        const SizedBox(height: 22),
                        Semantics(
                          label: 'Answer choices',
                          container: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final o in DemoLesson.options) ...[
                                OptionTile(
                                  text: o,
                                  look: answer.pick == o ? OptionLook.selected : OptionLook.normal,
                                  onTap: () => notifier.pick(o),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 24),
                  child: ChunkyButton(
                    label: 'Check',
                    onPressed: answer.hasPick
                        ? () {
                            notifier.check();
                            context.pushReplacement(Routes.lessonFeedback);
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
