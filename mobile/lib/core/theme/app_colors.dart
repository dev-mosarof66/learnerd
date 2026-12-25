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

  // Brand: violet, a touch brighter in dark for contrast. Text and icons
  // on it are white ([onBrand]).
  static Color get primary => _pick(0xFF6C4CF1, 0xFF7B5CFF);
  static Color get primaryEdge => _pick(0xFF4F35C2, 0xFF5238C9);
  static Color get primaryLight => _pick(0xFF7B5CFF, 0xFF9479FF);
  static Color get primaryDeep => _pick(0xFF5B3CE0, 0xFF6A4BEE);

  /// The brand colour for text, icons and outlines on a surface.
  static Color get primaryInk => _pick(0xFF6C4CF1, 0xFF9479FF);

  /// A brand fill that carries white text (avatars, rank badges).
  static const primaryShade = Color(0xFF6C4CF1);
  static const yellow = Color(0xFFFFC23D);
  static const yellowEdge = Color(0xFFE0A21F);

  /// Text and icons on the brand colour: always white.
  static const onBrand = Colors.white;

  /// Brand hero surfaces (splash, level card, plan card, word of the day)
  /// that carry white text.
  static const hero = Color(0xFF6C4CF1);
  static const heroDeep = Color(0xFF4F35C2);
  static const heroSoft = Color(0xFFE4DCFF);

  /// Category accents for icon tiles and illustration panels on Home.
  static const accentViolet = Color(0xFF7B5CFF);
  static const accentTeal = Color(0xFF14B8A6);
  static const accentAmber = Color(0xFFFFA62B);
  static const accentPink = Color(0xFFFF5C8A);
  static const accentBlue = Color(0xFF3B82F6);

  // Text and surfaces
  static Color get ink => _pick(0xFF1F1B3A, 0xFFF3F1FF);
  static Color get muted => _pick(0xFF5C5878, 0xFFB9B4D6);
  static Color get subtle => _pick(0xFF8F8AA8, 0xFF9590B4);
  static Color get faint => _pick(0xFFA6A1BD, 0xFF77729A);
  static Color get chevron => _pick(0xFFB5B0CC, 0xFF6F6A92);
  static Color get border => _pick(0xFFE7E4F2, 0xFF312C55);
  static Color get background => _pick(0xFFF6F3FF, 0xFF121026);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF1D1A35);
  static Color get divider => _pick(0xFFF1EFF8, 0xFF28244A);
  static Color get locked => _pick(0xFFECEAF3, 0xFF2A2746);

  // Violet tints
  static Color get tint50 => _pick(0xFFF1EDFF, 0xFF221C45);
  static Color get tint100 => _pick(0xFFEDE8FF, 0xFF261F4D);
  static Color get tint200 => _pick(0xFFE4DEFF, 0xFF2D2559);
  static Color get tint300 => _pick(0xFFD9D1FF, 0xFF392E6E);
  static Color get tint400 => _pick(0xFFC9BDFF, 0xFF483B8E);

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

  /// A light background colour from the design, toned down so tinted
  /// blocks stay quiet: in light a paler, less saturated version; in dark
  /// the surface with only a trace of the hue, never a muddy block.
  static Color soft(Color c) {
    final hsl = HSLColor.fromColor(c);
    if (!dark) {
      return hsl.withSaturation((hsl.saturation * 0.5).clamp(0, 1)).withLightness(hsl.lightness.clamp(0.95, 1)).toColor();
    }
    final hue = hsl.withSaturation(hsl.saturation.clamp(0, 0.6)).withLightness(0.5).toColor();
    return Color.alphaBlend(hue.withValues(alpha: 0.07), surface);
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

/// LearNerd teaches Professional English only. The mode is still sent to the
/// server, so it stays a type rather than a bare string.
enum LearningMode {
  professional('Professional', 'Professional English', 'Emails, meetings and interviews', Color(0xFF0F8C7E), Color(0xFFE3F5F2));

  const LearningMode(this.short, this.title, this.blurb, this.color, this._tint);

  final String short;
  final String title;
  final String blurb;
  final Color color;
  final Color _tint;

  /// The only mode.
  static const LearningMode launch = professional;

  /// Pale mode background; in dark, the mode colour washed over the surface.
  Color get tint => AppColors.dark ? Color.alphaBlend(color.withValues(alpha: 0.2), AppColors.surface) : _tint;
}
