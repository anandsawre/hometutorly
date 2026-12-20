import 'package:flutter/material.dart';

/// Brand and neutral color tokens for Home Tutorly (light and dark modes).
abstract final class AppColors {
  /// Primary brand color: Raspberry Pink (#E30B5D).
  static const Color primary = Color(0xFFE30B5D);

  /// Darker shade of [primary] for pressed/hover states.
  static const Color primaryDark = Color(0xFFB8084A);

  /// Lighter tint of [primary] for highlights and dark-mode accents.
  static const Color primaryLight = Color(0xFFFF4D8D);

  /// Brand Navy Blue (#102747) used in logo marks and expressive headings.
  static const Color navy = Color(0xFF102747);

  /// Soft neutral grey surface (#F6F7FA) for onboarding backdrops and dividers.
  static const Color softGrey = Color(0xFFF6F7FA);

  /// Distinct royal violet accent (#6D28D9) for Teacher role highlights.
  static const Color teacherAccent = Color(0xFF6D28D9);

  /// Soft lavender tinted surface (#F2ECFE) for Teacher role imagery and icons.
  static const Color teacherSurface = Color(0xFFF2ECFE);

  /// Neutral inactive indicator dot color (#D7DCE6).
  static const Color indicatorInactive = Color(0xFFD7DCE6);

  /// Secondary brand color: Blue.
  static const Color secondary = Color(0xFF1E64D8);

  /// Darker shade of [secondary].
  static const Color secondaryDark = Color(0xFF1449A3);

  /// Lighter tint of [secondary] for dark-mode contrast.
  static const Color secondaryLight = Color(0xFF60A5FA);

  /// Supporting pink tint (#F48FB1).
  static const Color supporting = Color(0xFFF48FB1);

  /// Brand tinted surface (#FFF0F5).
  static const Color surface = Color(0xFFFFF0F5);

  /// Accent color: Amber Gold (#FFB300).
  static const Color accent = Color(0xFFFFB300);

  /// Text/icon color rendered on top of [primary].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Text/icon color rendered on top of [secondary].
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Light mode neutrals
  /// Pure white surface for elevated cards and sheets in light mode.
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  /// Neutral page background in light mode.
  static const Color background = Color(0xFFFCFAFB);

  /// Primary text color in light mode.
  static const Color textPrimary = Color(0xFF1A161F);

  /// Secondary muted text color in light mode.
  static const Color textSecondary = Color(0xFF5F5A66);

  /// Tertiary/hint text color in light mode.
  static const Color textTertiary = Color(0xFF8E8896);

  /// Default border color in light mode.
  static const Color border = Color(0xFFE6DCE2);

  /// Subtle divider color in light mode.
  static const Color divider = Color(0xFFF1E8ED);

  // Dark mode neutrals
  /// Page background in dark mode.
  static const Color darkBackground = Color(0xFF121016);

  /// Card/sheet surface in dark mode.
  static const Color darkSurface = Color(0xFF1C1822);

  /// Elevated container surface in dark mode.
  static const Color darkSurfaceElevated = Color(0xFF26202E);

  /// Primary text color in dark mode.
  static const Color darkTextPrimary = Color(0xFFF7F4F9);

  /// Secondary muted text color in dark mode.
  static const Color darkTextSecondary = Color(0xFFB9B2C4);

  /// Tertiary/hint text color in dark mode.
  static const Color darkTextTertiary = Color(0xFF8A8296);

  /// Default border color in dark mode.
  static const Color darkBorder = Color(0xFF352E40);

  /// Subtle divider color in dark mode.
  static const Color darkDivider = Color(0xFF2A2433);
}
