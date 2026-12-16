import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;

    final (background, foreground) = switch (variant) {
      AppBadgeVariant.brand => (themeExt.brandSurface, scheme.primary),
      AppBadgeVariant.success => (themeExt.successSurface, themeExt.success),
      AppBadgeVariant.warning => (themeExt.warningSurface, themeExt.warning),
      AppBadgeVariant.error => (themeExt.errorSurface, themeExt.error),
      AppBadgeVariant.info => (themeExt.infoSurface, themeExt.info),
    };

    return Semantics(
      label: label,
      child: Container(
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
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;

    return Semantics(
      label: message ?? 'Loading',
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: AppTypography.bodySmall.copyWith(
                  color: themeExt.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
