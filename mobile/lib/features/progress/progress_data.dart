import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

// Demo progress data until the backend exists.

/// (day, minutes) for this week. The last one is today.
const weekMinutes = [('Mon', 12), ('Tue', 15), ('Wed', 9), ('Thu', 18), ('Fri', 15), ('Sat', 6), ('Sun', 21)];

/// (skill, percent, colour)
final skillScores = [
  ('Grammar', 85, AppColors.primary),
  ('Vocabulary', 78, const Color(0xFF2563EB)),
  ('Listening', 72, const Color(0xFF0F8C7E)),
  ('Speaking', 64, const Color(0xFFE8590C)),
];

@immutable
class AchievementBadge {
  const AchievementBadge(this.name, this.icon, this.color, this.tint, {this.progress});

  final String name;
  final String icon;
  final Color color;
  final Color tint;

  /// Null when earned, otherwise "6 / 10".
  final String? progress;

  bool get earned => progress == null;
}

final badges = [
  AchievementBadge('7-day streak', AppIconPaths.flame, AppColors.flame, AppColors.soft(const Color(0xFFFFE2A8))),
  AchievementBadge('Perfect lesson', AppIconPaths.star, const Color(0xFF0F8C7E), AppColors.soft(const Color(0xFFBDEBDD))),
  AchievementBadge('Word collector', AppIconPaths.book, AppColors.primaryInk, AppColors.tint300),
  AchievementBadge(
    'Small-talk pro',
    AppIconPaths.chat,
    const Color(0xFFE8590C),
    AppColors.soft(const Color(0xFFFFD3B8)),
    progress: '6 / 10',
  ),
  AchievementBadge(
    'IELTS starter',
    AppIconPaths.target,
    const Color(0xFFD6336C),
    AppColors.soft(const Color(0xFFFBC7D8)),
    progress: '1 / 5',
  ),
  AchievementBadge(
    '30-day streak',
    AppIconPaths.trophy,
    const Color(0xFF2563EB),
    AppColors.soft(const Color(0xFFC6D7FC)),
    progress: '8 / 30',
  ),
];

/// (title, progress text, percent)
const milestones = [
  ('Finish your first week', 'Day 7 test passed', 100),
  ('Reach B2 in Professional', 'B1 · 62%', 62),
  ('Learn 500 words', '318 / 500', 64),
  ('Speak for 60 minutes', '22 / 60 min', 37),
];
