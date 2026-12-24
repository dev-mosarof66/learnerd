import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';

const _pink = Color(0xFFD6336C);
const _pinkEdge = Color(0xFFA82552);
Color get _pinkSoft => AppColors.soft(const Color(0xFFFFE4EE));
const _gemIcon = AppIconPaths.gem;
const _hourglassIcon = AppIconPaths.hourglass;
const _readIcon = AppIconPaths.reading;

/// (section, band, weakest)
const _bands = [('Listen', '6.5', false), ('Read', '6.0', false), ('Write', '5.5', true), ('Speak', '6.0', false)];

/// (title, meta, colour, icon, done). Demo data.
const _tasks = [
  ('Writing Task 1: line graph', '20 min · model answer + feedback', _pink, AppIconPaths.edit, false),
  ('Reading: True / False / Not Given', '10 min · 8 questions', Color(0xFF2563EB), _readIcon, true),
  ('Speaking Part 2: cue card', '5 min · 1 min prep, 2 min talk', Color(0xFFE8590C), AppIconPaths.mic, false),
];

/// IELTS mode home (design board "IeltsHub", restyled): band estimate,
/// section bands and today's adapted plan.
class IeltsHubScreen extends StatelessWidget {
  const IeltsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(trailing: _Counters()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _ModeChip(onTap: () => context.push(Routes.learningMode)),
                    ),
                    const SizedBox(height: 14),
                    const _BandHero(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < _bands.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _BandTile(name: _bands[i].$1, score: _bands[i].$2, weak: _bands[i].$3),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Semantics(header: true, child: Text("Today's plan", style: AppText.h2)),
                        ),
                        Text('35 min · adapted to Week 4', style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final t in _tasks) ...[
                      _TaskCard(title: t.$1, meta: t.$2, color: t.$3, icon: t.$4, done: t.$5, onTap: () => context.push(Routes.lesson)),
                      const SizedBox(height: 12),
                    ],
                    const _MockTestCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Counters extends StatelessWidget {
  const _Counters();

  @override
  Widget build(BuildContext context) {
    Widget c(String icon, String v, Color color, Color fill, String label) => Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 20, color: color, fill: fill, strokeWidth: 2),
          const SizedBox(width: 4),
          Text(
            v,
            style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900, color: color),
          ),
        ],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        c(AppIconPaths.flame, '12', const Color(0xFFC2410C), AppColors.yellow, '12 day streak'),
        const SizedBox(width: 14),
        c(_gemIcon, '450', const Color(0xFF1D4FC4), AppColors.soft(const Color(0xFFBFD9FF)), '450 gems'),
        const SizedBox(width: 14),
        c(AppIconPaths.heart, '5', const Color(0xFFC9302C), const Color(0xFFFFB3B0), '5 hearts'),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Mode: IELTS. Change mode',
      button: true,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.border, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(AppIconPaths.target, color: Colors.white, background: _pink, size: 30, iconSize: 18, radius: 9),
                const SizedBox(width: 8),
                Text(
                  'IELTS',
                  style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.ink),
                ),
                const SizedBox(width: 4),
                Transform.rotate(
                  angle: math.pi / 2,
                  child: AppIcon(AppIconPaths.chev, size: 16, color: AppColors.muted, strokeWidth: 2.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BandHero extends StatelessWidget {
  const _BandHero();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: _pink,
      borderColor: _pink,
      edgeColor: _pinkEdge,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Semantics(
            label: 'Estimated band 6.0 of target 7.0',
            excludeSemantics: true,
            child: CustomPaint(
              size: const Size(76, 76),
              painter: _BandRingPainter(0.86),
              child: SizedBox(
                width: 76,
                height: 76,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('6.0', style: AppText.h1.copyWith(fontSize: 22, height: 1, color: Colors.white)),
                    Text(
                      'now',
                      style: AppText.small.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: _pinkSoft, height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ACADEMIC · TARGET BAND 7.0', style: AppText.eyebrow.copyWith(color: _pinkSoft)),
                const SizedBox(height: 3),
                Text('Exam in 46 days', style: AppText.h2.copyWith(fontSize: 19, color: Colors.white)),
                const SizedBox(height: 3),
                Text('Writing is holding your band back', style: AppText.small.copyWith(fontSize: 13, color: _pinkSoft)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BandRingPainter extends CustomPainter {
  _BandRingPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawCircle(c, r, p..color = const Color(0xFFB8285A));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * value, false, p..color = AppColors.yellow);
  }

  @override
  bool shouldRepaint(_BandRingPainter old) => old.value != value;
}

class _BandTile extends StatelessWidget {
  const _BandTile({required this.name, required this.score, required this.weak});

  final String name;
  final String score;
  final bool weak;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$name band $score${weak ? ', weakest section' : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: weak ? AppColors.soft(const Color(0xFFFFF0F5)) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: weak ? const Color(0xFFF5A3BF) : AppColors.border, width: 2),
        ),
        child: Column(
          children: [
            Text(score, style: AppText.h1.copyWith(fontSize: 20, color: weak ? _pinkEdge : AppColors.ink)),
            Text(name, style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.title,
    required this.meta,
    required this.color,
    required this.icon,
    required this.done,
    required this.onTap,
  });

  final String title;
  final String meta;
  final Color color;
  final String icon;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      edgeColor: AppColors.border,
      radius: 16,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      semanticLabel: '$title, $meta${done ? ', done' : ''}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            IconBadge(icon, color: Colors.white, background: color, size: 44, iconSize: 22, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(meta, style: AppText.small.copyWith(fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? const Color(0xFF15804F) : AppColors.surface,
                border: Border.all(color: done ? const Color(0xFF15804F) : AppColors.soft(const Color(0xFFD9D5E8)), width: 2),
              ),
              child: done ? const AppIcon(AppIconPaths.check, size: 16, color: Colors.white, strokeWidth: 3) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _MockTestCard extends StatelessWidget {
  const _MockTestCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.soft(const Color(0xFFFFF7E3)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.soft(const Color(0xFFFFE3A3)), width: 2),
      ),
      child: Row(
        children: [
          const AppIcon(_hourglassIcon, size: 26, color: Color(0xFF8A5A00), strokeWidth: 2.4),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Full mock test · Saturday', style: AppText.body.copyWith(fontWeight: FontWeight.w900)),
                Text(
                  '2 h 45 min · updates your band estimate',
                  style: AppText.small.copyWith(fontSize: 13, color: AppColors.strong(const Color(0xFF5C4A1F))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
