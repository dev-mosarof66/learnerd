import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text styles used across the app. Nunito, weights 600 to 900.
abstract final class AppText {
  static const family = 'Nunito';

  /// Big onboarding titles (30).
  static TextStyle get display =>
      TextStyle(fontFamily: family, fontSize: 30, height: 1.18, fontWeight: FontWeight.w900, letterSpacing: -0.4, color: AppColors.ink);

  /// Screen titles (26).
  static TextStyle get h1 => TextStyle(fontFamily: family, fontSize: 26, height: 1.2, fontWeight: FontWeight.w900, color: AppColors.ink);

  /// Section titles (18).
  static TextStyle get h2 => TextStyle(fontFamily: family, fontSize: 18, height: 1.25, fontWeight: FontWeight.w900, color: AppColors.ink);

  /// Card titles (16 to 17).
  static TextStyle get title =>
      TextStyle(fontFamily: family, fontSize: 17, height: 1.25, fontWeight: FontWeight.w900, color: AppColors.ink);

  /// Body copy (15).
  static TextStyle get body => TextStyle(fontFamily: family, fontSize: 15, height: 1.45, fontWeight: FontWeight.w700, color: AppColors.ink);

  /// Secondary copy (14).
  static TextStyle get small =>
      TextStyle(fontFamily: family, fontSize: 14, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.muted);

  /// Uppercase eyebrow labels (12 to 13).
  static TextStyle get eyebrow => TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w900,
    letterSpacing: 0.8,
    color: AppColors.primaryInk,
  );

  /// Button labels (16, uppercase in the design).
  static const button = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.6);
}

/// Layout tokens.
abstract final class AppSpace {
  static const screenX = 24.0;
  static const radiusCard = 20.0;
  static const radiusButton = 16.0;
  static const buttonHeight = 56.0;
  static const minTouch = 44.0;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: AppColors.dark ? Brightness.dark : Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onBrand,
    secondary: AppColors.yellow,
    onSecondary: AppColors.ink,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    error: AppColors.red,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: AppColors.dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    fontFamily: AppText.family,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      displaySmall: AppText.display,
      headlineMedium: AppText.h1,
      titleLarge: AppText.h2,
      titleMedium: AppText.title,
      bodyLarge: AppText.body,
      bodyMedium: AppText.small,
      labelSmall: AppText.eyebrow,
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: AppColors.primaryInk, selectionHandleColor: AppColors.primaryInk),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: AppText.body.copyWith(color: AppColors.faint, fontSize: 19, fontWeight: FontWeight.w800),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.border, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.primaryEdge, width: 2),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
  );
}
