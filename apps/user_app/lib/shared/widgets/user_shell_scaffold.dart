import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../app/router/user_router.dart';

/// Top-level Parent role navigation destinations (Section 6).
const List<AppNavDestination> parentNavDestinations = <AppNavDestination>[
  AppNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    routePath: UserRoutePaths.parentHome,
  ),
  AppNavDestination(
    label: 'Find Teachers',
    icon: Icons.search_outlined,
    selectedIcon: Icons.search,
    routePath: UserRoutePaths.parentFindTeachers,
  ),
  AppNavDestination(
    label: 'My Requirements',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment,
    routePath: UserRoutePaths.parentRequirements,
  ),
  AppNavDestination(
    label: 'Messages',
    icon: Icons.chat_bubble_outline,
    selectedIcon: Icons.chat_bubble,
    routePath: UserRoutePaths.parentMessages,
  ),
  AppNavDestination(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    routePath: UserRoutePaths.parentProfile,
  ),
];

/// Top-level Teacher role navigation destinations (Section 6).
const List<AppNavDestination> teacherNavDestinations = <AppNavDestination>[
  AppNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    routePath: UserRoutePaths.teacherHome,
  ),
  AppNavDestination(
    label: 'Opportunities',
    icon: Icons.explore_outlined,
    selectedIcon: Icons.explore,
    routePath: UserRoutePaths.teacherOpportunities,
  ),
  AppNavDestination(
    label: 'Matches',
    icon: Icons.handshake_outlined,
    selectedIcon: Icons.handshake,
    routePath: UserRoutePaths.teacherMatches,
  ),
  AppNavDestination(
    label: 'Payments',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments,
    routePath: UserRoutePaths.teacherPayments,
  ),
  AppNavDestination(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    routePath: UserRoutePaths.teacherProfile,
  ),
];

/// Adaptive role-aware scaffold wrapping [AppAdaptiveNavShell] with Parent or
/// Teacher 5-tab navigation, dual-role switching, and sign-out actions.
class UserShellScaffold extends ConsumerWidget {
  /// Creates a [UserShellScaffold].
  const UserShellScaffold({
    required this.title,
    required this.roleLabel,
    required this.body,
    super.key,
    this.activeRoutePath,
    this.onRefresh,
  });

  /// Screen title shown in the app bar.
  final String title;

  /// Active role badge label (`Parent` or `Teacher`).
  final String roleLabel;

  /// Main screen body.
  final Widget body;

  /// Route path used to highlight the matching top-level tab; falls back to the
  /// role's home route when viewing nested child routes.
  final String? activeRoutePath;

  /// Optional pull-to-refresh callback passed down to [AppAdaptiveNavShell].
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final availableRoles = user?.userAppRoles ?? <UserRole>{};
    final activeRole = user?.activeUserRole;
    final canSwitchRole = availableRoles.contains(UserRole.parent) &&
        availableRoles.contains(UserRole.teacher);
    final targetSwitchRole =
        activeRole == UserRole.teacher ? UserRole.parent : UserRole.teacher;

    final isTeacherShell = roleLabel == 'Teacher';
    final destinations =
        isTeacherShell ? teacherNavDestinations : parentNavDestinations;

    final matchedIndex = activeRoutePath == null
        ? 0
        : destinations.indexWhere((d) => d.routePath == activeRoutePath);
    final selectedIndex = matchedIndex < 0 ? 0 : matchedIndex;

    return AppAdaptiveNavShell(
      title: title,
      roleLabel: roleLabel,
      destinations: destinations,
      selectedIndex: selectedIndex,
      onRefresh: onRefresh,
      onSelectDestination: (index) {
        final destination = destinations[index];
        ref.read(currentAppUserProvider.notifier).clearPendingOnboarding();
        context.go(destination.routePath);
      },
      actions: [
        if (canSwitchRole)
          IconButton(
            tooltip: 'Switch Active Role',
            icon: const Icon(Icons.swap_horiz_outlined),
            onPressed: () => ref
                .read(currentAppUserProvider.notifier)
                .switchActiveRole(targetSwitchRole),
          ),
        IconButton(
          tooltip: 'Design System Playground',
          icon: const Icon(Icons.palette_outlined),
          onPressed: () => context.push(SharedRoutePaths.designSystem),
        ),
        IconButton(
          tooltip: 'Sign Out',
          icon: const Icon(Icons.logout_outlined),
          onPressed: () => ref.read(currentAppUserProvider.notifier).signOut(),
        ),
      ],
      body: body,
    );
  }
}
