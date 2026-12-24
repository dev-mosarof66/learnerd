import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

const _modeIcons = {
  LearningMode.everyday: AppIconPaths.chat,
  LearningMode.academic: AppIconPaths.cap,
  LearningMode.professional: AppIconPaths.brief,
  LearningMode.ielts: AppIconPaths.target,
};

/// Pick the one learning mode to start with.
class ChooseModeScreen extends ConsumerWidget {
  const ChooseModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final name = o.name.trim();

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(steps: 2, back: false),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ScreenTitle(
                          eyebrow: name.isEmpty ? 'Nice to meet you' : 'Nice to meet you, $name',
                          line1: 'What do you need',
                          line2: 'English for?',
                          sub: 'Professional English is open now. More modes are on the way.',
                        ),
                      ),
                      const SizedBox(height: 28),
                      Semantics(
                        label: 'Learning mode',
                        child: Column(
                          children: [
                            for (final m in LearningMode.ordered) ...[
                              if (m != LearningMode.ordered.first) const SizedBox(height: 12),
                              _ModeCard(
                                mode: m,
                                selected: o.mode == m,
                                onTap: m.available ? () => ref.read(onboardingProvider.notifier).setMode(m) : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                child: Row(
                  children: [
                    ChunkyBackButton(onPressed: () => context.go(Routes.name)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ChunkyButton(label: 'Continue', onPressed: o.mode == null ? null : () => context.go(Routes.levelCheck)),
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.selected, required this.onTap});

  final LearningMode mode;
  final bool selected;

  /// Null for an upcoming mode, which can't be picked yet.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final upcoming = onTap == null;
    final bd = selected ? AppColors.primaryEdge : AppColors.border;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: !upcoming,
      enabled: !upcoming,
      label: '${mode.title}. ${mode.blurb}${upcoming ? '. Upcoming' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: upcoming ? 0.55 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            constraints: const BoxConstraints(minHeight: 78),
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.tint50 : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: bd, width: 2),
              boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                IconBadge(_modeIcons[mode]!, color: mode.color, background: mode.tint, size: 50, iconSize: 26, radius: 15),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mode.title, style: AppText.title),
                      const SizedBox(height: 2),
                      Text(mode.blurb, style: AppText.small.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (upcoming)
                  TagChip('Upcoming', color: AppColors.muted, background: AppColors.tint50)
                else
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? AppColors.primaryEdge : AppColors.soft(const Color(0xFFD3E0E2)), width: 2),
                    ),
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? AppColors.primary : Colors.transparent),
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
