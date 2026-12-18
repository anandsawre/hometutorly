import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

/// Foundation shell scaffold for Parent and Teacher screens.
class UserShellScaffold extends ConsumerWidget {
  /// Creates a [UserShellScaffold].
  const UserShellScaffold({
    required this.title,
    required this.roleLabel,
    required this.body,
    super.key,
  });

  /// Screen title shown in the app bar.
  final String title;

  /// Active role badge label (e.g. "Parent" or "Teacher").
  final String roleLabel;

  /// Main screen body.
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final availableRoles = user?.userAppRoles ?? <UserRole>{};
    final activeRole = user?.activeUserRole;
    final canSwitchRole = availableRoles.contains(UserRole.parent) &&
        availableRoles.contains(UserRole.teacher);
    final targetSwitchRole =
        activeRole == UserRole.teacher ? UserRole.parent : UserRole.teacher;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(title, style: AppTypography.titleLarge),
            const SizedBox(width: AppSpacing.sm),
            AppBadge(label: roleLabel),
          ],
        ),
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
            onPressed: () =>
                ref.read(currentAppUserProvider.notifier).signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(child: body),
      ),
    );
  }
}
