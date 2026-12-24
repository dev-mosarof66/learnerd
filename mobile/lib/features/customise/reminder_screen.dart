import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import '../plan/plan_summary.dart';
import 'choice_widgets.dart';

class _Slot {
  const _Slot(this.name, this.time, this.color, this.icon);

  final String name;
  final TimeOfDay time;
  final Color color;
  final String icon;
}

List<_Slot> get _slots => [
  const _Slot('Morning', TimeOfDay(hour: 7, minute: 30), Color(0xFFE0A01F), AppIconPaths.sunrise),
  const _Slot('Lunch break', TimeOfDay(hour: 12, minute: 30), Color(0xFFE8590C), AppIconPaths.clock),
  _Slot('Evening', const TimeOfDay(hour: 20, minute: 0), AppColors.primaryInk, AppIconPaths.moon),
  const _Slot('Before bed', TimeOfDay(hour: 22, minute: 0), Color(0xFF2563EB), AppIconPaths.bed),
];

/// Board "Reminder" (customise 3 of 4): a daily reminder time.
class ReminderScreen extends ConsumerStatefulWidget {
  const ReminderScreen({super.key});

  @override
  ConsumerState<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends ConsumerState<ReminderScreen> {
  late TimeOfDay _time = ref.read(onboardingProvider).reminder ?? _slots[2].time;

  bool get _isCustom => !_slots.any((s) => s.time == _time);

  Future<void> _pickOther() async {
    final t = await showTimePicker(context: context, initialTime: _time, helpText: 'Remind me at');
    if (t != null) setState(() => _time = t);
  }

  void _next(TimeOfDay? t) {
    ref.read(onboardingProvider.notifier).setReminder(t);
    // TODO(notifications): ask for notification permission and schedule the daily reminder.
    isEditing(context) ? context.pop() : context.push(Routes.referral);
  }

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(onboardingProvider);
    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.schedule), progress: 0.75, trailing: const StepCount(3)),
      bottom: [
        ChunkyButton(label: 'Turn on reminders', onPressed: () => _next(_time)),
        const SizedBox(height: 4),
        FlowTextLink('Not now', expand: true, onPressed: () => _next(null)),
      ],
      children: [
        const FlowTitle(line1: 'When should Sora', line2: 'remind you?', sub: "Pick the time you're most likely to practise."),
        const SizedBox(height: 26),
        Semantics(
          container: true,
          label: 'Reminder time',
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 100,
            children: [
              for (final s in _slots)
                ChoiceTile(
                  selected: s.time == _time,
                  semanticLabel: '${s.name}, ${formatTime(s.time)}',
                  onTap: () => setState(() => _time = s.time),
                  radius: 18,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  alignment: Alignment.topLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppIcon(s.icon, size: 26, color: s.color),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(formatTime(s.time), style: AppText.title, maxLines: 1),
                          Text(s.name, style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, height: 1.3), maxLines: 1),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: FlowLabel('Preview')),
            Semantics(
              button: true,
              label: _isCustom ? 'Reminder at ${formatTime(_time)}. Choose another time' : 'Choose another time',
              excludeSemantics: true,
              child: TextButton.icon(
                onPressed: _pickOther,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: AppColors.primaryInk,
                  backgroundColor: _isCustom ? selectedTileBg : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: _isCustom ? BorderSide(color: AppColors.primaryEdge, width: 2) : BorderSide.none,
                  ),
                ),
                icon: AppIcon(AppIconPaths.clock, size: 18, color: AppColors.primaryInk),
                label: Text(
                  _isCustom ? formatTime(_time) : 'Other time',
                  style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _NotificationPreview(name: o.displayName, minutes: o.minutesPerDay, time: formatTime(_time)),
      ],
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  const _NotificationPreview({required this.name, required this.minutes, required this.time});

  final String name;
  final int minutes;
  final String time;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800);
    return Semantics(
      container: true,
      label: 'Notification preview',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x1F00A897), offset: Offset(0, 10), blurRadius: 24)],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App-icon spot: the droplet icon.
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: const SizedBox(width: 38, height: 38, child: SoraDroplet(size: 38)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('LearNerd', style: muted)),
                      Text(time, style: muted),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$name, your $minutes-minute lesson is ready',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.35),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Keep your streak going. Sora saved you a spot.',
                    style: AppText.small.copyWith(fontWeight: FontWeight.w600, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
