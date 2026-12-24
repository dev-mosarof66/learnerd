import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

/// Switches for the level check's Sora moments.
abstract final class LevelCheckFx {
  /// Skip the stage cards and the drumroll (screenshots of the questions).
  static bool instant = false;

  /// The drumroll already played for this check: coming back to the
  /// result (e.g. back from Interests) shows it straight away.
  static bool revealed = false;
}

/// One round of the level check, as Sora introduces it.
class CheckRound {
  const CheckRound(this.step, this.name, this.icon, this.color, this.line, this.mood);

  /// 1..4
  final int step;
  final String name;
  final String icon;
  final Color color;

  /// What Sora says on the round's stage card.
  final String line;
  final SoraMood mood;

  static const minutesPerRound = 3;

  static final all = [
    const CheckRound(
      1,
      'Grammar',
      AppIconPaths.page,
      Color(0xFF00BFAE),
      'First up, grammar! Pick the word that fits each gap.',
      SoraMood.clap,
    ),
    const CheckRound(
      2,
      'Listening',
      AppIconPaths.headphones,
      Color(0xFF2563EB),
      "Round 2: let's listen! Pop your headphones on if you have them.",
      SoraMood.happy,
    ),
    const CheckRound(
      3,
      'Speaking',
      AppIconPaths.mic,
      Color(0xFFE8590C),
      "Round 3: time to talk! Just answer out loud, there's no wrong answer.",
      SoraMood.clap,
    ),
    const CheckRound(
      4,
      'Writing',
      AppIconPaths.edit,
      Color(0xFF0F8C7E),
      "Last round! Write a short message and you're done.",
      SoraMood.excited,
    ),
  ];

  /// "4 short rounds · about 12 min" or "2 of 4 done · about 6 min left".
  String get meta {
    final left = (5 - step) * minutesPerRound;
    return step == 1 ? '4 short rounds · about $left min' : '${step - 1} of 4 done · about $left min left';
  }
}

/// Says [line] aloud when sound is on. Returns how long Sora should look
/// like it's talking.
Duration soraSay(WidgetRef ref, Speech speech, String line) {
  final length = Duration(milliseconds: 360 * line.split(' ').length);
  if (!ref.read(appPrefsProvider).sound) return Duration.zero;
  unawaited(speech.saySora(line));
  return length;
}

/// Sora with the talking bounce from the Name screen while [talking] is on.
class TalkingSora extends StatefulWidget {
  const TalkingSora({super.key, required this.mood, required this.talking, required this.width, required this.height, this.label = 'Sora'});

  final SoraMood mood;
  final bool talking;
  final double width;
  final double height;
  final String label;

  @override
  State<TalkingSora> createState() => _TalkingSoraState();
}

class _TalkingSoraState extends State<TalkingSora> with SingleTickerProviderStateMixin {
  late final AnimationController _talk = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));

  @override
  void initState() {
    super.initState();
    if (widget.talking) _talk.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(TalkingSora old) {
    super.didUpdateWidget(old);
    if (widget.talking && !_talk.isAnimating) {
      _talk.repeat(reverse: true);
    } else if (!widget.talking && _talk.isAnimating) {
      _talk.animateTo(0, duration: const Duration(milliseconds: 160));
    }
  }

  @override
  void dispose() {
    _talk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _talk,
    builder: (context, child) {
      final t = Curves.easeInOut.transform(_talk.value);
      return Transform(alignment: Alignment.bottomCenter, transform: Matrix4.diagonal3Values(1 + t * 0.03, 1 - t * 0.04, 1), child: child);
    },
    child: Sora(mood: widget.mood, width: widget.width, height: widget.height, label: widget.label),
  );
}

enum BubbleTail { left, top }

/// Speech bubble with a small tail pointing at Sora.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text, this.tail = BubbleTail.left, this.fontSize = 16, this.center = false});

  final String text;
  final BubbleTail tail;
  final double fontSize;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: AppColors.border, width: 2);
    final nib = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: tail == BubbleTail.left ? Border(left: side, bottom: side) : Border(left: side, top: side),
        ),
      ),
    );
    return Semantics(
      liveRegion: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: Text(
              text,
              textAlign: center ? TextAlign.center : TextAlign.left,
              style: AppText.body.copyWith(fontSize: fontSize, fontWeight: FontWeight.w800, height: 1.4),
            ),
          ),
          if (tail == BubbleTail.left)
            Positioned(left: -8, top: 20, child: nib)
          else
            Positioned(top: -8, left: 0, right: 0, child: Center(child: nib)),
        ],
      ),
    );
  }
}

/// The four rounds as stops on a path, with a small Sora hopping along as
/// the learner answers. A flag at the end marks the finish.
class JourneyBar extends StatefulWidget {
  const JourneyBar({super.key, required this.step, this.fraction = 0});

  /// Current round, 1..4.
  final int step;

  /// How far through the round, 0..1.
  final double fraction;

  @override
  State<JourneyBar> createState() => _JourneyBarState();
}

