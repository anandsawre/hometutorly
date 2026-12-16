import 'package:flutter/material.dart';

import '../colors/app_colors.dart';

/// Typography scale tokens using the bundled Plus Jakarta Sans font family.
abstract final class AppTypography {
  /// Primary font family name.
  static const String fontFamily = 'Plus Jakarta Sans';

  static const String _package = 'hometutorly_design_system';

  /// Display large style (36sp, ExtraBold 800).
  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Display medium style (32sp, Bold 700).
  static const TextStyle displayMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.25,
    color: AppColors.textPrimary,
  );

  /// Display small style (28sp, Bold 700).
  static const TextStyle displaySmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// Headline large style (24sp, Bold 700).
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// Headline medium style (22sp, SemiBold 600).
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// Headline small style (20sp, SemiBold 600).
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  /// Title large style (18sp, SemiBold 600).
  static const TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  /// Title medium style (16sp, SemiBold 600).
  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  /// Title small style (14sp, SemiBold 600).
  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  /// Body large style (16sp, Regular 400).
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Body medium style (14sp, Regular 400).
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Body small style (12sp, Regular 400).
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  /// Label large style (14sp, SemiBold 600).
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// Label medium style (12sp, Medium 500).
  static const TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Label small style (11sp, Medium 500).
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Builds a Material [TextTheme] backed by Plus Jakarta Sans for [brightness].
  static TextTheme textThemeFor(Brightness brightness) {
    final primary = brightness == Brightness.dark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondary = brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return TextTheme(
      displayLarge: displayLarge.copyWith(color: primary),
      displayMedium: displayMedium.copyWith(color: primary),
      displaySmall: displaySmall.copyWith(color: primary),
      headlineLarge: headlineLarge.copyWith(color: primary),
      headlineMedium: headlineMedium.copyWith(color: primary),
      headlineSmall: headlineSmall.copyWith(color: primary),
      titleLarge: titleLarge.copyWith(color: primary),
      titleMedium: titleMedium.copyWith(color: primary),
      titleSmall: titleSmall.copyWith(color: primary),
      bodyLarge: bodyLarge.copyWith(color: primary),
      bodyMedium: bodyMedium.copyWith(color: primary),
      bodySmall: bodySmall.copyWith(color: secondary),
      labelLarge: labelLarge.copyWith(color: primary),
      labelMedium: labelMedium.copyWith(color: secondary),
      labelSmall: labelSmall.copyWith(color: secondary),
    );
  }

  /// Light-mode [TextTheme] backed by Plus Jakarta Sans.
  static TextTheme get textTheme => textThemeFor(Brightness.light);
}
