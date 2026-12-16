import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shadow tokens for Home Tutorly surfaces.
abstract final class AppShadows {
  /// Subtle shadow for cards.
  static const List<BoxShadow> sm = [
    BoxShadow(
      color: Color(0x0D1A161F),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  /// Medium shadow for elevated containers and popovers.
  static const List<BoxShadow> md = [
    BoxShadow(
      color: Color(0x141A161F),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  /// Large shadow for dialogs and floating panels.
  static const List<BoxShadow> lg = [
    BoxShadow(
      color: Color(0x1F1A161F),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Responsive layout breakpoints.
abstract final class AppBreakpoints {
  /// Upper bound for mobile screens (< 600dp).
  static const double mobile = 600;

  /// Upper bound for tablet screens (600dp - 1024dp).
  static const double tablet = 1024;

  /// Desktop threshold (>= 1024dp).
  static const double desktop = 1024;

  /// Returns `true` when [width] is mobile-sized.
  static bool isMobile(double width) => width < mobile;

  /// Returns `true` when [width] is tablet-sized.
  static bool isTablet(double width) => width >= mobile && width < desktop;

  /// Returns `true` when [width] is desktop-sized.
  static bool isDesktop(double width) => width >= desktop;
}

/// Typography tokens using the Poppins font family.
abstract final class AppTypography {
  /// Primary font family name.
  static const String fontFamily = 'Poppins';

  static const String _package = 'hometutorly_design_system';

  /// Display large style.
  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// Headline medium style.
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// Title large style.
  static const TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  /// Title medium style.
  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  /// Body large style.
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Body medium style.
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Body small style.
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// Label large style (used on buttons).
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// Label small style (used on badges and captions).
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    package: _package,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Builds a Material [TextTheme] backed by Poppins.
  static TextTheme get textTheme => const TextTheme(
        displayLarge: displayLarge,
        headlineMedium: headlineMedium,
        titleLarge: titleLarge,
        titleMedium: titleMedium,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelSmall: labelSmall,
      );
}
