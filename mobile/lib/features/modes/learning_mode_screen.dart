import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../progress/weekly_review_screen.dart' show ChoicePill;

/// Icon for each mode (same as the mode picker).
const modeIcons = {
  LearningMode.everyday: AppIconPaths.chat,
  LearningMode.academic: AppIconPaths.cap,
  LearningMode.professional: AppIconPaths.brief,
  LearningMode.ielts: AppIconPaths.target,
};

/// Demo levels kept per mode (each mode has its own level and path).
/// The active mode shows the learner's current level instead.
const _demoModeLevels = {
  LearningMode.everyday: 'A2',
  LearningMode.academic: 'Not started',
  LearningMode.professional: 'B1',
  LearningMode.ielts: 'Not started',
};

const _paces = ['Gentle', 'Balanced', 'Push me'];
const _goals = [5, 10, 15, 20];

/// Learning mode (design board "LearningPrefs", restyled): pick the one
/// active mode, daily goal and pace.
class LearningModeScreen extends ConsumerStatefulWidget {
  const LearningModeScreen({super.key});

  @override
  ConsumerState<LearningModeScreen> createState() => _LearningModeScreenState();
}

class _LearningModeScreenState extends ConsumerState<LearningModeScreen> {
  late LearningMode _mode = ref.read(learnerProvider).activeMode;
  late int _goal = ref.read(onboardingProvider).minutesPerDay;
  int _pace = 1;

  String _levelFor(Learner l, LearningMode m) => !m.available ? 'Upcoming' : (m == l.activeMode ? l.level : _demoModeLevels[m]!);

  void _save() {
    final learner = ref.read(learnerProvider);
    final changed = _mode != learner.activeMode;
    if (changed) ref.read(learnerProvider.notifier).switchMode(_mode);
    ref.read(onboardingProvider.notifier).setSchedule(minutes: _goal);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
    messenger?.showSnackBar(
      SnackBar(
        content: Text(changed ? 'Switched to ${_mode.title}. Your ${learner.activeMode.short} progress is kept.' : 'Changes saved.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final learner = ref.watch(learnerProvider);
    final level = _levelFor(learner, _mode);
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
                    Semantics(header: true, child: Text('Learning mode', style: AppText.h1)),
                    const SizedBox(height: 6),
                    Text(
                      'Professional English is open now. Everyday, Academic and IELTS are on the way, each with its own level and path.',
                      style: AppText.small.copyWith(height: 1.45),
                    ),
                    const _Label('MODE'),
                    _ModeGrid(
                      selected: _mode,
                      active: learner.activeMode,
                      levelFor: (m) => _levelFor(learner, m),
                      onPick: (m) => setState(() => _mode = m),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _mode == learner.activeMode
                          ? 'This is your active mode. Your level carries over week to week.'
                          : 'Switching pauses ${learner.activeMode.short} where you left it. Next week\'s plan is rebuilt for ${_mode.short}.',
                      style: AppText.small.copyWith(fontSize: 13, height: 1.45),
                    ),
                    const _Label('DAILY GOAL'),
                    Row(
                      children: [
                        for (var i = 0; i < _goals.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: ChoicePill(
                              label: '${_goals[i]} min',
                              selected: _goal == _goals[i],
                              onTap: () => setState(() => _goal = _goals[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const _Label('HOW FAST SHOULD YOUR PLAN PUSH?'),
                    Row(
                      children: [
                        for (var i = 0; i < _paces.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: ChoicePill(label: _paces[i], selected: _pace == i, onTap: () => setState(() => _pace = i)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      color: AppColors.tint50,
                      borderColor: AppColors.tint50,
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  level == 'Not started' ? '${_mode.short} · not started' : '${_mode.short} level $level',
                                  style: AppText.body.copyWith(fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  level == 'Not started' ? 'A short level check sets your start' : 'From your check + 2 weekly tests',
                                  style: AppText.small.copyWith(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          ChunkyButton(
                            label: level == 'Not started' ? 'Take check' : 'Retake check',
                            style: ChunkyStyle.outline,
                            expand: false,
                            height: 44,
                            fontSize: 13,
                            onPressed: () => context.push(Routes.levelCheck),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 20),
                child: ChunkyButton(label: 'Save changes', onPressed: _save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
    child: Semantics(
      header: true,
      child: Text(text, style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 0.6, color: AppColors.muted)),
    ),
  );
}

class _ModeGrid extends StatelessWidget {
  const _ModeGrid({required this.selected, required this.active, required this.levelFor, required this.onPick});

  final LearningMode selected;
  final LearningMode active;
  final String Function(LearningMode) levelFor;
  final ValueChanged<LearningMode> onPick;

  @override
  Widget build(BuildContext context) {
    final modes = LearningMode.ordered;
    Widget tile(LearningMode m) =>
        _ModeTile(mode: m, selected: m == selected, active: m == active, level: levelFor(m), onTap: m.available ? () => onPick(m) : null);
    return Column(
      children: [
        for (var r = 0; r < modes.length; r += 2) ...[
          if (r > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(modes[r])),
                const SizedBox(width: 10),
                Expanded(child: r + 1 < modes.length ? tile(modes[r + 1]) : const SizedBox.shrink()),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.mode, required this.selected, required this.active, required this.level, required this.onTap});

  final LearningMode mode;
  final bool selected;
  final bool active;
  final String level;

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
      label: upcoming
          ? '${mode.title}, ${mode.blurb}. Upcoming'
          : '${mode.title}, ${mode.blurb}. Level: $level${active ? '. Active mode' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: upcoming ? 0.55 : 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected ? AppColors.tint50 : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: bd, width: 2),
                boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(modeIcons[mode]!, color: Colors.white, background: mode.color, size: 38, iconSize: 21),
                      const Spacer(),
                      if (active) TagChip('Active', color: AppColors.greenDark, background: AppColors.greenBg),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(mode.short, style: AppText.body.copyWith(fontWeight: FontWeight.w900)),
                  Text(
                    level,
                    style: AppText.small.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: upcoming ? AppColors.muted : mode.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
