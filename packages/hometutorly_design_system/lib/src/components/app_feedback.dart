import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';
import '../tokens/app_dimensions.dart';
import '../typography/app_typography.dart';
import 'app_indicators.dart';

/// Home Tutorly brand lockup combining the Raspberry Pink mark and wordmark.
class AppBrandMark extends StatelessWidget {
  /// Creates an [AppBrandMark].
  const AppBrandMark({
    super.key,
    this.subtitle,
    this.compact = false,
  });

  /// Optional subtitle rendered beneath the wordmark when [compact] is false.
  final String? subtitle;

  /// Renders a smaller mark suitable for navigation rails and app headers.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final boxSize = compact ? 36.0 : 48.0;
    final iconSize = compact ? 20.0 : 26.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: boxSize,
          height: boxSize,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(
              compact ? AppRadius.sm : AppRadius.md,
            ),
          ),
          child: Icon(
            Icons.school_rounded,
            color: AppColors.onPrimary,
            size: iconSize,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Home Tutorly',
                overflow: TextOverflow.ellipsis,
                style: (compact
                        ? AppTypography.titleMedium
                        : AppTypography.headlineSmall)
                    .copyWith(color: themeExt.textPrimary),
              ),
              if (!compact && subtitle != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle!,
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Inline status banner for contextual notices, validation alerts, and notices.
class AppStatusBanner extends StatelessWidget {
  /// Creates an [AppStatusBanner].
  const AppStatusBanner({
    required this.message,
    super.key,
    this.title,
    this.variant = AppBadgeVariant.info,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  /// Primary message text.
  final String message;

  /// Optional short bold title above [message].
  final String? title;

  /// Semantic color tone matching [AppBadgeVariant].
  final AppBadgeVariant variant;

  /// Optional leading icon override.
  final IconData? icon;

  /// Optional trailing action button label.
  final String? actionLabel;

  /// Callback invoked when the action button is tapped.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;

    final (surface, foreground, defaultIcon) = switch (variant) {
      AppBadgeVariant.brand => (
          themeExt.brandSurface,
          scheme.primary,
          Icons.auto_awesome_outlined,
        ),
      AppBadgeVariant.success => (
          themeExt.successSurface,
          themeExt.success,
          Icons.check_circle_outline,
        ),
      AppBadgeVariant.warning => (
          themeExt.warningSurface,
          themeExt.warning,
          Icons.warning_amber_rounded,
        ),
      AppBadgeVariant.error => (
          themeExt.errorSurface,
          themeExt.error,
          Icons.error_outline,
        ),
      AppBadgeVariant.info => (
          themeExt.infoSurface,
          themeExt.info,
          Icons.info_outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? defaultIcon,
            size: AppDimensions.iconMd,
            color: foreground,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppTypography.labelLarge.copyWith(color: foreground),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                ],
                Text(
                  message,
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textPrimary,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: foreground,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Multi-step progress header used across onboarding and setup wizards.
class AppStepIndicator extends StatelessWidget {
  /// Creates an [AppStepIndicator].
  const AppStepIndicator({
    required this.currentStep,
    required this.totalSteps,
    super.key,
    this.title,
  });

  /// 1-based current step index.
  final int currentStep;

  /// Total number of steps.
  final int totalSteps;

  /// Optional descriptive title for the active step.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final safeTotal = totalSteps < 1 ? 1 : totalSteps;
    final clampedStep = currentStep.clamp(1, safeTotal);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              'Step $clampedStep of $safeTotal',
              style: AppTypography.labelMedium.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (title != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title!,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            for (var i = 1; i <= safeTotal; i++) ...[
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= clampedStep ? scheme.primary : themeExt.divider,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              if (i < safeTotal) const SizedBox(width: AppSpacing.xs),
            ],
          ],
        ),
      ],
    );
  }
}
