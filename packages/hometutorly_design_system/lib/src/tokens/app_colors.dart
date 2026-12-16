import 'package:flutter/material.dart';

/// Brand and neutral color tokens for Home Tutorly.
abstract final class AppColors {
  /// Primary brand color: Raspberry Pink (#E30B5D).
  static const Color primary = Color(0xFFE30B5D);

  /// Darker shade of [primary] for pressed/hover states.
  static const Color primaryDark = Color(0xFFB8084A);

  /// Lighter tint of [primary] for subtle highlights.
  static const Color primaryLight = Color(0xFFFF4D8D);

  /// Secondary brand color: Blue.
  static const Color secondary = Color(0xFF1E64D8);

  /// Darker shade of [secondary].
  static const Color secondaryDark = Color(0xFF1449A3);

  /// Supporting pink tint (#F48FB1).
  static const Color supporting = Color(0xFFF48FB1);

  /// Brand tinted surface (#FFF0F5).
  static const Color surface = Color(0xFFFFF0F5);

  /// Pure white surface for elevated cards and sheets.
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  /// Neutral page background.
  static const Color background = Color(0xFFFCFAFB);

  /// Accent color: Amber Gold (#FFB300).
  static const Color accent = Color(0xFFFFB300);

  /// Primary text color.
  static const Color textPrimary = Color(0xFF1A161F);

  /// Secondary muted text color.
  static const Color textSecondary = Color(0xFF5F5A66);

  /// Tertiary/hint text color.
  static const Color textTertiary = Color(0xFF8E8896);

  /// Default border/divider color.
  static const Color border = Color(0xFFE6DCE2);

  /// Subtle divider color.
  static const Color divider = Color(0xFFF1E8ED);

  /// Text/icon color rendered on top of [primary].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Text/icon color rendered on top of [secondary].
  static const Color onSecondary = Color(0xFFFFFFFF);
}

/// Semantic status color tokens.
abstract final class AppSemanticColors {
  /// Success foreground color.
  static const Color success = Color(0xFF15803D);

  /// Success background tint.
  static const Color successSurface = Color(0xFFDCFCE7);

  /// Warning foreground color.
  static const Color warning = Color(0xFFB45309);

  /// Warning background tint.
  static const Color warningSurface = Color(0xFFFEF3C7);

  /// Error foreground color.
  static const Color error = Color(0xFFDC2626);

  /// Error background tint.
  static const Color errorSurface = Color(0xFFFEE2E2);

  /// Info foreground color.
  static const Color info = Color(0xFF1E64D8);

  /// Info background tint.
  static const Color infoSurface = Color(0xFFDBEAFE);
}
