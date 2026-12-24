import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import 'choice_widgets.dart';

const _days = [
  ('M', 'Monday'),
  ('T', 'Tuesday'),
  ('W', 'Wednesday'),
  ('T', 'Thursday'),
  ('F', 'Friday'),
  ('S', 'Saturday'),
  ('S', 'Sunday'),
];
const _minutes = [(5, 'Light'), (10, 'Regular'), (15, 'Steady'), (20, 'Serious'), (30, 'Intense'), (45, 'Intensive')];
const _calendar = AppIconPaths.calendar;

/// Board "Schedule" (customise 2 of 4): practice days and minutes a day.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  // The session keeps a count of days; which days is local until the backend
  // stores it. Start from the first N days of the week.
  late final Set<int> _picked = {for (var i = 0; i < ref.read(onboardingProvider).daysPerWeek.clamp(0, 7); i++) i};

  void _toggle(int i) {
    setState(() => _picked.contains(i) ? _picked.remove(i) : _picked.add(i));
    if (_picked.isNotEmpty) ref.read(onboardingProvider.notifier).setSchedule(days: _picked.length);
  }

  @override
  Widget build(BuildContext context) {
    final mins = ref.watch(onboardingProvider).minutesPerDay;
    final n = _picked.length;
    final editing = isEditing(context);
    final daysText = n == 7 ? 'Every day' : (n == 0 ? 'Pick at least one day' : '$n ${n == 1 ? 'day' : 'days'} a week');
    final lessons = '$n ${n == 1 ? 'lesson' : 'lessons'} a week';

    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.interests), progress: 0.5, trailing: const StepCount(2)),
      bottom: [
        ChunkyButton(
          label: editing ? 'Save' : 'Continue',
          onPressed: n == 0 ? null : () => editing ? context.pop() : context.push(Routes.reminder),
        ),
      ],
      children: [
        const FlowTitle(line1: 'How often can', line2: 'you practise?'),
        const SizedBox(height: 28),
        const FlowLabel('Days each week'),
        const SizedBox(height: 10),
        Semantics(
          container: true,
          label: 'Practice days',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < _days.length; i++)
                Flexible(
                  child: TogglePill(
                    label: _days[i].$1,
                    semanticLabel: _days[i].$2,
                    selected: _picked.contains(i),
                    onTap: () => _toggle(i),
                    width: 44,
                    height: 52,
                    radius: 14,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            daysText,
            style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: n == 0 ? AppColors.red : AppColors.primaryInk),
          ),
        ),
        const SizedBox(height: 26),
        const FlowLabel('Minutes each day'),
        const SizedBox(height: 10),
        Semantics(
          container: true,
          label: 'Minutes each day',
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 88,
            children: [
              for (final (m, label) in _minutes)
                ChoiceTile(
                  selected: m == mins,
                  semanticLabel: '$m minutes, $label',
                  onTap: () => ref.read(onboardingProvider.notifier).setSchedule(minutes: m),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$m min', style: AppText.h1.copyWith(fontSize: 22)),
                      const SizedBox(height: 2),
                      Text(label, style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBadge(
                _calendar,
                size: 40,
                iconSize: 22,
                radius: 12,
                color: const Color(0xFFC98A00),
                background: AppColors.soft(const Color(0xFFFFF4DA)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'About ${n * mins} minutes a week.\n',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      TextSpan(
                        text: 'Sora plans $lessons, plus a short test at the end of each week.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                  style: AppText.body.copyWith(height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
