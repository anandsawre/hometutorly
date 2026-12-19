import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Home dashboard for the active Parent role.
class ParentHomeScreen extends StatelessWidget {
  /// Creates a [ParentHomeScreen].
  const ParentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Parent Home',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentHome,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            title: 'Parent Workspace',
            subtitle: 'Complete your profile and service address for matching',
            trailing: const AppBadge(label: 'Milestone 3A'),
            child: AppEmptyState(
              icon: Icons.school_outlined,
              title: 'Parent Dashboard',
              message:
                  'Account navigation and onboarding setup are active. Teacher discovery and tuition requirements arrive in Milestone 3B.',
              actionLabel: 'Setup Location & Address',
              onAction: () => context.push(UserRoutePaths.parentAddressSetup),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Quick Onboarding Actions',
            subtitle: 'Keep your Parent profile ready',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppOutlinedButton(
                  label: 'Edit Profile',
                  icon: Icons.edit_outlined,
                  onPressed: () =>
                      context.push(UserRoutePaths.parentProfileSetup),
                ),
                AppOutlinedButton(
                  label: 'Open Profile Tab',
                  icon: Icons.person_outline,
                  onPressed: () => context.go(UserRoutePaths.parentProfile),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
