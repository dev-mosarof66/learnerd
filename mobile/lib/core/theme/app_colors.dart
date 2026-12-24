import 'package:flutter/material.dart';

/// Colour tokens from the LearNerd design (see .docs, section 6.2).
///
/// Every token has a light and a dark value. [dark] is set by the app root
/// from the learner's theme choice (Settings: Light, Dark or System, default
/// System), and the whole tree is rebuilt when it changes.
abstract final class AppColors {
  /// True while the dark variant is showing.
  static bool dark = false;

  static Color _pick(int light, int darkValue) => Color(dark ? darkValue : light);

  // Brand: aqua #02FAE1. It is very light, so text and icons drawn on it
  // use [onBrand] (dark), and text drawn in the brand colour on a surface
  // uses [primaryInk].
  static const primary = Color(0xFF02FAE1);
  static Color get primaryEdge => _pick(0xFF00C2AE, 0xFF00A897);
  static Color get primaryLight => _pick(0xFF6FFFF1, 0xFF6FFFF1);
  static Color get primaryDeep => _pick(0xFF00E0C9, 0xFF00D4BF);

  /// The brand colour for text, icons and outlines on a light or dark surface.
  static Color get primaryInk => _pick(0xFF00796D, 0xFF3CFBE7);

  /// A deep teal for fills that carry white text (avatars, rank badges).
  static const primaryShade = Color(0xFF00796D);
  static const yellow = Color(0xFFFFC23D);
  static const yellowEdge = Color(0xFFE0A21F);

  /// Text and icons on the brand colour: a near-black teal.
  static const onBrand = Color(0xFF032E2B);

  /// Deep teal hero surfaces (splash, level card, plan card, word of the day)
  /// that carry white text and aqua accents.
  static const hero = Color(0xFF0A2C2F);
  static const heroDeep = Color(0xFF051B1D);
  static const heroSoft = Color(0xFFA9F3EA);

  // Text and surfaces
  static Color get ink => _pick(0xFF13252A, 0xFFEEF8F7);
  static Color get muted => _pick(0xFF4F6166, 0xFFA8BFC0);
  static Color get subtle => _pick(0xFF82959A, 0xFF8AA2A4);
  static Color get faint => _pick(0xFFA1B1B5, 0xFF6A8285);
  static Color get chevron => _pick(0xFFADBDC1, 0xFF627A7D);
  static Color get border => _pick(0xFFDFE8EA, 0xFF22393C);
  static Color get background => _pick(0xFFF3F8F8, 0xFF0A1618);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF122225);
  static Color get divider => _pick(0xFFECF2F3, 0xFF1A2E31);
  static Color get locked => _pick(0xFFE6EDEE, 0xFF1D3134);

  // Brand tints
  static Color get tint50 => _pick(0xFFE9FEFB, 0xFF0D2829);
  static Color get tint100 => _pick(0xFFDDFDF9, 0xFF0F2E2F);
  static Color get tint200 => _pick(0xFFC8FBF5, 0xFF123737);
  static Color get tint300 => _pick(0xFFA6F7EE, 0xFF174645);
  static Color get tint400 => _pick(0xFF7DF2E5, 0xFF1D5A57);

  // Feedback
  static Color get green => _pick(0xFF22A06B, 0xFF2DB57B);
  static Color get greenDark => _pick(0xFF147A50, 0xFF63D6A2);
  static Color get greenBg => _pick(0xFFE6F7EE, 0xFF10352A);
  static Color get red => _pick(0xFFE5484D, 0xFFF0595E);
  static Color get redDark => _pick(0xFFB42318, 0xFFFF8F92);
  static Color get redBg => _pick(0xFFFDECEC, 0xFF3A1C24);

  // Warm accents (streaks, goals, rewards)
  static Color get amberBg => _pick(0xFFFFF3D6, 0xFF3A2D12);
  static Color get amber => _pick(0xFFE08600, 0xFFFFA62B);
  static Color get flame => _pick(0xFFF08C00, 0xFFFF9A1A);
  static Color get amberText => _pick(0xFFB7791F, 0xFFF2B649);

  /// A light background colour from the design, darkened for the dark
  /// variant: same hue, low lightness. Unchanged in light.
  static Color soft(Color c) {
    if (!dark) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withSaturation((hsl.saturation * 0.55).clamp(0, 1)).withLightness(0.19).toColor();
  }

  /// A coloured label (chip text, mode name): in dark, lifted to a readable
  /// lightness when it would sink into the dark background.
  static Color readable(Color c) {
    if (!dark) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.lightness >= 0.62 ? c : hsl.withLightness(0.72).toColor();
  }

  /// A dark text colour from the design, lightened for the dark variant.
  static Color strong(Color c) {
    if (!dark) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness(0.74).toColor();
  }
}

/// The four learning modes. A learner has one active mode at a time.
enum LearningMode {
  everyday('Everyday', 'Everyday English', 'Chat, travel, shopping and daily life', Color(0xFFE8590C), Color(0xFFFFF0E6)),
  academic('Academic', 'Academic English', 'Lectures, essays and university reading', Color(0xFF2563EB), Color(0xFFE8EFFE)),
  professional('Professional', 'Professional English', 'Emails, meetings and interviews', Color(0xFF0F8C7E), Color(0xFFE3F5F2)),
  ielts('IELTS', 'IELTS', 'Band-focused practice, all four sections', Color(0xFFD6336C), Color(0xFFFDE8EF));

  const LearningMode(this.short, this.title, this.blurb, this.color, this._tint);

  final String short;
  final String title;
  final String blurb;
  final Color color;
  final Color _tint;

  /// Modes open to learners now. The rest show as "Upcoming" and can't be picked.
  bool get available => this == professional;

  /// The mode new learners start in.
  static const LearningMode launch = professional;

  /// Available modes first, keeping the declared order within each group.
  static List<LearningMode> get ordered => [...values.where((m) => m.available), ...values.where((m) => !m.available)];

  /// Pale mode background; in dark, the mode colour washed over the surface.
  Color get tint => AppColors.dark ? Color.alphaBlend(color.withValues(alpha: 0.2), AppColors.surface) : _tint;
}
