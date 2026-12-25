import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../progress/progress_data.dart';

/// The learner's badges in a row that scrolls sideways, edge to edge. Locked ones are greyed out.
class AchievementsCarousel extends StatelessWidget {
  const AchievementsCarousel({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final all = badges;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.screenX),
          child: SectionHeader('Achievements'),
        ),
        const SizedBox(height: 12),
        // Not a ListView: it needs a fixed height, which would clip large text.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < all.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _BadgeTile(
                    badge: all[i],
                    unlocked: all[i].unlocked(streak: streak),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.unlocked});

  final AchievementBadge badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final got = unlocked;
    final col = got ? badge.color : AppColors.chevron;
    final filled = got && (badge.icon == AppIconPaths.flame || badge.icon == AppIconPaths.star);
    return Semantics(
      label: '${badge.name}, ${got ? 'unlocked' : 'locked'}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minWidth: 116),
        padding: const EdgeInsets.all(12),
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
              maxLines: 1,
              softWrap: false,
              style: AppText.small.copyWith(fontWeight: FontWeight.w900, height: 1.2, color: got ? AppColors.ink : AppColors.muted),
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
