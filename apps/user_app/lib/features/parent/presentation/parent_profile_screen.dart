import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Parent role profile overview, guardian info, preferences, and saved
/// addresses navigation.
class ParentProfileScreen extends ConsumerWidget {
  /// Creates a [ParentProfileScreen].
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final profileAsync = ref.watch(parentProfileBundleProvider);
    final addressesAsync = ref.watch(parentAddressesProvider);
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
            elevated: true,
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
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'Edit Profile & Preferences',
                      icon: Icons.edit_outlined,
                      onPressed: () =>
                          context.push(UserRoutePaths.parentProfileEdit),
                    ),
                    SecondaryButton(
                      label: 'Saved Addresses',
                      icon: Icons.location_on_outlined,
                      onPressed: () =>
                          context.push(UserRoutePaths.parentAddresses),
                    ),
                    AppOutlinedButton(
                      label: 'Matched Teachers',
                      icon: Icons.handshake_outlined,
                      onPressed: () =>
                          context.push(UserRoutePaths.parentMatches),
                    ),
                  ],
                ),
                if (hasDualRole) ...[
                  const SizedBox(height: AppSpacing.md),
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
          const SizedBox(height: AppSpacing.lg),
          profileAsync.when(
            loading: () => const AppSkeletonCard(),
            error: (error, _) => error is ConfigurationException
                ? const SizedBox.shrink()
                : AppErrorState(
                    title: 'Profile Details Unavailable',
                    message: error is ParentApiException
                        ? error.message
                        : 'Could not load Parent guardian details.',
                    onRetry: () => ref.invalidate(parentProfileBundleProvider),
                  ),
            data: (bundle) => AppCard(
              title: 'Guardian & Learning Preferences',
              subtitle: 'Stored in parent_profiles & parent_preferences',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileRow(
                    label: 'Guardian Relation',
                    value: bundle.guardianRelation ?? 'Not specified',
                  ),
                  _ProfileRow(
                    label: 'Emergency Contact',
                    value: bundle.emergencyContactPhone ?? 'Not specified',
                  ),
                  _ProfileRow(
                    label: 'Preferred Tutor Mode',
                    value: bundle.preferredMode ?? 'Any',
                  ),
                  _ProfileRow(
                    label: 'Preferred Tutor Gender',
                    value: bundle.preferredTutorGender ?? 'Any',
                  ),
                  _ProfileRow(
                    label: 'Preferred Language',
                    value: bundle.preferredLanguage ?? 'Not specified',
                  ),
                  _ProfileRow(
                    label: 'Max Distance',
                    value: bundle.maxDistanceKm != null
                        ? '${bundle.maxDistanceKm} km'
                        : 'Not specified',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          addressesAsync.when(
            loading: () => const AppSkeletonCard(),
            error: (error, _) => error is ConfigurationException
                ? const SizedBox.shrink()
                : AppErrorState(
                    title: 'Unable to Load Addresses',
                    message: error is ParentApiException
                        ? error.message
                        : 'Could not fetch saved addresses.',
                    onRetry: () => ref.invalidate(parentAddressesProvider),
                  ),
            data: (addresses) => AppCard(
              title: 'Saved Service Addresses (${addresses.length})',
              subtitle: 'Private until authorized contact unlock',
              trailing: TextButton(
                onPressed: () => context.push(UserRoutePaths.parentAddresses),
                child: const Text('Manage'),
              ),
              child: addresses.isEmpty
                  ? AppEmptyState(
                      icon: Icons.location_off_outlined,
                      title: 'No Saved Addresses',
                      message:
                          'Add a residential or neighborhood address before creating a tuition requirement.',
                      actionLabel: 'Add Address',
                      onAction: () =>
                          context.push(UserRoutePaths.parentAddressSetup),
                    )
                  : Column(
                      children: [
                        for (final addr in addresses) ...[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.home_outlined,
                              color: addr.isPrimary
                                  ? Theme.of(context).colorScheme.primary
                                  : themeExt.textSecondary,
                            ),
                            title: Text(addr.label),
                            subtitle: Text(
                              '${addr.addressLine1}, ${addr.city}, ${addr.state} ${addr.postalCode}',
                              style: AppTypography.bodySmall.copyWith(
                                color: themeExt.textSecondary,
                              ),
                            ),
                            trailing: addr.isPrimary
                                ? const AppBadge(
                                    label: 'Primary',
                                    variant: AppBadgeVariant.success,
                                  )
                                : null,
                          ),
                          if (addr != addresses.last) const Divider(),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            title: 'Communication, Support & Account',
            subtitle:
                'Notifications, reviews, support tickets, settings, and legal',
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentNotifications),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline),
                  title: const Text('Reviews & Moderation'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentReviews),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Help & Support'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentSupport),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('App Settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentSettings),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy & Terms'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentPrivacy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
