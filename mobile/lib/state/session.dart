import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';

/// The language a learner comes to English from. Translations in Resources
/// use it. Only Bangla is open; the rest show as "Upcoming".
/// The server's AVAILABLE_LANGUAGES must list the same open codes.
enum NativeLanguage {
  bangla('bn', 'Bangla', 'বাংলা'),
  hindi('hi', 'Hindi', 'हिन्दी'),
  urdu('ur', 'Urdu', 'اردو'),
  arabic('ar', 'Arabic', 'العربية'),
  spanish('es', 'Spanish', 'Español');

  const NativeLanguage(this.code, this.english, this.native);

  /// ISO 639-1 code sent to the server.
  final String code;
  final String english;

  /// The name in its own script.
  final String native;

  bool get available => this == bangla;

  static NativeLanguage fromCode(String? code) => values.firstWhere((l) => l.code == code && l.available, orElse: () => bangla);
}

/// What the learner tells us before and just after signing in. Held on the
/// device as a guest session until sign-in links it to an account.
@immutable
class OnboardingData {
  const OnboardingData({
    this.name = '',
    this.mode = LearningMode.launch,
    this.language = NativeLanguage.bangla,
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
  final NativeLanguage language;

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
    NativeLanguage? language,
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
    language: language ?? this.language,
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
  void setLanguage(NativeLanguage v) => state = state.copyWith(language: v);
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

  /// The answers saved on the server, after a restart or signing in.
  void restore({
    required String name,
    LearningMode? mode,
    int? levelScore,
    required Set<String> interests,
    required int daysPerWeek,
    required int minutesPerDay,
    TimeOfDay? reminder,
  }) => state = state.copyWith(
    name: name.isEmpty ? null : name,
    mode: mode,
    levelScore: levelScore,
    interests: interests,
    daysPerWeek: daysPerWeek,
    minutesPerDay: minutesPerDay,
    reminder: reminder,
    clearReminder: reminder == null,
  );

  void markPlanBuilt() => state = state.copyWith(planBuilt: true);
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, OnboardingData>(OnboardingNotifier.new);

/// CEFR-style level for a level-check score.
String levelLabel(LearningMode mode, int score) {
  const cuts = [(20, 'A1'), (40, 'A2'), (60, 'B1'), (75, 'B2'), (90, 'C1')];
  for (final (max, label) in cuts) {
    if (score < max) return label;
  }
  return 'C2';
}

/// The signed-in learner. The server has no XP, streak or lesson progress
/// yet, so everyone is at the start of week 1.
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

  /// e.g. "B1".
  final String level;
  final int levelNumber;
  final int xp;
  final int xpForNext;
  final int streak;
  final int week;
  final int day;

  Learner copyWith({LearningMode? activeMode, String? name, String? level}) => Learner(
    name: name ?? this.name,
    activeMode: activeMode ?? this.activeMode,
    level: level ?? this.level,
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
    final mode = o.mode ?? LearningMode.professional;
    return Learner(
      name: o.name,
      activeMode: mode,
      level: levelLabel(mode, o.levelScore ?? 0),
      levelNumber: 1,
      xp: 0,
      xpForNext: 100,
      streak: 0,
      week: 1,
      day: 1,
    );
  }

  void rename(String name) => state = state.copyWith(name: name);

  /// Name, mode and level from the server.
  void restore({required String name, LearningMode? mode, String? level}) =>
      state = state.copyWith(name: name, activeMode: mode, level: level);
}

final learnerProvider = NotifierProvider<LearnerNotifier, Learner>(LearnerNotifier.new);

/// App preferences from Settings.
@immutable
class AppPrefs {
  const AppPrefs({this.themeMode = ThemeMode.system, this.sound = true});

  final ThemeMode themeMode;
  final bool sound;

  AppPrefs copyWith({ThemeMode? themeMode, bool? sound}) => AppPrefs(themeMode: themeMode ?? this.themeMode, sound: sound ?? this.sound);
}

class AppPrefsNotifier extends Notifier<AppPrefs> {
  @override
  AppPrefs build() => const AppPrefs();

  void setTheme(ThemeMode m) => state = state.copyWith(themeMode: m);
  void toggleSound() => state = state.copyWith(sound: !state.sound);
}

final appPrefsProvider = NotifierProvider<AppPrefsNotifier, AppPrefs>(AppPrefsNotifier.new);
