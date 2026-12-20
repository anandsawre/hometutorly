import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../responsive/app_breakpoints.dart';
import '../responsive/responsive_container.dart';
import '../spacing/app_spacing.dart';
import '../tokens/app_dimensions.dart';
import '../typography/app_typography.dart';
import 'app_feedback.dart';
import 'app_indicators.dart';

/// Descriptor for a top-level destination inside [AppAdaptiveNavShell].
@immutable
class AppNavDestination {
  /// Creates an [AppNavDestination].
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.routePath,
  });

  /// Short navigation item label.
  final String label;

  /// Unselected destination icon.
  final IconData icon;

  /// Selected destination icon.
  final IconData selectedIcon;

  /// Target route path navigated to when selected.
  final String routePath;
}

/// Adaptive scaffold rendering a [NavigationBar] on mobile (< 600dp) and a
/// [NavigationRail] on tablet/desktop viewports (>= 600dp).
class AppAdaptiveNavShell extends StatelessWidget {
  /// Creates an [AppAdaptiveNavShell].
  const AppAdaptiveNavShell({
    required this.title,
    required this.roleLabel,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelectDestination,
    required this.body,
    super.key,
    this.actions = const <Widget>[],
    this.maxContentWidth = AppDimensions.maxContentWidth,
    this.onRefresh,
  });

  /// Screen title shown in the app bar.
  final String title;

  /// Role badge rendered alongside the title.
  final String roleLabel;

  /// Top-level role navigation destinations (usually 5 items).
  final List<AppNavDestination> destinations;

  /// Index of the currently active item in [destinations].
  final int selectedIndex;

  /// Called when the user selects a destination index.
  final ValueChanged<int> onSelectDestination;

  /// Main screen body rendered inside a scrollable [ResponsiveContainer].
  final Widget body;

  /// Optional trailing app bar action buttons.
  final List<Widget> actions;

  /// Maximum width of the centered content area.
  final double maxContentWidth;

  /// Optional pull-to-refresh handler wrapping the scrollable viewport.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = !AppBreakpoints.isMobile(width);
    final isDesktop = AppBreakpoints.isDesktop(width);
    final themeExt = context.appTheme;
    final safeIndex = destinations.isEmpty
        ? 0
        : selectedIndex.clamp(0, destinations.length - 1);

    final scrollView = SingleChildScrollView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      child: ResponsiveContainer(
        maxWidth: maxContentWidth,
        child: body,
      ),
    );

    final mainBody = SafeArea(
      top: false,
      child: onRefresh != null
          ? RefreshIndicator(
              onRefresh: onRefresh!,
              child: scrollView,
            )
          : scrollView,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppBadge(label: roleLabel),
          ],
        ),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: themeExt.divider),
        ),
      ),
      body: useRail && destinations.isNotEmpty
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NavigationRail(
                  selectedIndex: safeIndex,
                  onDestinationSelected: onSelectDestination,
                  extended: isDesktop,
                  minExtendedWidth: 224,
                  labelType: isDesktop
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.selected,
                  leading: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? AppSpacing.md : AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    child: isDesktop
                        ? const AppBrandMark(compact: true)
                        : const SizedBox.shrink(),
                  ),
                  destinations: [
                    for (final dest in destinations)
                      NavigationRailDestination(
                        icon: Icon(dest.icon),
                        selectedIcon: Icon(dest.selectedIcon),
                        label: Text(dest.label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: themeExt.divider),
                Expanded(child: mainBody),
              ],
            )
          : mainBody,
      bottomNavigationBar: !useRail && destinations.isNotEmpty
          ? DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: themeExt.divider)),
              ),
              child: NavigationBar(
                height: 68,
                selectedIndex: safeIndex,
                onDestinationSelected: onSelectDestination,
                destinations: [
                  for (final dest in destinations)
                    NavigationDestination(
                      icon: Icon(dest.icon),
                      selectedIcon: Icon(dest.selectedIcon),
                      label: dest.label,
                    ),
                ],
              ),
            )
          : null,
    );
  }
}
