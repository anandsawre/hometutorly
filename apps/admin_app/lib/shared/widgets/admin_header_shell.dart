import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../app/router/admin_router.dart';

/// Top-level navigation item in the Admin header bar.
class AdminNavItem {
  /// Creates an [AdminNavItem].
  const AdminNavItem({
    required this.label,
    required this.route,
    required this.icon,
  });

  /// Display label.
  final String label;

  /// Target GoRouter path.
  final String route;

  /// Leading icon for mobile menu display.
  final IconData icon;
}

/// Primary Admin header navigation items.
const List<AdminNavItem> adminNavItems = [
  AdminNavItem(
    label: 'Dashboard',
    route: AdminRoutePaths.dashboard,
    icon: Icons.dashboard_outlined,
  ),
  AdminNavItem(
    label: 'Users',
    route: AdminRoutePaths.users,
    icon: Icons.people_outline,
  ),
  AdminNavItem(
    label: 'Teachers',
    route: AdminRoutePaths.teachers,
    icon: Icons.school_outlined,
  ),
  AdminNavItem(
    label: 'Parents',
    route: AdminRoutePaths.parents,
    icon: Icons.family_restroom_outlined,
  ),
  AdminNavItem(
    label: 'Verification',
    route: AdminRoutePaths.verification,
    icon: Icons.verified_user_outlined,
  ),
  AdminNavItem(
    label: 'Matching',
    route: AdminRoutePaths.matching,
    icon: Icons.handshake_outlined,
  ),
  AdminNavItem(
    label: 'Payments',
    route: AdminRoutePaths.payments,
    icon: Icons.payments_outlined,
  ),
  AdminNavItem(
    label: 'Support',
    route: AdminRoutePaths.support,
    icon: Icons.support_agent_outlined,
  ),
  AdminNavItem(
    label: 'Settings',
    route: AdminRoutePaths.settings,
    icon: Icons.settings_outlined,
  ),
];

/// Responsive header-based navigation shell for the Admin App.
///
/// Uses a top navigation header on desktop/tablet and a compact header with
/// an on-demand navigation sheet on mobile — never a permanent left sidebar.
class AdminHeaderShell extends ConsumerWidget {
  /// Creates an [AdminHeaderShell].
  const AdminHeaderShell({
    required this.currentRoute,
    required this.body,
    super.key,
  });

  /// Currently active route path.
  final String currentRoute;

  /// Main page content.
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final adminRole = user?.resolveAdminRole();
    final roleBadgeLabel =
        adminRole == UserRole.superAdmin ? 'Super Admin' : 'Admin';
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);

    final themeExt = context.appTheme;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(AppDimensions.headerHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: themeExt.surfaceElevated,
            border: Border(
              bottom: BorderSide(color: themeExt.border),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  const Flexible(
                    child: Text(
                      'Home Tutorly',
                      style: AppTypography.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppBadge(label: roleBadgeLabel),
                  if (isDesktop) ...[
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final item in adminNavItems)
                              _HeaderNavButton(
                                item: item,
                                isActive: item.route == currentRoute,
                                onTap: () => context.go(item.route),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  IconButton(
                    tooltip: 'Design System Playground',
                    icon: const Icon(Icons.palette_outlined),
                    onPressed: () =>
                        context.push(SharedRoutePaths.designSystem),
                  ),
                  IconButton(
                    tooltip: 'Sign Out',
                    icon: const Icon(Icons.logout_outlined),
                    onPressed: () =>
                        ref.read(currentAppUserProvider.notifier).signOut(),
                  ),
                  if (!isDesktop)
                    IconButton(
                      tooltip: 'Navigation Menu',
                      icon: const Icon(Icons.menu),
                      onPressed: () => _openMobileNav(context),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(child: body),
      ),
    );
  }

  void _openMobileNav(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;

    AppBottomSheet.show<void>(
      context,
      title: 'Admin Navigation',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in adminNavItems)
            ListTile(
              leading: Icon(
                item.icon,
                color: item.route == currentRoute
                    ? scheme.primary
                    : themeExt.textSecondary,
              ),
              title: Text(
                item.label,
                style: AppTypography.bodyMedium.copyWith(
                  color: item.route == currentRoute
                      ? scheme.primary
                      : themeExt.textPrimary,
                  fontWeight: item.route == currentRoute
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
              onTap: () {
                Navigator.of(context).pop();
                context.go(item.route);
              },
            ),
        ],
      ),
    );
  }
}

class _HeaderNavButton extends StatelessWidget {
  const _HeaderNavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  final AdminNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final themeExt = context.appTheme;

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: isActive ? scheme.primary : themeExt.textSecondary,
          backgroundColor:
              isActive ? themeExt.brandSurface : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: Text(
          item.label,
          style: AppTypography.labelLarge.copyWith(
            color: isActive ? scheme.primary : themeExt.textSecondary,
          ),
        ),
      ),
    );
  }
}
