import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import 'level_check_sora.dart';
import 'level_check_state.dart';

/// Layout shared by the four rounds: the journey bar and "n/4", an eyebrow
/// and title, scrolling content, and the CTA pinned at the bottom. Each
/// round opens on Sora's stage card; "Let's go" shows the questions.
class LevelCheckFrame extends ConsumerStatefulWidget {
  const LevelCheckFrame({
    super.key,
    required this.step,
    required this.eyebrow,
    required this.title,
    required this.children,
    required this.bottom,
    this.fraction = 0,
    this.reaction,
  });

  /// 1..4
  final int step;

  /// How far through this round, 0..1 (moves Sora along the journey bar).
  final double fraction;
  final String eyebrow;
  final String title;
  final List<Widget> children;
  final List<Widget> bottom;

  /// What Sora says when the learner taps "Not sure"; null hides Sora.
  final String? reaction;

  @override
  ConsumerState<LevelCheckFrame> createState() => _LevelCheckFrameState();
}

class _LevelCheckFrameState extends ConsumerState<LevelCheckFrame> {
  late final Speech _speech;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
  }

  bool _started = LevelCheckFx.instant;

  void _go() {
    _speech.stop();
    setState(() => _started = true);
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final round = CheckRound.all[widget.step - 1];
    // The check has to be finished: no close button, and system back does
    // nothing. Learners who can't take it choose "I'm a complete beginner"
    // on the intro, and speaking can be skipped inside the check.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: PhoneFrame(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, 18, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: JourneyBar(step: widget.step, fraction: _started ? widget.fraction : 0),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: Text('${widget.step}/4', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    // Questions start at the top; only the stage card is centred.
                    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                    child: LayoutBuilder(
                      key: ValueKey(_started),
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 16),
                        child: !_started
                            ? ConstrainedBox(
                                constraints: BoxConstraints(minHeight: box.maxHeight - 32),
                                child: Center(child: StageCard(round: round)),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.eyebrow.toUpperCase(),
                                          style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2),
                                        ),
                                        const SizedBox(height: 6),
                                        Semantics(header: true, child: Text(widget.title, style: AppText.h1)),
                                      ],
                                    ),
                                  ),
                                  ...widget.children,
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: !_started
                        ? [ChunkyButton(label: round.step == 4 ? "Let's finish" : "Let's go", onPressed: _go)]
                        : [
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              alignment: Alignment.bottomCenter,
                              child: widget.reaction == null
                                  ? const SizedBox(width: double.infinity)
                                  : NotSureReaction(key: ValueKey(widget.reaction), text: widget.reaction!),
                            ),
                            ...widget.bottom,
                          ],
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

/// "Not sure" next to "Check": the learner skips a question honestly
/// instead of guessing. Counted as not correct.
class NotSureRow extends StatelessWidget {
  const NotSureRow({super.key, required this.onNotSure, required this.onCheck});

  final VoidCallback? onNotSure;
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        flex: 2,
        child: ChunkyButton(label: 'Not sure', style: ChunkyStyle.outline, onPressed: onNotSure, fontSize: 15),
      ),
      const SizedBox(width: 12),
      Expanded(
        flex: 3,
        child: ChunkyButton(label: 'Check', onPressed: onCheck),
      ),
    ],
  );
}

/// A selectable answer (radio) with the chunky edge.
class OptionButton extends StatelessWidget {
  const OptionButton({super.key, required this.label, required this.selected, required this.onTap, this.center = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final bd = selected ? AppColors.violet : AppColors.border;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          constraints: const BoxConstraints(minHeight: 60),
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: center ? Alignment.center : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: selected ? AppColors.soft(const Color(0xFFF4F1FF)) : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bd, width: 2),
            boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
          ),
          child: Text(
            label,
            textAlign: center ? TextAlign.center : TextAlign.left,
            style: AppText.body.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: selected ? AppColors.violetEdge : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Text-only secondary action under a CTA ("I CAN'T SPEAK RIGHT NOW").
class LinkAction extends StatelessWidget {
  const LinkAction(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    width: double.infinity,
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.violet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label.toUpperCase(), style: AppText.button.copyWith(fontSize: 15, color: AppColors.violet)),
    ),
  );
}

/// Runs a level-check call. On failure it shows the server's message (or
/// "can't reach LearNerd") and returns false, so the learner can try again.
Future<bool> runCheckCall(BuildContext context, Future<void> Function() call) async {
  try {
    await call();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
    return false;
  }
}

/// After an answer: stays put while the server keeps to this section,
/// otherwise opens the next section (or the result).
void goToNextCheckStep(BuildContext context, WidgetRef ref, String here) {
  final route = levelCheckRoute(ref.read(levelCheckProvider));
  if (route != here && context.mounted) context.go(route);
}

/// Shown for the moment a section opens before its first item has arrived.
class CheckLoading extends StatelessWidget {
  const CheckLoading({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
