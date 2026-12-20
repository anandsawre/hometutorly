import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../core/config_provider.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/app_preferences_provider.dart';

/// Shared Parent & Teacher App Settings screen (`/parent/settings`, `/teacher/settings`).
class AppSettingsScreen extends ConsumerWidget {
  /// Creates an [AppSettingsScreen].
  const AppSettingsScreen({
    required this.role,
    super.key,
  });

  /// Active role context (`UserRole.parent` or `UserRole.teacher`).
  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final isParent = role == UserRole.parent;
    final profileRoute =
        isParent ? UserRoutePaths.parentProfile : UserRoutePaths.teacherProfile;
    final hasDualRole = user != null &&
        user.userAppRoles.contains(UserRole.parent) &&
        user.userAppRoles.contains(UserRole.teacher);
    final themeExt = context.appTheme;

    var envName = 'Configured';
    try {
      envName = ref.read(envConfigProvider).environment.name.toUpperCase();
    } on Object {
      envName = 'Standalone';
    }

    return UserShellScaffold(
      title: 'Settings',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: profileRoute,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Profile',
                icon: Icons.arrow_back_outlined,
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go(profileRoute),
              ),
              AppBadge(label: envName, variant: AppBadgeVariant.info),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppHeroBanner(
            eyebrow: 'Preferences',
            title: 'Account & Role Settings',
            subtitle: user?.fullName.trim().isNotEmpty == true
                ? user!.fullName.trim()
                : 'Home Tutorly Account',
            leading: AppAvatar(
              label: user?.fullName.trim().isNotEmpty == true
                  ? user!.fullName.trim()
                  : 'HT',
              size: 48,
            ),
            trailing: AppBadge(
              label: isParent ? 'Parent Active' : 'Teacher Active',
              variant: AppBadgeVariant.success,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user?.email != null) ...[
                  Text(
                    'Email: ${user!.email}',
                    style: AppTypography.bodySmall.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                if (user?.phone != null) ...[
                  Text(
                    'Phone: ${user!.phone}',
                    style: AppTypography.bodySmall.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    SecondaryButton(
                      label: 'Edit Profile',
                      icon: Icons.edit_outlined,
                      onPressed: () => context.push(
                        isParent
                            ? UserRoutePaths.parentProfileEdit
                            : UserRoutePaths.teacherProfileEdit,
                      ),
                    ),
                    if (hasDualRole)
                      AppOutlinedButton(
                        label: isParent
                            ? 'Switch to Teacher Mode'
                            : 'Switch to Parent Mode',
                        icon: Icons.swap_horiz_outlined,
                        onPressed: () => ref
                            .read(currentAppUserProvider.notifier)
                            .switchActiveRole(
                              isParent ? UserRole.teacher : UserRole.parent,
                            ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            title: 'Appearance',
            subtitle: 'Select light, dark, or system display theme',
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in [
                  (mode: ThemeMode.system, label: 'System Default'),
                  (mode: ThemeMode.light, label: 'Light'),
                  (mode: ThemeMode.dark, label: 'Dark'),
                ])
                  ChoiceChip(
                    label: Text(option.label),
                    selected: themeMode == option.mode,
                    onSelected: (_) => ref
                        .read(appThemeModeProvider.notifier)
                        .state = option.mode,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            title: 'Communication, Support & Legal',
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications Feed'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    isParent
                        ? UserRoutePaths.parentNotifications
                        : UserRoutePaths.teacherNotifications,
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Help & Support Tickets'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    isParent
                        ? UserRoutePaths.parentSupport
                        : UserRoutePaths.teacherSupport,
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline),
                  title: const Text('Reviews & Ratings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    isParent
                        ? UserRoutePaths.parentReviews
                        : UserRoutePaths.teacherReviews,
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    isParent
                        ? UserRoutePaths.parentPrivacy
                        : UserRoutePaths.teacherPrivacy,
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    isParent
                        ? UserRoutePaths.parentTerms
                        : UserRoutePaths.teacherTerms,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppOutlinedButton(
            label: 'Sign Out',
            icon: Icons.logout_outlined,
            isExpanded: true,
            onPressed: () =>
                ref.read(currentAppUserProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}
