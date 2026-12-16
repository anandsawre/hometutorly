import 'package:flutter/material.dart';

/// Semantic status color tokens for light and dark themes.
abstract final class AppSemanticColors {
  /// Success foreground color (light mode).
  static const Color success = Color(0xFF15803D);

  /// Success background tint (light mode).
  static const Color successSurface = Color(0xFFDCFCE7);

  /// Success foreground color (dark mode).
  static const Color darkSuccess = Color(0xFF4ADE80);

  /// Success background tint (dark mode).
  static const Color darkSuccessSurface = Color(0xFF14532D);

  /// Warning foreground color (light mode).
  static const Color warning = Color(0xFFB45309);

  /// Warning background tint (light mode).
  static const Color warningSurface = Color(0xFFFEF3C7);

  /// Warning foreground color (dark mode).
  static const Color darkWarning = Color(0xFFFBBF24);

  /// Warning background tint (dark mode).
  static const Color darkWarningSurface = Color(0xFF78350F);

  /// Error foreground color (light mode).
  static const Color error = Color(0xFFDC2626);

  /// Error background tint (light mode).
  static const Color errorSurface = Color(0xFFFEE2E2);

  /// Error foreground color (dark mode).
  static const Color darkError = Color(0xFFF87171);

  /// Error background tint (dark mode).
  static const Color darkErrorSurface = Color(0xFF7F1D1D);

  /// Info foreground color (light mode).
  static const Color info = Color(0xFF1E64D8);

  /// Info background tint (light mode).
  static const Color infoSurface = Color(0xFFDBEAFE);

  /// Info foreground color (dark mode).
  static const Color darkInfo = Color(0xFF60A5FA);

  /// Info background tint (dark mode).
  static const Color darkInfoSurface = Color(0xFF1E3A8A);
}
