import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';

/// Topics Sora builds examples, articles and recommendations around.
const interestTopics = [
  'Technology', 'Business', 'Travel', 'Movies & TV', 'Music', 'Sports', 'Food', 'Science', //
  'Health', 'Gaming', 'News', 'Books', 'Career growth', 'Fashion', 'Nature',
];

/// How the learner likes to learn (stored with the interests).
const learningStyles = ['Short videos', 'Reading', 'Podcasts', 'Games & quizzes', 'Speaking practice'];

/// Icon and colour for each topic and learning style.
const _look = <String, (String, Color)>{
  'Technology': (AppIconPaths.laptop, Color(0xFF2563EB)),
  'Business': (AppIconPaths.brief, Color(0xFF6C47FF)),
  'Travel': (AppIconPaths.pin, Color(0xFFE8590C)),
  'Movies & TV': (AppIconPaths.tv, Color(0xFFD6336C)),
  'Music': (AppIconPaths.music, Color(0xFF7C3AED)),
  'Sports': (AppIconPaths.ball, Color(0xFF15804F)),
  'Food': (AppIconPaths.bowl, Color(0xFFD97706)),
  'Science': (AppIconPaths.flask, Color(0xFF0F8C7E)),
  'Health': (AppIconPaths.heart, Color(0xFFE03131)),
  'Gaming': (AppIconPaths.gamepad, Color(0xFF4F46E5)),
  'News': (AppIconPaths.news, Color(0xFF475569)),
  'Books': (AppIconPaths.book, Color(0xFFB45309)),
  'Career growth': (AppIconPaths.growth, Color(0xFF15804F)),
  'Fashion': (AppIconPaths.shirt, Color(0xFFDB2777)),
  'Nature': (AppIconPaths.leaf, Color(0xFF2F9E44)),
  'Short videos': (AppIconPaths.shortVideo, Color(0xFFE8590C)),
  'Reading': (AppIconPaths.reading, Color(0xFF2563EB)),
  'Podcasts': (AppIconPaths.headphones, Color(0xFF7C3AED)),
  'Games & quizzes': (AppIconPaths.quiz, Color(0xFF0F8C7E)),
  'Speaking practice': (AppIconPaths.mic, Color(0xFFD6336C)),
};

const _minTopics = 3;

/// Board "Interests" (customise 1 of 4).
class InterestsScreen extends ConsumerWidget {
  const InterestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(onboardingProvider).interests;
    final notifier = ref.read(onboardingProvider.notifier);
    final topicCount = interestTopics.where(picked.contains).length;
    final editing = isEditing(context);

    // Three tiles a row; a short last row keeps the same tile width.
    Widget grid(List<String> items) => Column(
      children: [
        for (var r = 0; r < items.length; r += 3) ...[
          if (r > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = r; c < r + 3; c++) ...[
                  if (c > r) const SizedBox(width: 10),
                  Expanded(
                    child: c < items.length
                        ? _InterestTile(
                            label: items[c],
                            look: _look[items[c]]!,
                            selected: picked.contains(items[c]),
                            onTap: () => notifier.toggleInterest(items[c]),
                          )
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );

    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.levelResult), progress: 0.25, trailing: const StepCount(1)),
      bottom: [
        if (topicCount < _minTopics)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Pick ${_minTopics - topicCount} more ${_minTopics - topicCount == 1 ? 'topic' : 'topics'}',
              style: AppText.small.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ChunkyButton(
          label: editing ? 'Save' : 'Continue',
          onPressed: topicCount < _minTopics ? null : () => editing ? context.pop() : context.push(Routes.schedule),
        ),
      ],
      children: [
        const FlowTitle(
          line1: 'What are you',
          line2: 'into?',
          sub: 'Sora picks topics, examples and articles around these. Choose 3 or more.',
        ),
        const SizedBox(height: 24),
        grid(interestTopics),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(header: true, child: Text('How do you like to learn?', style: AppText.title)),
        ),
        const SizedBox(height: 14),
        grid(learningStyles),
      ],
    );
  }
}

/// A topic tile: coloured duotone icon over the label; picked tiles turn
/// violet with a tick in the corner.
class _InterestTile extends StatelessWidget {
  const _InterestTile({required this.label, required this.look, required this.selected, required this.onTap});

  final String label;
  final (String, Color) look;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = look;
    final ink = AppColors.readable(color);
    final bd = selected ? AppColors.violet : AppColors.border;
    return Semantics(
      button: true,
      checked: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 96),
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.soft(const Color(0xFFF4F1FF)) : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bd, width: 2),
            boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: AppColors.dark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: AppIcon(icon, size: 24, color: ink, strokeWidth: 2.3),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: AppText.small.copyWith(
                      fontSize: 13.5,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                      color: selected ? AppColors.violetEdge : AppColors.ink,
                    ),
                  ),
                ],
              ),
              Positioned(
                top: -8,
                right: -2,
                child: AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.violet, shape: BoxShape.circle),
                    child: const AppIcon(AppIconPaths.check, size: 13, color: Colors.white, strokeWidth: 3.4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
