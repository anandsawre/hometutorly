import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../shadows/app_shadows.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// Standard surface card with optional header, elevation, and tap interaction.
class AppCard extends StatelessWidget {
  /// Creates an [AppCard].
  const AppCard({
    required this.child,
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor,
    this.onTap,
    this.elevated = false,
  });

  /// Card body content.
  final Widget child;

  /// Optional card title.
  final String? title;

  /// Optional subtitle rendered under [title].
  final String? subtitle;

  /// Optional trailing widget in the card header.
  final Widget? trailing;

  /// Internal padding around the card contents.
  final EdgeInsetsGeometry padding;

  /// Optional background surface color; defaults to theme elevated surface.
  final Color? backgroundColor;

  /// Optional tap callback.
  final VoidCallback? onTap;

  /// Applies subtle elevation shadow ([AppShadows.sm]) when `true`.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null || trailing != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          style: AppTypography.titleMedium.copyWith(
                            color: themeExt.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (subtitle != null) ...[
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
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          child,
        ],
      ),
    );

    final card = Material(
      color: backgroundColor ?? themeExt.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: themeExt.border),
      ),
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: content,
            )
          : content,
    );

    if (!elevated || isDark) {
      return card;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.sm,
      ),
      child: card,
    );
  }
}
