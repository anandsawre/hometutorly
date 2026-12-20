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
          AppHeroBanner(
            eyebrow: 'Parent Account',
            title: displayName,
            subtitle: user?.email ?? user?.phone ?? 'Verified account',
            leading: AppAvatar(
              label: displayName,
              size: 52,
              verified: true,
            ),
            trailing: const AppBadge(
              label: 'Active',
              variant: AppBadgeVariant.success,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user?.phone != null && user!.phone!.trim().isNotEmpty) ...[
                  Text(
                    'Phone: ${user.phone}',
                    style: AppTypography.bodySmall.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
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
              subtitle: 'Your guardian details and learning preferences',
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
            title: 'Children & Tuition Operations',
            subtitle:
                'Student profiles, attendance, schedule, fee policy & progress',
            child: Column(
              children: [
                AppMenuTile(
                  icon: Icons.family_restroom_outlined,
                  accentColor: AppColors.primary,
                  title: 'My Children',
                  subtitle: 'Student profiles & requirements (schema pending)',
                  onTap: () => context.push(UserRoutePaths.parentChildren),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.fact_check_outlined,
                  accentColor: const Color(0xFF15803D),
                  title: 'Attendance',
                  subtitle: 'Daily class attendance status',
                  onTap: () => context.push(UserRoutePaths.parentAttendance),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.calendar_month_outlined,
                  accentColor: AppColors.secondary,
                  title: 'Schedule',
                  subtitle: 'Upcoming classes & timings',
                  onTap: () => context.push(UserRoutePaths.parentSchedule),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.account_balance_wallet_outlined,
                  accentColor: AppColors.primary,
                  title: 'Payments & Fee History',
                  subtitle: 'Free registration & verified payment status',
                  onTap: () => context.push(UserRoutePaths.parentFeeHistory),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.trending_up_rounded,
                  accentColor: const Color(0xFF6D28D9),
                  title: 'Learning Progress',
                  subtitle: 'Assessments & progress status',
                  onTap: () =>
                      context.push(UserRoutePaths.parentLearningProgress),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            title: 'Communication, Support & Account',
            subtitle:
                'Notifications, reviews, support tickets, settings, and legal',
            child: Column(
              children: [
                AppMenuTile(
                  icon: Icons.notifications_outlined,
                  accentColor: context.appTheme.warning,
                  title: 'Notifications',
                  subtitle: 'Match updates & platform alerts',
                  onTap: () => context.push(UserRoutePaths.parentNotifications),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.star_outline,
                  accentColor: AppColors.accent,
                  title: 'Reviews & Moderation',
                  subtitle: 'Published tutor feedback & submissions',
                  onTap: () => context.push(UserRoutePaths.parentReviews),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.card_giftcard_outlined,
                  accentColor: AppColors.primary,
                  title: 'Refer & Earn',
                  subtitle: 'Referral program status & history',
                  onTap: () => context.push(UserRoutePaths.parentReferrals),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.notifications_active_outlined,
                  accentColor: AppColors.secondary,
                  title: 'Notification Settings',
                  subtitle: 'Session-local alert preferences',
                  onTap: () =>
                      context.push(UserRoutePaths.parentNotificationSettings),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.language_rounded,
                  accentColor: AppColors.secondary,
                  title: 'Language Settings',
                  subtitle: 'App UI language coverage',
                  onTap: () =>
                      context.push(UserRoutePaths.parentLanguageSettings),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.security_rounded,
                  accentColor: const Color(0xFF15803D),
                  title: 'Security Settings',
                  subtitle: 'Password recovery & protection status',
                  onTap: () =>
                      context.push(UserRoutePaths.parentSecuritySettings),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.feedback_outlined,
                  accentColor: AppColors.accent,
                  title: 'App Feedback',
                  subtitle: 'Share app suggestions (backend pending)',
                  onTap: () => context.push(UserRoutePaths.parentFeedback),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.system_update_rounded,
                  accentColor: const Color(0xFF6D28D9),
                  title: 'App Update',
                  subtitle: 'Installed version & update check',
                  onTap: () => context.push(UserRoutePaths.parentAppUpdate),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.info_outline_rounded,
                  accentColor: AppColors.navy,
                  title: 'About Home Tutorly',
                  subtitle: 'Mission, privacy & policies',
                  onTap: () => context.push(UserRoutePaths.parentAbout),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.help_outline_rounded,
                  accentColor: AppColors.primary,
                  title: 'Help Centre & FAQ',
                  subtitle: 'Answers & support options',
                  onTap: () => context.push(UserRoutePaths.parentHelpSupport),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.support_agent_outlined,
                  accentColor: context.appTheme.info,
                  title: 'Help & Support',
                  subtitle: 'Raise & track support tickets',
                  onTap: () => context.push(UserRoutePaths.parentSupport),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.settings_outlined,
                  accentColor: context.appTheme.textSecondary,
                  title: 'App Settings',
                  subtitle: 'Appearance, role switcher & account',
                  onTap: () => context.push(UserRoutePaths.parentSettings),
                ),
                const Divider(),
                AppMenuTile(
                  icon: Icons.privacy_tip_outlined,
                  accentColor: context.appTheme.success,
                  title: 'Privacy Policy & Terms',
                  subtitle: 'Data protection & usage guidelines',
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
