import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_layout_tokens.dart';
import '../tokens/app_typography.dart';

/// Visual variants for [AppBadge].
enum AppBadgeVariant {
  /// Neutral/brand surface badge.
  brand,

  /// Success status badge.
  success,

  /// Warning status badge.
  warning,

  /// Error status badge.
  error,

  /// Informational status badge.
  info,
}

/// Compact pill badge for statuses, roles, and counts.
class AppBadge extends StatelessWidget {
  /// Creates an [AppBadge].
  const AppBadge({
    required this.label,
    super.key,
    this.variant = AppBadgeVariant.brand,
  });

  /// Text rendered inside the badge.
  final String label;

  /// Color variant for the badge.
  final AppBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (variant) {
      AppBadgeVariant.brand => (AppColors.surface, AppColors.primary),
      AppBadgeVariant.success => (
          AppSemanticColors.successSurface,
          AppSemanticColors.success,
        ),
      AppBadgeVariant.warning => (
          AppSemanticColors.warningSurface,
          AppSemanticColors.warning,
        ),
      AppBadgeVariant.error => (
          AppSemanticColors.errorSurface,
          AppSemanticColors.error,
        ),
      AppBadgeVariant.info => (
          AppSemanticColors.infoSurface,
          AppSemanticColors.info,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Centered loading indicator with optional descriptive label.
class AppLoader extends StatelessWidget {
  /// Creates an [AppLoader].
  const AppLoader({super.key, this.message});

  /// Optional status message shown below the spinner.
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(message!, style: AppTypography.bodySmall),
          ],
        ],
      ),
    );
  }
}
