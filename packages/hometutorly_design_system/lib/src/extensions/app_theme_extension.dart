import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../colors/app_semantic_colors.dart';

/// Theme extension exposing Home Tutorly surface, border, and semantic colors
/// that adapt automatically between light and dark themes.
@immutable
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  /// Creates an [AppThemeExtension].
  const AppThemeExtension({
    required this.brandSurface,
    required this.surfaceElevated,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.error,
    required this.errorSurface,
    required this.info,
    required this.infoSurface,
  });

  /// Light-mode token bundle.
  static const AppThemeExtension light = AppThemeExtension(
    brandSurface: AppColors.surface,
    surfaceElevated: AppColors.surfaceWhite,
    border: AppColors.border,
    divider: AppColors.divider,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    success: AppSemanticColors.success,
    successSurface: AppSemanticColors.successSurface,
    warning: AppSemanticColors.warning,
    warningSurface: AppSemanticColors.warningSurface,
    error: AppSemanticColors.error,
    errorSurface: AppSemanticColors.errorSurface,
    info: AppSemanticColors.info,
    infoSurface: AppSemanticColors.infoSurface,
  );

  /// Dark-mode token bundle.
  static const AppThemeExtension dark = AppThemeExtension(
    brandSurface: AppColors.darkSurfaceElevated,
    surfaceElevated: AppColors.darkSurface,
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    success: AppSemanticColors.darkSuccess,
    successSurface: AppSemanticColors.darkSuccessSurface,
    warning: AppSemanticColors.darkWarning,
    warningSurface: AppSemanticColors.darkWarningSurface,
    error: AppSemanticColors.darkError,
    errorSurface: AppSemanticColors.darkErrorSurface,
    info: AppSemanticColors.darkInfo,
    infoSurface: AppSemanticColors.darkInfoSurface,
  );

  /// Brand-tinted surface color.
  final Color brandSurface;

  /// Elevated card/container surface color.
  final Color surfaceElevated;

  /// Default border color.
  final Color border;

  /// Subtle divider color.
  final Color divider;

  /// Primary text color.
  final Color textPrimary;

  /// Secondary text color.
  final Color textSecondary;

  /// Tertiary/hint text color.
  final Color textTertiary;

  /// Semantic success foreground color.
  final Color success;

  /// Semantic success background tint.
  final Color successSurface;

  /// Semantic warning foreground color.
  final Color warning;

  /// Semantic warning background tint.
  final Color warningSurface;

  /// Semantic error foreground color.
  final Color error;

  /// Semantic error background tint.
  final Color errorSurface;

  /// Semantic info foreground color.
  final Color info;

  /// Semantic info background tint.
  final Color infoSurface;

  @override
  AppThemeExtension copyWith({
    Color? brandSurface,
    Color? surfaceElevated,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? error,
    Color? errorSurface,
    Color? info,
    Color? infoSurface,
  }) {
    return AppThemeExtension(
      brandSurface: brandSurface ?? this.brandSurface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      error: error ?? this.error,
      errorSurface: errorSurface ?? this.errorSurface,
      info: info ?? this.info,
      infoSurface: infoSurface ?? this.infoSurface,
    );
  }

  @override
  AppThemeExtension lerp(covariant AppThemeExtension? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      brandSurface: Color.lerp(brandSurface, other.brandSurface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSurface: Color.lerp(errorSurface, other.errorSurface, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
    );
  }
}

/// Convenience accessor for [AppThemeExtension] from [BuildContext].
extension AppThemeContextExtension on BuildContext {
  /// Returns the active [AppThemeExtension], falling back to light tokens.
  AppThemeExtension get appTheme =>
      Theme.of(this).extension<AppThemeExtension>() ?? AppThemeExtension.light;
}
