import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text styles used across the app. Nunito, weights 600 to 800: headings
/// carry the hierarchy through size, not extra weight.
abstract final class AppText {
  static const family = 'Nunito';

  /// Big onboarding titles (30).
  static TextStyle get display =>
      TextStyle(fontFamily: family, fontSize: 28, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: AppColors.ink);

  /// Screen titles (26).
  static TextStyle get h1 => TextStyle(fontFamily: family, fontSize: 24, height: 1.22, fontWeight: FontWeight.w800, color: AppColors.ink);

  /// Section titles (18).
  static TextStyle get h2 => TextStyle(fontFamily: family, fontSize: 18, height: 1.28, fontWeight: FontWeight.w800, color: AppColors.ink);

  /// Card titles (16 to 17).
  static TextStyle get title => TextStyle(fontFamily: family, fontSize: 16, height: 1.3, fontWeight: FontWeight.w800, color: AppColors.ink);

  /// Body copy (15).
  static TextStyle get body => TextStyle(fontFamily: family, fontSize: 15, height: 1.45, fontWeight: FontWeight.w600, color: AppColors.ink);

  /// Secondary copy (14).
  static TextStyle get small =>
      TextStyle(fontFamily: family, fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.muted);

  /// Small section labels (13), sentence case.
  static TextStyle get eyebrow =>
      TextStyle(fontFamily: family, fontSize: 13, height: 1.3, fontWeight: FontWeight.w700, letterSpacing: 0, color: AppColors.muted);

  /// Button labels (16, sentence case).
  static const button = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0);
}

/// Layout tokens.
abstract final class AppSpace {
  static const screenX = 24.0;
  static const radiusCard = 16.0;
  static const radiusButton = 12.0;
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
    // Pages are transparent: the app root paints the backdrop (background
    // colour, and stars in dark) once behind every page.
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: InkRipple.splashFactory,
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
      hintStyle: AppText.body.copyWith(color: AppColors.faint, fontSize: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primaryInk, width: 1.5),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder(backgroundColor: Colors.transparent)},
    ),
  );
}
