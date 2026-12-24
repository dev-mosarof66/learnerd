import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../path/path_widgets.dart';
import 'lesson_scene.dart';
import 'lesson_state.dart';
import 'lesson_widgets.dart';

/// Step 1 of today's lesson: the scene and the key phrase, with listen,
/// slow listen and a tap-to-translate meaning.
class LessonIntroScreen extends ConsumerStatefulWidget {
  const LessonIntroScreen({super.key});

  @override
  ConsumerState<LessonIntroScreen> createState() => _LessonIntroScreenState();
}

class _LessonIntroScreenState extends ConsumerState<LessonIntroScreen> {
  bool _showMeaning = false;

  void _back() => context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(learnerProvider).activeMode;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LessonTopBar(
                progress: 1 / DemoLesson.steps,
                onLeading: _back,
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44),
                  child: Text(
                    '1 / ${DemoLesson.steps}',
                    textAlign: TextAlign.right,
                    semanticsLabel: 'Step 1 of ${DemoLesson.steps}',
                    style: AppText.small.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: mode.tint, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          mode.title,
                          style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w900, color: mode.color),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(header: true, child: Text(DemoLesson.title, style: AppText.h1.copyWith(fontSize: 24, letterSpacing: -0.3))),
                      const SizedBox(height: 8),
                      Text('Listen, read, then say it out loud.', style: AppText.small.copyWith(fontSize: 15)),
                      const SizedBox(height: 36),
                      const LessonScene(),
                      const SizedBox(height: 16),
                      _PhraseCard(
                        showMeaning: _showMeaning,
                        onToggle: () => setState(() => _showMeaning = !_showMeaning),
                        onListen: () => ref.read(speechProvider).say(DemoLesson.phrase),
                        onSlow: () => ref.read(speechProvider).say(DemoLesson.phrase, slow: true),
                      ),
                      const SizedBox(height: 40),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: const BoxDecoration(color: AppColors.yellow, shape: BoxShape.circle),
                          ),
                          Expanded(child: Text(DemoLesson.tip, style: AppText.small)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 24),
                child: ChunkyButton(
                  label: 'Continue',
                  onPressed: () {
                    ref.read(lessonAnswerProvider.notifier).reset();
                    context.push(Routes.lessonQuestion);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({required this.showMeaning, required this.onToggle, required this.onListen, required this.onSlow});

  final bool showMeaning;
  final VoidCallback onToggle;
  final VoidCallback onListen;
  final VoidCallback onSlow;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Play the sentence',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onListen,
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.primaryEdge, offset: const Offset(0, 4))],
                    ),
                    child: const AppIcon(AppIconPaths.speaker, size: 26, color: AppColors.onBrand, strokeWidth: 2.3),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(DemoLesson.phrase, style: AppText.title.copyWith(fontSize: 20, height: 1.3))),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: 'Play slowly',
                excludeSemantics: true,
                child: Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: AppColors.border, width: 2),
                  ),
                  child: InkWell(
                    onTap: onSlow,
                    customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(child: AppIcon(AppIconPaths.turtle, size: 22, color: AppColors.primaryInk, strokeWidth: 2.2)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            expanded: showMeaning,
            label: showMeaning ? 'Meaning: ${DemoLesson.phraseMeaning}' : 'Tap to see the meaning',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onToggle,
              child: DashedBorderBox(
                color: AppColors.tint300,
                radius: 14,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFF7FCFC)), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      AppIcon(AppIconPaths.translate, size: 20, color: AppColors.primaryInk, strokeWidth: 2.2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            showMeaning ? DemoLesson.phraseMeaning : 'Tap to see the meaning',
                            key: ValueKey(showMeaning),
                            style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: showMeaning ? AppColors.ink : AppColors.muted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
