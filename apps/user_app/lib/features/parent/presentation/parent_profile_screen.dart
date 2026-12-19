import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Parent role profile and onboarding management tab.
class ParentProfileScreen extends ConsumerWidget {
  /// Creates a [ParentProfileScreen].
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final themeExt = context.appTheme;
    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Parent Account';
    final hasDualRole =
        user != null && user.userAppRoles.contains(UserRole.teacher);

    return UserShellScaffold(
      title: 'Parent Profile',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            title: displayName,
            subtitle: user?.email ?? user?.phone ?? 'Verified account',
            trailing: const AppBadge(
              label: 'Active',
              variant: AppBadgeVariant.success,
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
                  'Roles: ${user?.userAppRoles.map((r) => r.name).join(', ') ?? 'parent'}',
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
                      context.push(UserRoutePaths.parentProfileSetup),
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'Add Service Address',
                  icon: Icons.location_on_outlined,
                  isExpanded: true,
                  onPressed: () =>
                      context.push(UserRoutePaths.parentAddressSetup),
                ),
                if (hasDualRole) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppOutlinedButton(
                    label: 'Switch to Teacher Mode',
                    icon: Icons.swap_horiz_outlined,
                    isExpanded: true,
                    onPressed: () => ref
                        .read(currentAppUserProvider.notifier)
                        .switchActiveRole(UserRole.teacher),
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
