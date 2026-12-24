import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

const _teal = Color(0xFF0F8C7E);
const _chestIcon = AppIconPaths.chest;

/// (title, done, goal, colour, icon). Demo data.
final _quests = [
  ('Earn 30 XP', 30, 30, AppColors.amberText, AppIconPaths.bolt),
  ('Get 5 answers right in a row', 3, 5, const Color(0xFF15804F), AppIconPaths.check),
  ('Finish 1 speaking task', 0, 1, const Color(0xFFE8590C), AppIconPaths.mic),
];

/// Quests (design board "Quests", restyled): daily quests and the week's challenge.
class QuestsScreen extends StatelessWidget {
  const QuestsScreen({super.key});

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
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                  children: [
                    AppCard(
                      color: _teal,
                      borderColor: _teal,
                      edgeColor: const Color(0xFF0A6B60),
                      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text('Quests', style: AppText.h1.copyWith(color: Colors.white)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Finish quests to earn gems and chests.',
                                  style: AppText.body.copyWith(color: const Color(0xFFDDF5F1), height: 1.35),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Sora(mood: SoraMood.clap, width: 60, height: 80),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(header: true, child: Text('Daily quests', style: AppText.h2)),
                        ),
                        Semantics(
                          label: 'Resets in 9 hours',
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              const AppIcon(AppIconPaths.clock, size: 16, color: Color(0xFFA35A00), strokeWidth: 2.6),
                              const SizedBox(width: 4),
                              Text(
                                '9 hours',
                                style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: const Color(0xFFA35A00)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < _quests.length; i++) ...[
                            if (i > 0) Divider(height: 2, thickness: 2, color: AppColors.divider),
                            _QuestRow(
                              title: _quests[i].$1,
                              done: _quests[i].$2,
                              goal: _quests[i].$3,
                              color: _quests[i].$4,
                              icon: _quests[i].$5,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Semantics(header: true, child: Text("This week's challenge", style: AppText.h2)),
                    const SizedBox(height: 12),
                    const _Challenge(),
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

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.title, required this.done, required this.goal, required this.color, required this.icon});

  final String title;
  final int done;
  final int goal;
  final Color color;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final complete = done >= goal;
    return Semantics(
      label: '$title, $done of $goal${complete ? ', complete, chest ready' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconBadge(icon, color: Colors.white, background: color, size: 44, iconSize: 22, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800, height: 1.25)),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 18,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AppProgressBar(value: done / goal, color: AppColors.yellow, track: AppColors.locked, height: 18),
                        ),
                        Center(
                          child: Text(
                            '$done / $goal',
                            style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.ink, height: 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppIcon(
              _chestIcon,
              size: 30,
              color: complete ? AppColors.amberText : AppColors.chevron,
              fill: complete ? AppColors.yellow : AppColors.locked,
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class _Challenge extends StatelessWidget {
  const _Challenge();

  @override
  Widget build(BuildContext context) {
    final brown = AppColors.strong(const Color(0xFF5C4A1F));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.soft(const Color(0xFFFFF7E3)),
        borderRadius: BorderRadius.circular(AppSpace.radiusCard),
        border: Border.all(color: AppColors.soft(const Color(0xFFFFE3A3)), width: 2),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 48,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppIcon(AppIconPaths.shield, size: 48, color: Color(0xFFC2410C), fill: Color(0xFFE8590C), strokeWidth: 2),
                AppIcon(AppIconPaths.mic, size: 20, color: Colors.white, strokeWidth: 2.4),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Speak for 10 minutes in total', style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900, height: 1.3)),
                const SizedBox(height: 6),
                Text('Picked for you: speaking is your focus area', style: AppText.small.copyWith(fontSize: 13, color: brown)),
                const SizedBox(height: 8),
                AppProgressBar(
                  value: 0.45,
                  color: const Color(0xFFE8590C),
                  track: AppColors.soft(const Color(0xFFFFE3A3)),
                  height: 12,
                  label: 'Speaking challenge',
                ),
                const SizedBox(height: 6),
                Text(
                  '4.5 / 10 min · reward: Speaker badge',
                  style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: brown),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
