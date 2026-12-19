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

    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              title: appBarTitle != null
                  ? Text(appBarTitle!, style: AppTypography.titleLarge)
                  : null,
              actions: appBarActions,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
