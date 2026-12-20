import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../shadows/app_shadows.dart';
import '../spacing/app_spacing.dart';
import '../tokens/app_dimensions.dart';
import '../typography/app_typography.dart';

/// Soft-tinted initials avatar for Parents, Teachers, and chat participants.
class AppAvatar extends StatelessWidget {
  /// Creates an [AppAvatar].
  const AppAvatar({
    required this.label,
    super.key,
    this.size = 44,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.verified = false,
  });

  /// Name or title used to derive up to 2 uppercase monogram initials.
  final String label;

  /// Circular diameter in logical pixels.
  final double size;

  /// Optional background color override; defaults to brand tint surface.
  final Color? backgroundColor;

  /// Optional foreground text/icon color override; defaults to primary brand.
  final Color? foregroundColor;

  /// Optional icon rendered instead of initials when provided.
  final IconData? icon;

  /// Shows a compact verified indicator dot when `true`.
  final bool verified;

  String get _initials {
    final parts =
        label.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'HT';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final bg = backgroundColor ?? themeExt.brandSurface;
    final fg = foregroundColor ?? scheme.primary;

    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: fg.withValues(alpha: 0.18),
        ),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.48, color: fg)
          : Text(
              _initials,
              style: AppTypography.labelLarge.copyWith(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
    );

    if (!verified) return circle;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: size * 0.36,
            height: size * 0.36,
            decoration: BoxDecoration(
              color: themeExt.success,
              shape: BoxShape.circle,
              border: Border.all(
                color: themeExt.surfaceElevated,
                width: 1.8,
              ),
            ),
            child: Icon(
              Icons.check_rounded,
              size: size * 0.22,
              color: AppColors.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Editorial hero header surface used at the top of dashboards and key hubs.
///
/// Uses a clean, restrained tint (`surfaceElevated` -> soft `brandSurface` wash)
/// rather than heavy gradients, establishing immediate visual hierarchy.
class AppHeroBanner extends StatelessWidget {
  /// Creates an [AppHeroBanner].
  const AppHeroBanner({
    required this.title,
    super.key,
    this.subtitle,
    this.eyebrow,
    this.leading,
    this.trailing,
    this.footer,
    this.accentColor,
  });

  /// Main hero title.
  final String title;

  /// Supporting line rendered beneath [title].
  final String? subtitle;

  /// Optional concise uppercase/pill context line above [title].
  final String? eyebrow;

  /// Optional leading avatar or emblem.
  final Widget? leading;

  /// Optional trailing status pill or action badge.
  final Widget? trailing;

  /// Optional action buttons or progress bar rendered below the header row.
  final Widget? footer;

  /// Optional tint accent color; defaults to Raspberry Pink (`primary`).
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final accent = accentColor ?? scheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: isDark ? const <BoxShadow>[] : AppShadows.sm,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          color: themeExt.surfaceElevated,
          border: Border.all(color: accent.withValues(alpha: 0.18)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: isDark ? 0.16 : 0.08),
              themeExt.surfaceElevated,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
                        Text(
                          eyebrow!.toUpperCase(),
                          style: AppTypography.labelSmall.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                      ],
                      Text(
                        title,
                        style: AppTypography.headlineSmall.copyWith(
                          color: themeExt.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle!,
                          style: AppTypography.bodyMedium.copyWith(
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
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.lg),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Refined metric KPI tile with tinted icon badge, bold value, and subtle press feedback.
class AppStatCard extends StatelessWidget {
  /// Creates an [AppStatCard].
  const AppStatCard({
    required this.label,
    required this.value,
    required this.icon,
    super.key,
    this.subtitle,
    this.accentColor,
    this.onTap,
  });

  /// Short metric title.
  final String label;

  /// Prominent KPI value text.
  final String value;

  /// Leading semantic icon.
  final IconData icon;

  /// Optional supporting context line.
  final String? subtitle;

  /// Optional accent tint for the icon container.
  final Color? accentColor;

  /// Optional tap handler.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final accent = accentColor ?? scheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final body = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const Spacer(),
              if (onTap != null)
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: themeExt.textTertiary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: AppTypography.headlineMedium.copyWith(
              color: themeExt.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            style: AppTypography.titleSmall.copyWith(
              color: themeExt.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: isDark ? const <BoxShadow>[] : AppShadows.sm,
      ),
      child: Material(
        color: themeExt.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: themeExt.border),
        ),
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: body,
              )
            : body,
      ),
    );
  }
}

/// Consistent section heading separating dashboard groups cleanly.
class AppSectionHeader extends StatelessWidget {
  /// Creates an [AppSectionHeader].
  const AppSectionHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
  });

  /// Section headline text.
  final String title;

  /// Optional supporting explanation.
  final String? subtitle;

  /// Optional right-aligned text button or badge.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleMedium.copyWith(
                  color: themeExt.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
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
    );
  }
}

/// Clean progress indicator for onboarding readiness and requirement setup.
class AppCompletionBar extends StatelessWidget {
  /// Creates an [AppCompletionBar].
  const AppCompletionBar({
    required this.label,
    required this.completed,
    required this.total,
    super.key,
    this.accentColor,
  });

  /// Short descriptive label (e.g., `Profile readiness`).
  final String label;

  /// Completed step count.
  final int completed;

  /// Total step count.
  final int total;

  /// Optional progress fill color; defaults to Raspberry Pink (`primary`).
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final safeTotal = total <= 0 ? 1 : total;
    final ratio = (completed / safeTotal).clamp(0.0, 1.0);
    final fill = accentColor ?? scheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: themeExt.textSecondary,
                ),
              ),
            ),
            Text(
              '$completed/$total (${(ratio * 100).round()}%)',
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: themeExt.divider,
            valueColor: AlwaysStoppedAnimation<Color>(fill),
          ),
        ),
      ],
    );
  }
}

/// Refined menu navigation row with a soft-tinted leading icon badge.
class AppMenuTile extends StatelessWidget {
  /// Creates an [AppMenuTile].
  const AppMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
    this.subtitle,
    this.accentColor,
    this.trailing,
  });

  /// Leading icon displayed inside a rounded tinted container.
  final IconData icon;

  /// Primary row title.
  final String title;

  /// Optional supporting subtitle.
  final String? subtitle;

  /// Optional icon container tint color.
  final Color? accentColor;

  /// Optional custom trailing widget before the chevron.
  final Widget? trailing;

  /// Row tap callback.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;
    final accent = accentColor ?? scheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.xxs,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.2 : 0.09),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.titleSmall.copyWith(
                      color: themeExt.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    const SizedBox(height: 1),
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
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: AppDimensions.iconMd,
              color: themeExt.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent key-value metadata row for details, receipts, and profile summaries.
class AppKeyValueRow extends StatelessWidget {
  /// Creates an [AppKeyValueRow].
  const AppKeyValueRow({
    required this.label,
    required this.value,
    super.key,
    this.labelWidth = 140,
  });

  /// Metadata field name.
  final String label;

  /// Metadata field value.
  final String value;

  /// Fixed width reserved for the label column on wide viewports.
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
