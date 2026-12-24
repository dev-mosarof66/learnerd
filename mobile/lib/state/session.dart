import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';

/// What the learner tells us before and just after signing in. Held on the
/// device as a guest session until sign-in links it to an account.
@immutable
class OnboardingData {
  const OnboardingData({
    this.name = '',
    this.mode = LearningMode.launch,
    this.levelScore,
    this.interests = const {},
    this.daysPerWeek = 5,
    this.minutesPerDay = 15,
    this.reminder = const TimeOfDay(hour: 20, minute: 0),
    this.referral,
    this.phone,
    this.planBuilt = false,
  });

  final String name;
  final LearningMode? mode;

  /// Level-check result, 0..100.
  final int? levelScore;
  final Set<String> interests;
  final int daysPerWeek;
  final int minutesPerDay;
  final TimeOfDay? reminder;
  final String? referral;
  final String? phone;

  /// The plan was built before sign-in, so sign-in saves it.
  final bool planBuilt;

  OnboardingData copyWith({
    String? name,
    LearningMode? mode,
    int? levelScore,
    Set<String>? interests,
    int? daysPerWeek,
    int? minutesPerDay,
    TimeOfDay? reminder,
    bool clearReminder = false,
    String? referral,
    String? phone,
    bool? planBuilt,
  }) => OnboardingData(
    name: name ?? this.name,
    mode: mode ?? this.mode,
    levelScore: levelScore ?? this.levelScore,
    interests: interests ?? this.interests,
    daysPerWeek: daysPerWeek ?? this.daysPerWeek,
    minutesPerDay: minutesPerDay ?? this.minutesPerDay,
    reminder: clearReminder ? null : (reminder ?? this.reminder),
    referral: referral ?? this.referral,
    phone: phone ?? this.phone,
    planBuilt: planBuilt ?? this.planBuilt,
  );
}

class OnboardingNotifier extends Notifier<OnboardingData> {
  @override
  OnboardingData build() => const OnboardingData();

  void setName(String v) => state = state.copyWith(name: v.trim());
  void setMode(LearningMode v) => state = state.copyWith(mode: v);
  void setLevelScore(int v) => state = state.copyWith(levelScore: v);
  void toggleInterest(String v) {
    final s = {...state.interests};
    s.contains(v) ? s.remove(v) : s.add(v);
    state = state.copyWith(interests: s);
  }

  void setSchedule({int? days, int? minutes}) => state = state.copyWith(daysPerWeek: days, minutesPerDay: minutes);
  void setReminder(TimeOfDay? t) => state = t == null ? state.copyWith(clearReminder: true) : state.copyWith(reminder: t);
  void setReferral(String v) => state = state.copyWith(referral: v);
  void setPhone(String v) => state = state.copyWith(phone: v);
  void markPlanBuilt() => state = state.copyWith(planBuilt: true);
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, OnboardingData>(OnboardingNotifier.new);

/// CEFR-style level for a level-check score. IELTS shows a band instead.
String levelLabel(LearningMode mode, int score) {
  if (mode == LearningMode.ielts) {
    final band = (3.5 + score / 100 * 5).clamp(3.5, 8.5);
    return 'Band ${(band * 2).round() / 2}';
  }
  const cuts = [(20, 'A1'), (40, 'A2'), (60, 'B1'), (75, 'B2'), (90, 'C1')];
  for (final (max, label) in cuts) {
    if (score < max) return label;
  }
  return 'C2';
}

/// The signed-in learner. Demo values until the backend exists.
@immutable
class Learner {
  const Learner({
    required this.name,
    required this.activeMode,
    required this.level,
    required this.levelNumber,
    required this.xp,
    required this.xpForNext,
    required this.streak,
    required this.week,
    required this.day,
  });

  final String name;
  final LearningMode activeMode;

  /// e.g. "B1" or "Band 5.0".
  final String level;
  final int levelNumber;
  final int xp;
  final int xpForNext;
  final int streak;
  final int week;
  final int day;

  Learner copyWith({LearningMode? activeMode, String? name}) => Learner(
    name: name ?? this.name,
    activeMode: activeMode ?? this.activeMode,
    level: level,
    levelNumber: levelNumber,
    xp: xp,
    xpForNext: xpForNext,
    streak: streak,
    week: week,
    day: day,
  );
}

class LearnerNotifier extends Notifier<Learner> {
  @override
  Learner build() {
    final o = ref.read(onboardingProvider);
    return Learner(
      name: o.name.isEmpty ? 'Sam' : o.name,
      activeMode: o.mode ?? LearningMode.professional,
      level: 'B1',
      levelNumber: 4,
      xp: 425,
      xpForNext: 700,
      streak: 8,
      week: 2,
      day: 4,
    );
  }

  /// One active mode at a time; each mode keeps its own level and path.
  void switchMode(LearningMode m) => state = state.copyWith(activeMode: m);
}

final learnerProvider = NotifierProvider<LearnerNotifier, Learner>(LearnerNotifier.new);

/// App preferences from Settings.
@immutable
class AppPrefs {
  const AppPrefs({this.themeMode = ThemeMode.system, this.sound = true, this.explanationLanguage = 'বাংলা'});

  final ThemeMode themeMode;
  final bool sound;
  final String explanationLanguage;

  AppPrefs copyWith({ThemeMode? themeMode, bool? sound}) =>
      AppPrefs(themeMode: themeMode ?? this.themeMode, sound: sound ?? this.sound, explanationLanguage: explanationLanguage);
}

class AppPrefsNotifier extends Notifier<AppPrefs> {
  @override
  AppPrefs build() => const AppPrefs();

  void setTheme(ThemeMode m) => state = state.copyWith(themeMode: m);
  void toggleSound() => state = state.copyWith(sound: !state.sound);
}

final appPrefsProvider = NotifierProvider<AppPrefsNotifier, AppPrefs>(AppPrefsNotifier.new);
