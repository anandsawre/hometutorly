import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Teacher role profile and onboarding management tab.
class TeacherProfileScreen extends ConsumerWidget {
  /// Creates a [TeacherProfileScreen].
  const TeacherProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final themeExt = context.appTheme;
    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Teacher Account';
    final hasDualRole =
        user != null && user.userAppRoles.contains(UserRole.parent);

    return UserShellScaffold(
      title: 'Teacher Profile',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            title: displayName,
            subtitle: user?.email ?? user?.phone ?? 'Verified account',
            trailing: const AppBadge(
              label: 'Teacher',
              variant: AppBadgeVariant.info,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user?.phone != null && user!.phone!.trim().isNotEmpty) ...[
                  Text(
                    'Phone: ${user.phone}',
                    style: AppTypography.bodySmall.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  'Roles: ${user?.userAppRoles.map((r) => r.name).join(', ') ?? 'teacher'}',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Edit Profile Details',
                  icon: Icons.edit_outlined,
                  isExpanded: true,
                  onPressed: () =>
                      context.push(UserRoutePaths.teacherProfileSetup),
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'View Matches & Unlocks',
                  icon: Icons.handshake_outlined,
                  isExpanded: true,
                  onPressed: () => context.go(UserRoutePaths.teacherMatches),
                ),
                if (hasDualRole) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppOutlinedButton(
                    label: 'Switch to Parent Mode',
                    icon: Icons.swap_horiz_outlined,
                    isExpanded: true,
                    onPressed: () => ref
                        .read(currentAppUserProvider.notifier)
                        .switchActiveRole(UserRole.parent),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppOutlinedButton(
                  label: 'Sign Out',
                  icon: Icons.logout_outlined,
                  isExpanded: true,
                  onPressed: () =>
                      ref.read(currentAppUserProvider.notifier).signOut(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
