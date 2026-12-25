import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import 'plan_state.dart';
import 'plan_summary.dart';

const _mic = AppIconPaths.mic;
const _adapt = AppIconPaths.adapt;
const _bell = AppIconPaths.bell;
const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Board "PlanReady": week 1 at a glance. Opened from Profile.
class PlanReadyScreen extends ConsumerWidget {
  const PlanReadyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final plan = builtPlan(ref.watch(planBuildProvider));
    final items = plan == null ? weekOnePlan(o) : planItems(plan);
    return FlowScaffold(
      bodyPadding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      bottom: [
        // Opened from Profile ("My plan"); onboarding goes to the forecast instead.
        ChunkyButton(label: 'Done', onPressed: () => goBackOr(context, Routes.profile)),
      ],
      children: [
        _PlanHeader(o: o, title: plan?.title ?? 'Foundations'),
        const SizedBox(height: 22),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: FlowLabel('This week')),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [for (var i = 0; i < items.length; i++) _PlanRow(index: i + 1, item: items[i], first: i == 0)],
          ),
        ),
        const SizedBox(height: 22),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                child: _Perk(icon: _mic, color: Color(0xFFE8590C), label: 'Speaking feedback'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Perk(icon: _adapt, color: AppColors.primaryInk, label: 'Plan adapts weekly'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Perk(
                  icon: _bell,
                  color: const Color(0xFF2563EB),
                  label: o.reminder == null ? 'Reminders off' : '${formatTime(o.reminder!)} reminder',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.o, required this.title});

  final String title;

  final OnboardingData o;

  @override
  Widget build(BuildContext context) {
    final days = o.activeDays;
    var n = 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16, bottom: 6),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: const Alignment(-0.5, -0.87),
              end: const Alignment(0.5, 0.87),
              colors: const [Color(0xFF8466FF), AppColors.hero, AppColors.heroDeep],
              stops: const [0, 0.55, 1],
            ),
            boxShadow: const [BoxShadow(color: Color(0xFF3D2A9E), offset: Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your first week', style: AppText.eyebrow.copyWith(color: const Color(0xFFFFD36B))),
              const SizedBox(height: 4),
              Padding(
                padding: EdgeInsets.zero,
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppText.h1.copyWith(color: Colors.white, height: 1.15)),
                ),
              ),
              const SizedBox(height: 2),
              Text('${o.modeOrDefault.title} · ${o.levelShort}', style: AppText.small.copyWith(color: AppColors.heroSoft)),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Semantics(
                        label: days[i] ? '${_dayNames[i]}, lesson ${n + 1}' : '${_dayNames[i]}, rest day',
                        excludeSemantics: true,
                        child: Column(
                          children: [
                            Text(
                              _dayLetters[i],
                              style: AppText.small.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: days[i] ? Colors.white : const Color(0xFFB9A8FF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: days[i] ? AppColors.yellow : Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                days[i] ? '${++n}' : '·',
                                style: AppText.small.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: days[i] ? AppColors.ink : const Color(0xFFB9A8FF),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.index, required this.item, required this.first});

  final int index;
  final PlanItem item;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.soft(const Color(0xFFF1EEF9)), width: 2)),
            ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.tint50, borderRadius: BorderRadius.circular(12)),
            child: Text(
              '$index',
              style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.25)),
                Text(item.detail, style: AppText.small.copyWith(fontSize: 13, height: 1.35)),
                if (item.note case final note?) ...[
                  const SizedBox(height: 3),
                  Text(note, style: AppText.small.copyWith(fontSize: 13, height: 1.35, color: AppColors.ink)),
                ],
              ],
            ),
          ),
          if (item.tag != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: item.tagBackground, borderRadius: BorderRadius.circular(8)),
              child: Text(
                item.tag!,
                style: AppText.small.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: item.tagColor == null ? null : AppColors.readable(item.tagColor!),
                  height: 1.2,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.color, required this.label});

  final String icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border, width: 2),
    ),
    child: Column(
      children: [
        AppIcon(icon, size: 22, color: color),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.25),
        ),
      ],
    ),
  );
}
