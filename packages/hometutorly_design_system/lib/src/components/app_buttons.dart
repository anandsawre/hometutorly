import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_elevation.dart';
import '../typography/app_typography.dart';

/// Primary brand action button styled with Raspberry Pink.
class PrimaryButton extends StatelessWidget {
  /// Creates a [PrimaryButton].
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticLabel,
  });

  /// Button text label.
  final String label;

  /// Callback invoked when pressed; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Shows a loading spinner and disables interaction when `true`.
  final bool isLoading;

  /// Expands the button to full available width when `true`.
  final bool isExpanded;

  /// Optional accessibility semantic label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: AppColors.supporting,
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        elevation: AppElevation.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      child: _ButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: scheme.onPrimary,
      ),
    );

    return Semantics(
      button: true,
      enabled: !isLoading && onPressed != null,
      label: semanticLabel ?? label,
      child:
          isExpanded ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Secondary action button styled with the Secondary Blue brand color.
class SecondaryButton extends StatelessWidget {
  /// Creates a [SecondaryButton].
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticLabel,
  });

  /// Button text label.
  final String label;

  /// Callback invoked when pressed; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Shows a loading spinner and disables interaction when `true`.
  final bool isLoading;

  /// Expands the button to full available width when `true`.
  final bool isExpanded;

  /// Optional accessibility semantic label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.secondary,
        foregroundColor: scheme.onSecondary,
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        elevation: AppElevation.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      child: _ButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: scheme.onSecondary,
      ),
    );

    return Semantics(
      button: true,
      enabled: !isLoading && onPressed != null,
      label: semanticLabel ?? label,
      child:
          isExpanded ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Outlined action button using the Home Tutorly design system.
///
/// Named [AppOutlinedButton] to avoid symbol collisions with Flutter's
/// `material.dart` `OutlinedButton`.
class AppOutlinedButton extends StatelessWidget {
  /// Creates an [AppOutlinedButton].
  const AppOutlinedButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.semanticLabel,
  });

  /// Button text label.
  final String label;

  /// Callback invoked when pressed; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Shows a loading spinner and disables interaction when `true`.
  final bool isLoading;

  /// Expands the button to full available width when `true`.
  final bool isExpanded;

  /// Optional accessibility semantic label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final isDisabled = isLoading || onPressed == null;
    final foregroundColor =
        isDisabled ? themeExt.textTertiary : scheme.secondary;

    final button = OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.secondary,
        disabledForegroundColor: themeExt.textTertiary,
        side: BorderSide(
          color: isDisabled ? themeExt.border : scheme.secondary,
        ),
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      child: _ButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: foregroundColor,
      ),
    );

    return Semantics(
      button: true,
      enabled: !isLoading && onPressed != null,
      label: semanticLabel ?? label,
      child:
          isExpanded ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.foregroundColor,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: AppDimensions.iconMd,
        height: AppDimensions.iconMd,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: AppDimensions.iconMd),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(color: foregroundColor),
          ),
        ),
      ],
    );
  }
}
