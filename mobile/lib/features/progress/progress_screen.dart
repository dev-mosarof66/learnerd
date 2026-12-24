import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'progress_data.dart';

/// Progress tab (design board "Progress"): level, minutes this week, skills.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 20),
          children: [
            Semantics(header: true, child: Text('Your progress', style: AppText.h1)),
            const SizedBox(height: 14),
            SegmentedTabs(
              labels: const ['Overview', 'Modes', 'Badges'],
              selected: 0,
              onChanged: (i) {
                if (i == 1) context.push(Routes.learningMode);
                if (i == 2) context.push(Routes.achievements);
              },
            ),
            const SizedBox(height: 16),
            _LevelCard(learner: learner),
            const SizedBox(height: 16),
            const _MinutesCard(),
            const SizedBox(height: 16),
            const _SkillsCard(),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => context.push(Routes.weeklyReview),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: AppColors.primaryInk),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SEE WEEKLY REVIEW',
                      style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                    ),
                    const SizedBox(width: 4),
                    AppIcon(AppIconPaths.chev, size: 16, color: AppColors.primaryInk, strokeWidth: 2.8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.learner});

  final Learner learner;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CURRENT LEVEL', style: AppText.eyebrow.copyWith(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Level ${learner.levelNumber} '),
                      TextSpan(
                        text: '· ${learner.xp} / ${learner.xpForNext} XP',
                        style: AppText.body.copyWith(color: AppColors.muted, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  style: AppText.h1.copyWith(height: 1.1),
                ),
                const SizedBox(height: 8),
                AppProgressBar(
                  value: learner.xp / learner.xpForNext,
                  color: AppColors.yellow,
                  track: AppColors.amberBg,
                  label: 'XP to level ${learner.levelNumber + 1}',
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          const Sora(mood: SoraMood.happy, width: 62, height: 80),
        ],
      ),
    );
  }
}

class _MinutesCard extends StatelessWidget {
  const _MinutesCard();

  @override
  Widget build(BuildContext context) {
    final total = weekMinutes.fold<int>(0, (a, d) => a + d.$2);
    final max = weekMinutes.map((d) => d.$2).reduce(math.max);
    final desc = 'Minutes studied: ${weekMinutes.map((d) => '${d.$1} ${d.$2}').join(', ')}';
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text('Minutes this week', style: AppText.title)),
              ),
              TagChip('$total min · +42%', color: AppColors.greenDark, background: AppColors.greenBg),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: desc,
            image: true,
            excludeSemantics: true,
            child: SizedBox(
              height: 146,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduce ? 1 : 0, end: 1),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                builder: (context, t, _) => Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < weekMinutes.length; i++)
                      Expanded(
                        child: _Bar(
                          day: weekMinutes[i].$1,
                          minutes: weekMinutes[i].$2,
                          height: math.max(0, weekMinutes[i].$2 / max * 96 * t),
                          today: i == weekMinutes.length - 1,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.day, required this.minutes, required this.height, required this.today});

  final String day;
  final int minutes;
  final double height;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final small = AppText.small.copyWith(fontSize: 12, height: 1.2);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$minutes',
          style: small.copyWith(fontWeight: FontWeight.w900, color: today ? AppColors.primaryInk : AppColors.muted),
        ),
        const SizedBox(height: 6),
        Container(
          width: 24,
          height: height,
          decoration: BoxDecoration(
            color: today ? AppColors.primary : AppColors.tint400,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(4)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: small.copyWith(fontWeight: today ? FontWeight.w900 : FontWeight.w800, color: today ? AppColors.ink : AppColors.muted),
        ),
      ],
    );
  }
}

class _SkillsCard extends StatelessWidget {
  const _SkillsCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(header: true, child: Text('Skills', style: AppText.title)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final s in skillScores)
                Expanded(
                  child: SkillRing(label: s.$1, percent: s.$2, color: s.$3),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A 64px progress ring with the percent in the middle and a label under it.
class SkillRing extends StatelessWidget {
  const SkillRing({super.key, required this.label, required this.percent, required this.color});

  final String label;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: '$label $percent percent',
      excludeSemantics: true,
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduce ? 1 : 0, end: 1),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: const Size(64, 64),
              painter: _RingPainter(value: percent / 100 * t, color: color),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Center(
                  child: Text('$percent%', style: AppText.body.copyWith(fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const r = 26.0;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = AppColors.divider;
    canvas.drawCircle(c, r, track);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}
