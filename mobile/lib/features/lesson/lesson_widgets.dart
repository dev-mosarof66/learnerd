import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import 'lesson_state.dart';

/// Asks before leaving a lesson; on yes, resets the lesson and goes home.
Future<void> confirmQuitLesson(BuildContext context, WidgetRef ref) async {
  final quit = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Semantics(header: true, child: Text('Quit this lesson?', style: AppText.h2)),
      content: Text("You'll lose the progress you made in this lesson.", style: AppText.small.copyWith(fontSize: 15)),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChunkyButton(label: 'Keep learning', onPressed: () => Navigator.of(c).pop(false)),
            const SizedBox(height: 8),
            ChunkyButton(label: 'Quit', style: ChunkyStyle.danger, onPressed: () => Navigator.of(c).pop(true)),
          ],
        ),
      ],
    ),
  );
  if (quit == true && context.mounted) {
    ref.read(lessonAnswerProvider.notifier).reset();
    context.go(Routes.home);
  }
}

/// Lesson top bar: back or close, progress, and a trailing widget
/// (step count or hearts).
class LessonTopBar extends StatelessWidget {
  const LessonTopBar({super.key, required this.progress, required this.onLeading, this.close = false, this.trailing});

  final double progress;
  final VoidCallback onLeading;
  final bool close;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final v = progress.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 18, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            IconButton(
              tooltip: close ? 'Quit the lesson' : 'Back',
              onPressed: onLeading,
              style: IconButton.styleFrom(
                minimumSize: const Size(44, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: AppIcon(
                close ? AppIconPaths.close : AppIconPaths.back,
                size: close ? 22 : 24,
                color: close ? AppColors.muted : AppColors.violet,
                strokeWidth: 2.8,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppProgressBar(value: v, label: 'Lesson progress'),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Hearts left in the lesson.
class HeartsCount extends StatelessWidget {
  const HeartsCount(this.hearts, {super.key});

  final int hearts;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$hearts hearts left',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(AppIconPaths.heart, size: 22, color: AppColors.red, fill: AppColors.red, strokeWidth: 2),
        const SizedBox(width: 4),
        Text(
          '$hearts',
          style: AppText.body.copyWith(fontSize: 16, height: 1, fontWeight: FontWeight.w900, color: AppColors.red),
        ),
      ],
    ),
  );
}

/// "STEP 3 OF 8 · GRAMMAR" and the question title.
class QuestionHeader extends StatelessWidget {
  const QuestionHeader({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'STEP ${DemoLesson.questionStep} OF ${DemoLesson.steps} · ${DemoLesson.questionSkill}',
        style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1),
      ),
      const SizedBox(height: 6),
      Semantics(header: true, child: Text('Fill in the blank', style: AppText.h1)),
    ],
  );
}

/// The sentence with its blank. [fill] shows a word in the blank in [color].
class SentenceCard extends StatelessWidget {
  const SentenceCard({super.key, this.fill, this.color = const Color(0xFFC9C2E8)});

  final String? fill;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontFamily: AppText.family, fontSize: 24, height: 1.5, fontWeight: FontWeight.w900, color: AppColors.ink);
    final blank = Container(
      constraints: const BoxConstraints(minWidth: 70),
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color, width: 3)),
      ),
      child: Text(
        fill ?? ' ',
        textAlign: TextAlign.center,
        style: style.copyWith(color: color, height: 1.25),
      ),
    );
    final spoken = '${DemoLesson.before} ${fill ?? 'blank'} ${DemoLesson.after.replaceAll('\n', ' ')}';
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.all(18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border, width: 2),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: DemoLesson.before),
              WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: blank),
              const TextSpan(text: DemoLesson.after),
            ],
          ),
          textAlign: TextAlign.center,
          style: style,
        ),
      ),
    );
  }
}

enum OptionLook { normal, selected, correct, wrong, faded }

/// A chunky answer option.
class OptionTile extends StatelessWidget {
  const OptionTile({super.key, required this.text, this.look = OptionLook.normal, this.onTap});

  final String text;
  final OptionLook look;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, bd, edge, fg) = switch (look) {
      OptionLook.normal => (AppColors.surface, AppColors.border, AppColors.border, AppColors.ink),
      OptionLook.selected => (AppColors.soft(const Color(0xFFF4F1FF)), AppColors.violet, AppColors.violet, AppColors.ink),
      OptionLook.correct => (AppColors.greenBg, AppColors.green, AppColors.soft(const Color(0xFF9FDDBE)), AppColors.green),
      OptionLook.wrong => (AppColors.redBg, AppColors.red, AppColors.soft(const Color(0xFFF7C9CB)), AppColors.red),
      OptionLook.faded => (AppColors.surface, AppColors.border, AppColors.border, AppColors.chevron),
    };
    final mark = switch (look) {
      OptionLook.correct => _mark(AppColors.green, AppIconPaths.check),
      OptionLook.wrong => _mark(AppColors.red, AppIconPaths.close),
      _ => null,
    };
    final state = switch (look) {
      OptionLook.correct => ', correct answer',
      OptionLook.wrong => ', your answer, wrong',
      _ => '',
    };
    return Semantics(
      inMutuallyExclusiveGroup: onTap != null,
      checked: onTap != null ? look == OptionLook.selected : null,
      button: onTap != null,
      label: '$text$state',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bd, width: 2),
            boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: AppText.body.copyWith(fontSize: 18, height: 1.2, fontWeight: FontWeight.w900, color: fg),
                ),
              ),
              ?mark,
            ],
          ),
        ),
      ),
    );
  }

  static Widget _mark(Color c, String icon) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    child: AppIcon(icon, size: 18, color: Colors.white, strokeWidth: 3.2),
  );
}

/// A chunky button in any colour (the feedback sheet's green/red CONTINUE).
/// Same look as [ChunkyButton].
class ColorChunkyButton extends StatefulWidget {
  const ColorChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.color,
    required this.edge,
    this.foreground = Colors.white,
  });

  final String label;
  final VoidCallback onPressed;
  final Color color;
  final Color edge;
  final Color foreground;

  @override
  State<ColorChunkyButton> createState() => _ColorChunkyButtonState();
}

class _ColorChunkyButtonState extends State<ColorChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onPressed,
        child: SizedBox(
          height: AppSpace.buttonHeight + 4,
          width: double.infinity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            margin: EdgeInsets.only(top: _down ? 4 : 0, bottom: _down ? 0 : 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(AppSpace.radiusButton),
              boxShadow: _down ? const [] : [BoxShadow(color: widget.edge, offset: const Offset(0, 4))],
            ),
            child: Text(widget.label.toUpperCase(), style: AppText.button.copyWith(color: widget.foreground)),
          ),
        ),
      ),
    );
  }
}
