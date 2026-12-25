import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _long = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// This week's days, Monday first. Days in the current streak carry a flame.
class StreakWeekCard extends StatelessWidget {
  const StreakWeekCard({super.key, required this.streak, this.now});

  final int streak;

  /// For tests; the real date otherwise.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final today = now ?? DateTime.now();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(header: true, child: Text('Weekly streak', style: AppText.title)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _Day(
                    index: i,
                    // Day arithmetic in the constructor is safe across clock changes.
                    date: DateTime(today.year, today.month, today.day - (today.weekday - 1) + i).day,
                    ago: today.weekday - 1 - i,
                    // TODO(backend): the real days. Until then the streak is taken to end today.
                    done: today.weekday - 1 - i >= 0 && today.weekday - 1 - i < streak,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.index, required this.date, required this.ago, required this.done});

  final int index;
  final int date;

  /// Days before today; negative when still to come.
  final int ago;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final today = ago == 0;
    final state = done
        ? 'in your streak'
        : ago < 0
        ? 'to come'
        : today
        ? 'not done yet'
        : 'missed';
    return Semantics(
      label: '${_long[index]} $date, ${today ? 'today, ' : ''}$state',
      container: true,
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _short[index],
              style: AppText.small.copyWith(
                fontSize: 12,
                fontWeight: today ? FontWeight.w900 : FontWeight.w800,
                color: today ? AppColors.ink : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? AppColors.amberBg : (ago < 0 ? null : AppColors.divider),
              border: today ? Border.all(color: AppColors.primary, width: 2) : null,
            ),
            child: done
                ? AppIcon(AppIconPaths.flame, size: 19, color: AppColors.flame, strokeWidth: 2, fill: AppColors.yellow)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$date',
                      style: AppText.small.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: today ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
