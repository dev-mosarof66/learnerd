import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/reminders.dart';
import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import '../auth/sign_in_flow.dart';
import '../home/home_api.dart';
import '../notifications/notifications_state.dart';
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

  bool _saving = false;

  /// Schedules (or cancels) the daily notification, then moves on. If the
  /// learner says no to notifications, reminders stay off and they're told
  /// where to turn them on.
  Future<void> _next(TimeOfDay? t) async {
    if (_saving) return;
    setState(() => _saving = true);
    final reminders = ref.read(remindersProvider);
    final o = ref.read(onboardingProvider);
    var saved = t;
    try {
      if (t == null) {
        await reminders.disable();
      } else {
        final result = await reminders.enable(t, title: _title(o.displayName, o.minutesPerDay), body: _body);
        if (result == ReminderResult.denied) {
          saved = null;
          if (mounted) _showDenied(reminders);
        }
      }
    } catch (_) {
      // A reminder that can't be scheduled must not block onboarding.
      saved = null;
    }
    // During onboarding the reminder is saved with the plan instead.
    if (mounted && ref.read(accountIdProvider) != null && isEditing(context)) {
      final api = ref.read(homeApiProvider);
      try {
        await ref.read(authSessionProvider.notifier).run((s) => api.saveReminder(s, saved));
        // The server may be the one sending it: drop the phone's copy again.
        if (saved != null) unawaited(ref.read(pushSyncProvider.notifier).sync());
      } on ApiException catch (e) {
        if (mounted) showApiError(context, e);
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ref.read(onboardingProvider.notifier).setReminder(saved);
    isEditing(context) ? context.pop() : context.push(Routes.referral);
  }

  void _showDenied(Reminders reminders) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Notifications are off for LearNerd, so Sora can\'t remind you. You can turn them on in Settings.'),
        action: SnackBarAction(label: 'Settings', onPressed: reminders.openSettings),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(onboardingProvider);
    final editing = isEditing(context);
    return FlowScaffold(
      top: editing
          ? const TopBar(title: 'Daily reminder')
          : TopBar(onBack: () => goBackOr(context, Routes.schedule), progress: 0.75, trailing: const StepCount(3)),
      bottom: [
        ChunkyButton(
          label: editing ? 'Save reminder' : 'Turn on reminders',
          icon: editing ? AppIcon(AppIconPaths.bellCheck, size: 22, color: AppColors.onBrand, strokeWidth: 2.2) : null,
          onPressed: _saving ? null : () => _next(_time),
        ),
        const SizedBox(height: 4),
        FlowTextLink(editing ? 'Turn off reminders' : 'Not now', expand: true, onPressed: _saving ? null : () => _next(null)),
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

/// The reminder's words: the preview shows exactly what will arrive.
String _title(String name, int minutes) => '$name, your $minutes-minute lesson is ready';
const _body = 'Keep your streak going. Sora saved you a spot.';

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
          boxShadow: const [BoxShadow(color: Color(0x1F4F35C2), offset: Offset(0, 10), blurRadius: 24)],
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
                  Text(_title(name, minutes), style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.35)),
                  const SizedBox(height: 2),
                  Text(_body, style: AppText.small.copyWith(fontWeight: FontWeight.w600, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
