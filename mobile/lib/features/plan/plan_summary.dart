import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../state/session.dart';

/// Read-only views of [OnboardingData] used by the plan screens, with the
/// design's demo values when an answer is still missing.
extension OnboardingView on OnboardingData {
  String get displayName => name.isEmpty ? 'Sam' : name;
  LearningMode get modeOrDefault => mode ?? LearningMode.professional;
  int get scoreOrDefault => levelScore ?? 62;

  /// "B1" or "Band 6.5".
  String get levelShort => levelLabel(modeOrDefault, scoreOrDefault);

  /// "Intermediate", or "Estimated band" for IELTS.
  String get levelName => _cefrNames[levelShort] ?? 'Estimated band';

  /// "B1 Intermediate · 62%".
  String get levelLong {
    final l = levelShort;
    final name = _cefrNames[l];
    return name == null ? '$l · $scoreOrDefault%' : '$l $name · $scoreOrDefault%';
  }

  /// The practice days, Monday first (the schedule keeps a count only).
  List<bool> get activeDays => List.generate(7, (i) => i < daysPerWeek);

  /// "Mon to Fri, 10 min".
  String get scheduleText => '${daysSummary(daysPerWeek)}, $minutesPerDay min';

  String get reminderText => reminder == null ? 'Off' : formatTime(reminder!);
}

const _cefrNames = {
  'A1': 'Beginner',
  'A2': 'Elementary',
  'B1': 'Intermediate',
  'B2': 'Upper intermediate',
  'C1': 'Advanced',
  'C2': 'Proficient',
};

/// "8:00 PM".
String formatTime(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

String daysSummary(int n) => switch (n) {
  7 => 'Every day',
  5 => 'Mon to Fri',
  1 => '1 day a week',
  _ => '$n days a week',
};

/// One row in "This week".
class PlanItem {
  const PlanItem(this.title, this.detail, {this.tag, this.tagColor, this.tagBackground});

  final String title;
  final String detail;
  final String? tag;
  final Color? tagColor;
  final Color? tagBackground;
}

/// Demo week-1 lessons for each mode: (title, skill).
const _lessons = {
  LearningMode.professional: [
    ('Introduce yourself at work', 'Speaking'),
    ('Past simple for status updates', 'Grammar'),
    ('Polite emails that get replies', 'Writing'),
    ('Small talk before meetings', 'Listening'),
    ('Useful phrases for meetings', 'Vocabulary'),
  ],
  LearningMode.everyday: [
    ('Greetings and small talk', 'Speaking'),
    ('Ordering food and drinks', 'Vocabulary'),
    ('Texting friends naturally', 'Writing'),
    ('Asking for directions', 'Listening'),
    ('Present simple for routines', 'Grammar'),
  ],
  LearningMode.academic: [
    ('Introducing yourself in class', 'Speaking'),
    ('Following a short lecture', 'Listening'),
    ('Linking words for essays', 'Writing'),
    ('Academic word list: set 1', 'Vocabulary'),
    ('The passive in reports', 'Grammar'),
  ],
  LearningMode.ielts: [
    ('Speaking Part 1: about you', 'Speaking'),
    ('Listening Section 1', 'Listening'),
    ('Task 1: describing a chart', 'Writing'),
    ('Skimming and scanning', 'Reading'),
    ('Band-boosting vocabulary', 'Vocabulary'),
  ],
};

/// Week 1: one item per practice day, a check-in on day 3 and a test last.
/// TODO(backend): the plan comes from the plan service.
List<PlanItem> weekOnePlan(OnboardingData o) {
  final n = o.daysPerWeek.clamp(1, 7);
  final lessons = _lessons[o.modeOrDefault]!;
  final min = o.minutesPerDay;
  var next = 0;
  return [
    for (var i = 0; i < n; i++)
      if (i == n - 1)
        PlanItem(
          'Week 1 test',
          '$min min · all skills',
          tag: 'Builds week 2',
          tagColor: const Color(0xFF7A5200),
          tagBackground: AppColors.soft(const Color(0xFFFFF4DA)),
        )
      else if (i == 2 && n >= 4)
        PlanItem(
          'Quick check-in',
          '5 questions',
          tag: 'Tunes your plan',
          tagColor: const Color(0xFF0B6B60),
          tagBackground: AppColors.soft(const Color(0xFFE3F5F2)),
        )
      else
        () {
          final l = lessons[next++ % lessons.length];
          return PlanItem(l.$1, '$min min · ${l.$2}');
        }(),
  ];
}
