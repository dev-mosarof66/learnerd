import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import 'progress_data.dart';

/// Achievements (design board "Achievements"): badges and milestones.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 16),
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Achievements', textAlign: TextAlign.center, style: AppText.h1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Small steps. Big progress.',
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 18),
                    SegmentedTabs(labels: const ['Badges', 'Milestones'], selected: _tab, onChanged: (i) => setState(() => _tab = i)),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: _tab == 0 ? const _BadgeGrid(key: ValueKey('b')) : const _Milestones(key: ValueKey('m')),
                    ),
                  ],
                ),
              ),
              const Padding(padding: EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 20), child: _HintCard()),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < badges.length; i += 3) {
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = i; j < i + 3; j++) ...[
                if (j > i) const SizedBox(width: 10),
                Expanded(child: j < badges.length ? _BadgeTile(badge: badges[j]) : const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final got = badge.earned;
    final col = got ? badge.color : AppColors.chevron;
    final filled = got && (badge.icon == AppIconPaths.flame || badge.icon == AppIconPaths.star);
    return Semantics(
      label: '${badge.name}, ${got ? 'earned' : 'locked, ${badge.progress}'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border, width: 2),
        ),
        child: Column(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: HexagonPainter(fill: got ? badge.tint : AppColors.locked, stroke: col),
                    ),
                  ),
                  Center(
                    child: AppIcon(badge.icon, size: 28, color: col, strokeWidth: 2.3, fill: filled ? col : null),
                  ),
                  if (!got)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border, width: 2),
                        ),
                        child: AppIcon(AppIconPaths.lock, size: 13, color: AppColors.subtle, strokeWidth: 2.6),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: AppText.small.copyWith(fontWeight: FontWeight.w900, height: 1.2, color: got ? AppColors.ink : AppColors.muted),
            ),
            const SizedBox(height: 6),
            Text(
              got ? 'Earned' : badge.progress!,
              style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: got ? AppColors.green : AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// The badge hexagon from the design (path M32 3l25 14.5v29L32 61 7 46.5v-29z in a 64 box).
class HexagonPainter extends CustomPainter {
  HexagonPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    final p = Path()
      ..moveTo(32 * s, 3 * s)
      ..lineTo(57 * s, 17.5 * s)
      ..lineTo(57 * s, 46.5 * s)
      ..lineTo(32 * s, 61 * s)
      ..lineTo(7 * s, 46.5 * s)
      ..lineTo(7 * s, 17.5 * s)
      ..close();
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * s
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(HexagonPainter old) => old.fill != fill || old.stroke != stroke;
}

class _Milestones extends StatelessWidget {
  const _Milestones({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < milestones.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _MilestoneCard(title: milestones[i].$1, detail: milestones[i].$2, percent: milestones[i].$3),
        ],
      ],
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  const _MilestoneCard({required this.title, required this.detail, required this.percent});

  final String title;
  final String detail;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final done = percent >= 100;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 10),
              Text(
                done ? 'Done' : detail,
                style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: done ? AppColors.green : AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppProgressBar(
            value: percent / 100,
            color: done ? AppColors.green : AppColors.primary,
            track: AppColors.divider,
            height: 8,
            label: title,
          ),
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          AppIcon(AppIconPaths.trophy, size: 30, color: AppColors.amber, strokeWidth: 2.2),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(text: '2 more lessons to unlock '),
                  TextSpan(
                    text: 'Small-talk pro',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              style: AppText.body.copyWith(fontWeight: FontWeight.w800, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
