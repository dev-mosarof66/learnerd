import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

/// Onboarding step 2: the language the learner comes to English from.
/// With `?edit=1` it returns to where it was opened from.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key, this.editing = false});

  final bool editing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final name = o.name.trim();
    final languages = [...NativeLanguage.values.where((l) => l.available), ...NativeLanguage.values.where((l) => !l.available)];

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              editing ? TopBar(title: 'Language', onBack: () => context.pop()) : const TopBar(steps: 2, back: false),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ScreenTitle(
                          line1: name.isEmpty ? 'What language do you speak?' : '$name, what language do you speak?',
                          sub: 'We explain new English words and rules in it. Bangla is open now.',
                        ),
                      ),
                      const SizedBox(height: 28),
                      Semantics(
                        label: 'Your language',
                        child: Column(
                          children: [
                            for (final l in languages) ...[
                              if (l != languages.first) const SizedBox(height: 12),
                              _LanguageCard(
                                language: l,
                                selected: o.language == l,
                                onTap: l.available ? () => ref.read(onboardingProvider.notifier).setLanguage(l) : null,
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
                child: editing
                    ? ChunkyButton(label: 'Save', onPressed: () => context.pop())
                    : Row(
                        children: [
                          ChunkyBackButton(onPressed: () => context.go(Routes.name)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChunkyButton(label: 'Continue', onPressed: () => context.go(Routes.levelCheck)),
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

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.language, required this.selected, required this.onTap});

  final NativeLanguage language;
  final bool selected;

  /// Null for an upcoming language, which can't be picked yet.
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
      label: '${language.english}${upcoming ? '. Upcoming' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: upcoming ? 0.55 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.tint50 : AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpace.radiusCard),
              border: Border.all(color: bd, width: bd == AppColors.border ? 1.5 : 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(language.native, style: AppText.title),
                      if (language.native != language.english) ...[
                        const SizedBox(height: 2),
                        Text(language.english, style: AppText.small.copyWith(fontWeight: FontWeight.w600)),
                      ],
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
                      border: Border.all(color: selected ? AppColors.primaryEdge : AppColors.border, width: 2),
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
