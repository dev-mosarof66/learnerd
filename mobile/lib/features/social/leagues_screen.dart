import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

/// (name, XP, avatar colour). "You" is the learner. Demo data.
final _people = [
  ('Rohan K.', 1240, const Color(0xFF2563EB)),
  ('Ayesha R.', 1105, const Color(0xFFD6336C)),
  ('Sabin T.', 980, const Color(0xFF0F8C7E)),
  ('Nusrat J.', 910, const Color(0xFFE8590C)),
  ('You', 860, AppColors.primaryShade),
  ('Pema L.', 790, AppColors.amberText),
  ('Arjun M.', 720, const Color(0xFF2563EB)),
  ('Farhan H.', 655, const Color(0xFF0F8C7E)),
  ('Mina G.', 540, const Color(0xFFD6336C)),
];

/// The top 7 move up.
const _promoted = 7;

List<Color> get _medals => [AppColors.amberText, const Color(0xFF6B7280), const Color(0xFFA0522D)];

/// League tiers (fill, edge, size); the current one (Gold) is in the middle.
final _tiers = [
  (AppColors.soft(const Color(0xFFE9D7C4)), const Color(0xFFA0522D), 26.0),
  (AppColors.soft(const Color(0xFFE5E7EB)), const Color(0xFF6B7280), 30.0),
  (AppColors.yellow, AppColors.amberText, 44.0),
  (AppColors.soft(const Color(0xFFBFD9FF)), const Color(0xFF2563EB), 30.0),
  (AppColors.soft(const Color(0xFFFBC6D6)), const Color(0xFFD6336C), 26.0),
];

/// Leagues (design board "Leagues", restyled): this week's Gold League table.
class LeaguesScreen extends ConsumerWidget {
  const LeaguesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(learnerProvider.select((l) => l.name));
    final me = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 24),
                  children: [
                    Semantics(
                      label: 'League tiers: Bronze, Silver, Gold, Sapphire, Ruby. You are in Gold.',
                      excludeSemantics: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < _tiers.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            AppIcon(AppIconPaths.shield, size: _tiers[i].$3, color: _tiers[i].$2, fill: _tiers[i].$1, strokeWidth: 2),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      header: true,
                      child: Text('Gold League', textAlign: TextAlign.center, style: AppText.h1),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      const TextSpan(
                        children: [
                          TextSpan(text: 'Top $_promoted move up to Sapphire · '),
                          TextSpan(
                            text: '3 days left',
                            style: TextStyle(color: Color(0xFFA35A00), fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: AppText.small,
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        children: [
                          for (var i = 0; i < _people.length; i++) ...[
                            if (i == _promoted) const _PromotionDivider(),
                            _Rank(
                              rank: i + 1,
                              name: _people[i].$1,
                              xp: _people[i].$2,
                              color: _people[i].$3,
                              initial: _people[i].$1 == 'You' ? me : _people[i].$1[0],
                            ),
                          ],
                        ],
                      ),
                    ),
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

class _Rank extends StatelessWidget {
  const _Rank({required this.rank, required this.name, required this.xp, required this.color, required this.initial});

  final int rank;
  final String name;
  final int xp;
  final Color color;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final you = name == 'You';
    return Semantics(
      label: 'Rank $rank, $name, $xp XP',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(color: you ? AppColors.tint50 : null, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '$rank',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: rank <= 3 ? _medals[rank - 1] : AppColors.muted,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Text(
                initial,
                style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '$xp XP',
              style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromotionDivider extends StatelessWidget {
  const _PromotionDivider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(height: 2, thickness: 2, color: AppColors.soft(const Color(0xFFBFE9D2))));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          line,
          const SizedBox(width: 8),
          Text('PROMOTION ZONE', style: AppText.eyebrow.copyWith(letterSpacing: 0.6, color: const Color(0xFF0F6B3E))),
          const SizedBox(width: 8),
          line,
        ],
      ),
    );
  }
}
