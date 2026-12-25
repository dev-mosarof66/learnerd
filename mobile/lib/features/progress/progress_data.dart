import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

// Demo progress data until the backend exists.

/// (day, minutes) for a full week. Screens show it up to today.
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
  const AchievementBadge(this.name, this.icon, this.color, this.tint, {this.streakDays});

  final String name;
  final String icon;
  final Color color;
  final Color tint;

  /// Days in a row that unlock it. Null when the app can't tell yet, so it stays locked.
  final int? streakDays;

  bool unlocked({required int streak}) => streakDays != null && streak >= streakDays!;
}

// TODO(backend): unlock the lesson, word and practice badges once the server records them.
/// A getter, so the colours follow the theme.
List<AchievementBadge> get badges => [
  AchievementBadge('7-day streak', AppIconPaths.flame, AppColors.flame, AppColors.soft(const Color(0xFFFFE2A8)), streakDays: 7),
  AchievementBadge('Perfect lesson', AppIconPaths.star, const Color(0xFF0F8C7E), AppColors.soft(const Color(0xFFBDEBDD))),
  AchievementBadge('Word collector', AppIconPaths.book, AppColors.primaryInk, AppColors.tint300),
  AchievementBadge('Small-talk pro', AppIconPaths.chat, const Color(0xFFE8590C), AppColors.soft(const Color(0xFFFFD3B8))),
  AchievementBadge('IELTS starter', AppIconPaths.target, const Color(0xFFD6336C), AppColors.soft(const Color(0xFFFBC7D8))),
  AchievementBadge('30-day streak', AppIconPaths.trophy, const Color(0xFF2563EB), AppColors.soft(const Color(0xFFC6D7FC)), streakDays: 30),
];
