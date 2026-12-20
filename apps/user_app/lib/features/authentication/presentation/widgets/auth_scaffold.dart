import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Shared keyboard-safe responsive layout shell for unauthenticated and
/// onboarding flows (Welcome, Sign In, Registration, Verification, Setup).
class AuthCenteredCardScaffold extends StatelessWidget {
  /// Creates an [AuthCenteredCardScaffold].
  const AuthCenteredCardScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
    this.badgeLabel,
    this.badgeVariant = AppBadgeVariant.brand,
    this.appBarTitle,
    this.appBarActions = const <Widget>[],
    this.leadingBackAction,
    this.maxWidth = AppDimensions.maxFormWidth,
    this.showBrandHeader = true,
  });

  /// Primary card title.
  final String title;

  /// Supporting subtitle beneath [title].
  final String subtitle;

  /// Main form/content child rendered inside the card.
  final Widget child;

  /// Optional status pill label rendered on the card header.
  final String? badgeLabel;

  /// Variant for [badgeLabel].
  final AppBadgeVariant badgeVariant;

  /// Optional app bar title; when null and [appBarActions] is empty, no app
  /// bar is displayed.
  final String? appBarTitle;

  /// Optional trailing app bar action widgets.
  final List<Widget> appBarActions;

  /// Optional back action rendered cleanly at top of the form card.
  final VoidCallback? leadingBackAction;

  /// Maximum card container width on larger screens.
  final double maxWidth;

  /// Whether to show [AppBrandMark] above the card.
  final bool showBrandHeader;

  @override
  Widget build(BuildContext context) {
    final showAppBar = appBarTitle != null || appBarActions.isNotEmpty;
    final themeExt = context.appTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              title: appBarTitle != null
                  ? Text(
                      appBarTitle!,
                      style: AppTypography.titleLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
              actions: appBarActions,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: themeExt.divider),
              ),
            )
          : null,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    AppColors.darkBackground,
                    AppColors.darkSurface,
                  ]
                : [
                    AppColors.surface,
                    AppColors.background,
                  ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: ResponsiveContainer(
                maxWidth: maxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showBrandHeader) ...[
                      const Center(
                        child: AppBrandMark(
                          subtitle: 'Verified Home Tuition Matching',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    if (leadingBackAction != null) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppOutlinedButton(
                          label: 'Back',
                          icon: Icons.arrow_back_outlined,
                          onPressed: leadingBackAction,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      title: title,
                      subtitle: subtitle,
                      trailing: badgeLabel != null
                          ? AppBadge(
                              label: badgeLabel!,
                              variant: badgeVariant,
                            )
                          : null,
                      child: child,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.xs,
                        alignment: WrapAlignment.center,
                        children: [
                          _TrustChip(
                            icon: Icons.verified_user_outlined,
                            label: 'Verified Tutors',
                            color: themeExt.textSecondary,
                          ),
                          _TrustChip(
                            icon: Icons.lock_outline,
                            label: 'Privacy Protected',
                            color: themeExt.textSecondary,
                          ),
                          _TrustChip(
                            icon: Icons.shield_outlined,
                            label: 'Secure Payments',
                            color: themeExt.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: color),
        ),
      ],
    );
  }
}