class _JourneyBarState extends State<JourneyBar> with SingleTickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late double _from = _pos;
  late double _to = _pos;

  /// 0..1 along the path: stops at 0, 0.25, 0.5, 0.75 and the flag at 1.
  double get _pos => ((widget.step - 1 + widget.fraction.clamp(0.0, 1.0)) / 4).clamp(0.0, 1.0);

  @override
  void didUpdateWidget(JourneyBar old) {
    super.didUpdateWidget(old);
    if (_pos != _to) {
      _from = _from + (_to - _from) * Curves.easeOut.transform(_hop.value);
      _to = _pos;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _hop.value = 1;
      } else {
        _hop.forward(from: 0);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _hop.value = 1;
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  static const _stop = 26.0;
  static const _soraW = 30.0;
  static const _soraH = 34.0;

  @override
  Widget build(BuildContext context) {
    final round = CheckRound.all[widget.step - 1];
    return Semantics(
      label: 'Level check progress',
      value: 'Round ${widget.step} of 4, ${round.name}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 56,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth - _stop;
              const lineY = 56 - _stop / 2 - 2;
              return AnimatedBuilder(
                animation: _hop,
                builder: (context, _) {
                  final t = _hop.value;
                  final p = _from + (_to - _from) * Curves.easeOut.transform(t);
                  final lift = math.sin(math.pi * t) * 10;
                  final x = _stop / 2 + p * w;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // the path
                      Positioned(
                        left: _stop / 2,
                        right: _stop / 2,
                        top: lineY - 3,
                        height: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: AppColors.tint200, borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                      Positioned(
                        left: _stop / 2,
                        width: p * w,
                        top: lineY - 3,
                        height: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                      // the stops
                      for (var i = 0; i < 5; i++)
                        Positioned(
                          left: i / 4 * w,
                          top: lineY - _stop / 2,
                          child: _Stop(
                            icon: i < 4 ? CheckRound.all[i].icon : AppIconPaths.cup,
                            done: i < widget.step - 1,
                            current: i == widget.step - 1,
                          ),
                        ),
                      // Sora, standing on the path above where it is
                      Positioned(
                        left: x - _soraW / 2,
                        top: lineY - _stop / 2 - _soraH + 2 - lift,
                        child: const Sora(mood: SoraMood.happy, width: _soraW, height: _soraH),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.done, required this.current});

  final String icon;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final bg = done ? AppColors.primary : (current ? AppColors.yellow : AppColors.surface);
    final bd = done ? AppColors.primaryEdge : (current ? AppColors.yellowEdge : AppColors.tint300);
    final fg = done ? AppColors.onBrand : (current ? const Color(0xFF5A3B00) : AppColors.faint);
    return Container(
      width: _JourneyBarState._stop,
      height: _JourneyBarState._stop,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: bd, width: 2),
      ),
      child: done
          ? const AppIcon(AppIconPaths.check, size: 14, color: AppColors.onBrand, strokeWidth: 3)
          : AppIcon(icon, size: 14, color: fg, strokeWidth: 2.4),
    );
  }
}

/// Full-screen card that opens each round: Sora says what's next, out loud
/// and in a bubble, then the learner taps "Let's go".
class StageCard extends ConsumerStatefulWidget {
  const StageCard({super.key, required this.round});

  final CheckRound round;

  @override
  ConsumerState<StageCard> createState() => _StageCardState();
}

class _StageCardState extends ConsumerState<StageCard> {
  late final Speech _speech;
  bool _talking = false;
  Timer? _start;
  Timer? _end;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
    _start = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final d = soraSay(ref, _speech, widget.round.line);
      if (d == Duration.zero) return;
      setState(() => _talking = true);
      _end = Timer(d, () {
        if (mounted) setState(() => _talking = false);
      });
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _end?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.round;
    return Column(
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppColors.soft(r.color.withValues(alpha: 0.12)), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(r.icon, size: 16, color: AppColors.readable(r.color), strokeWidth: 2.4),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'ROUND ${r.step} OF 4 · ${r.name.toUpperCase()}',
                    style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.1, color: AppColors.readable(r.color)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: TalkingSora(mood: r.mood, talking: _talking, width: 150, height: 196, label: 'Sora, your host'),
        ),
        const SizedBox(height: 24),
        SpeechBubble(text: r.line, tail: BubbleTail.top, fontSize: 18, center: true),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppIconPaths.clock, size: 16, color: AppColors.muted, strokeWidth: 2.2),
            const SizedBox(width: 6),
            Flexible(
              child: Text(r.meta, style: AppText.small.copyWith(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Lines for the "Not sure" shrug, so Sora doesn't repeat itself.
const notSureLines = [
  'Honest is better than a guess!',
  'Thanks for being honest!',
  'No worries, that helps me place you.',
  "That's fine, let's keep going!",
];

/// Sora shrugging over the bottom buttons after "Not sure".
class NotSureReaction extends StatelessWidget {
  const NotSureReaction({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Sora(mood: SoraMood.confused, width: 62, height: 80, label: 'Sora shrugging'),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: SpeechBubble(text: text),
          ),
        ),
      ],
    ),
  );
}
