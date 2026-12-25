import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'level_check_sora.dart';
import 'level_check_state.dart';
import 'level_check_widgets.dart';

const _grammarIcon = AppIconPaths.page;
const _headphonesIcon = AppIconPaths.headphones;
const _micIcon = AppIconPaths.mic;

/// Before the level check: what it covers and how long it takes.
class LevelCheckIntroScreen extends ConsumerWidget {
  const LevelCheckIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(onboardingProvider.select((o) => o.mode)) ?? LearningMode.professional;

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(steps: 3, back: false),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 16),
                  child: Column(
                    children: [
                      const Sora(mood: SoraMood.clap, width: 124, height: 170, label: 'Sora clapping'),
                      const SizedBox(height: 14),
                      ScreenTitle(
                        line1: "Let's find your",
                        line2: '${mode.title} level',
                        size: 28,
                        center: true,
                        sub: 'A short check that adapts as you answer.',
                      ),
                      const SizedBox(height: 32),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _Part(_grammarIcon, AppColors.primaryInk, AppColors.tint50, 'Grammar', '8 questions')),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _Part(
                                _headphonesIcon,
                                const Color(0xFF2563EB),
                                AppColors.soft(const Color(0xFFE8EFFE)),
                                'Listening',
                                '5 clips',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _Part(
                                _micIcon,
                                const Color(0xFFC2410C),
                                AppColors.soft(const Color(0xFFFFF0E6)),
                                'Speaking',
                                '2 answers',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _Part(
                                AppIconPaths.edit,
                                const Color(0xFF0F8C7E),
                                AppColors.soft(const Color(0xFFE3F5F2)),
                                'Writing',
                                '1 short email',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const _Tips(
                        tips: [
                          (AppIconPaths.clock, 'About 12 minutes'),
                          (AppIconPaths.headphones, 'Headphones help'),
                          (AppIconPaths.check, 'No need to get everything right'),
                          (AppIconPaths.shield, "Be honest with yourself, don't use AI"),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16), child: const _StartActions()),
            ],
          ),
        ),
      ),
    );
  }
}

/// One part of the check, as a tile in the 2x2 grid.
class _Part extends StatelessWidget {
  const _Part(this.icon, this.color, this.tint, this.title, this.sub);

  final String icon;
  final Color color;
  final Color tint;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$title, $sub',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Row(
        children: [
          IconBadge(icon, color: AppColors.readable(color), background: tint, size: 36, iconSize: 20, radius: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: AppText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w900, height: 1.2)),
                Text(sub, style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w700, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Short instructions under the grid, one per line with an icon.
class _Tips extends StatelessWidget {
  const _Tips({required this.tips});

  final List<(String, String)> tips;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Semantics(
          header: true,
          child: Text('Instructions', style: AppText.eyebrow.copyWith(color: AppColors.muted)),
        ),
      ),
      for (final (icon, text) in tips)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              IconBadge(icon, size: 24, iconSize: 14, radius: 7),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// "Start the check" and "I'm a complete beginner". Both start the check on
/// the server, which does all the scoring.
class _StartActions extends ConsumerStatefulWidget {
  const _StartActions();

  @override
  ConsumerState<_StartActions> createState() => _StartActionsState();
}

class _StartActionsState extends ConsumerState<_StartActions> {
  bool _starting = false;

  LearningMode get _mode => ref.read(onboardingProvider).mode ?? LearningMode.professional;

  Future<void> _start({required bool beginner}) async {
    setState(() => _starting = true);
    final check = ref.read(levelCheckProvider.notifier);
    final ok = await runCheckCall(context, () => beginner ? check.startAsBeginner(_mode) : check.start(_mode));
    if (!mounted) return;
    setState(() => _starting = false);
    if (!ok) return;
    if (beginner) {
      ref.read(onboardingProvider.notifier).setLevelScore(ref.read(levelCheckProvider).result?.overall ?? 0);
      context.go(Routes.interests);
    } else {
      LevelCheckFx.revealed = false;
      context.go(levelCheckRoute(ref.read(levelCheckProvider)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            ChunkyBackButton(onPressed: _starting ? () {} : () => context.go(Routes.language)),
            const SizedBox(width: 12),
            Expanded(
              child: ChunkyButton(
                label: _starting ? 'Starting…' : 'Start the check',
                onPressed: _starting ? null : () => _start(beginner: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinkAction("I'm a complete beginner", onPressed: _starting ? () {} : () => _start(beginner: true)),
      ],
    );
  }
}
