import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

// Extra line icons used only here (from the design board).
const _tenseIcon = AppIconPaths.reading;
const _listenIcon = AppIconPaths.headphones;
const _reviewIcon = AppIconPaths.review;
const _testIcon = AppIconPaths.cup;

final _skillColors = (
  tense: AppColors.primaryShade,
  speak: const Color(0xFFE8590C),
  listen: const Color(0xFF2563EB),
  review: AppColors.amberText,
  test: const Color(0xFF0F8C7E),
);

/// (weekday letter, tag, icon, colour) for next week's plan.
final _nextWeek = [
  ('M', 'Tense', _tenseIcon, _skillColors.tense),
  ('T', 'Speak', AppIconPaths.mic, _skillColors.speak),
  ('W', 'Tense', _tenseIcon, _skillColors.tense),
  ('T', 'Listen', _listenIcon, _skillColors.listen),
  ('F', 'Speak', AppIconPaths.mic, _skillColors.speak),
  ('S', 'Review', _reviewIcon, _skillColors.review),
  ('S', 'Test', _testIcon, _skillColors.test),
];

/// Weekly review (design board "WeeklyReview", restyled): last week's
/// numbers, how next week was adapted, and a quick difficulty check.
class WeeklyReviewScreen extends ConsumerStatefulWidget {
  const WeeklyReviewScreen({super.key});

  @override
  ConsumerState<WeeklyReviewScreen> createState() => _WeeklyReviewScreenState();
}

class _WeeklyReviewScreenState extends ConsumerState<WeeklyReviewScreen> {
  int _feel = 1;

  @override
  Widget build(BuildContext context) {
    final week = ref.watch(learnerProvider.select((l) => l.week));
    final next = week + 1;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WEEKLY REVIEW', style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2)),
                              const SizedBox(height: 6),
                              Semantics(header: true, child: Text('Week $week report', style: AppText.h1)),
                            ],
                          ),
                        ),
                        const Sora(mood: SoraMood.clap, width: 56, height: 72),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _StatsCard(),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CardLabel('HOW WEEK $next WAS BUILT FOR YOU'),
                          const SizedBox(height: 10),
                          _Change(
                            'MORE',
                            const Color(0xFFA63F06),
                            AppColors.soft(const Color(0xFFFFF1E6)),
                            'Past tenses. You missed 46% of these questions.',
                          ),
                          const SizedBox(height: 10),
                          _Change('LESS', const Color(0xFF0F6B3E), AppColors.greenBg, 'Meeting vocabulary. You have mastered it.'),
                          const SizedBox(height: 10),
                          _Change(
                            'NEW',
                            AppColors.primaryEdge,
                            AppColors.tint50,
                            'Short speaking tasks every other day. Speaking rose to A2+.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CardLabel('WEEK $next AT A GLANCE'),
                          const SizedBox(height: 10),
                          Semantics(
                            label: 'Week $next plan: ${_nextWeek.map((d) => d.$2).join(', ')}',
                            excludeSemantics: true,
                            child: Row(children: [for (final d in _nextWeek) Expanded(child: _Day(d.$1, d.$2, d.$3, d.$4))]),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('How did last week feel?', style: AppText.body.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (var i = 0; i < 3; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: ChoicePill(
                                    label: const ['Too easy', 'Just right', 'Too hard'][i],
                                    selected: _feel == i,
                                    onTap: () => setState(() => _feel = i),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 20),
                child: ChunkyButton(label: 'Start week $next', onPressed: () => context.go(Routes.home)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard();

  @override
  Widget build(BuildContext context) {
    Widget stat(String v, String l) => Expanded(
      child: Semantics(
        label: '$v $l',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: const Color(0xFF134044), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              Text(v, style: AppText.h1.copyWith(fontSize: 22, color: Colors.white)),
              Text(
                l,
                style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.heroSoft),
              ),
            ],
          ),
        ),
      ),
    );
    return AppCard(
      color: AppColors.hero,
      borderColor: AppColors.hero,
      edgeColor: AppColors.heroDeep,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          stat('6/7', 'days done'),
          const SizedBox(width: 8),
          stat('410', 'XP earned'),
          const SizedBox(width: 8),
          stat('78%', 'accuracy'),
        ],
      ),
    );
  }
}

class _CardLabel extends StatelessWidget {
  const _CardLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 0.6, color: AppColors.muted)),
  );
}

class _Change extends StatelessWidget {
  const _Change(this.tag, this.fg, this.bg, this.text);

  final String tag;
  final Color fg;
  final Color bg;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: TagChip(tag, color: fg, background: bg),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: AppText.body.copyWith(height: 1.35))),
    ],
  );
}

class _Day extends StatelessWidget {
  const _Day(this.day, this.tag, this.icon, this.color);

  final String day;
  final String tag;
  final String icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(day, style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: AppIcon(icon, size: 18, color: Colors.white, strokeWidth: 2.4),
      ),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          tag,
          maxLines: 1,
          style: AppText.small.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
      ),
    ],
  );
}

/// A small selectable 3D pill (used for "Too easy / Just right / Too hard"
/// and the learning-mode options).
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.selected, required this.onTap, this.height = 46});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bd = selected ? AppColors.primaryEdge : AppColors.border;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? AppColors.tint50 : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bd, width: 2),
              boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 3))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: selected ? AppColors.primaryEdge : AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
