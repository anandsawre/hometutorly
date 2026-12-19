import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';
import 'widgets/teacher_verification_components.dart';

/// Complete Teacher profile overview hub linking onboarding, verification
/// documents, qualifications, experience, subjects, availability, and editing.
class TeacherProfileScreen extends ConsumerWidget {
  /// Creates a [TeacherProfileScreen].
  const TeacherProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final fullAsync = ref.watch(teacherFullProfileProvider);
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
            elevated: true,
            title: displayName,
            subtitle: user?.email ?? user?.phone ?? 'Verified account',
            trailing: fullAsync.valueOrNull != null
                ? AppBadge(
                    label: verificationStatusLabel(
                      fullAsync.valueOrNull!.profile.verificationStatus,
                    ),
                    variant: verificationBadgeVariant(
                      fullAsync.valueOrNull!.profile.verificationStatus,
                    ),
                  )
                : const AppBadge(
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
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'Edit Profile Details',
                      icon: Icons.edit_outlined,
                      onPressed: () =>
                          context.push(UserRoutePaths.teacherProfileEdit),
                    ),
                    SecondaryButton(
                      label: 'Onboarding Wizard',
                      icon: Icons.checklist_outlined,
                      onPressed: () =>
                          context.push(UserRoutePaths.teacherOnboarding),
                    ),
                    AppOutlinedButton(
                      label: 'View Matches & Unlocks',
                      icon: Icons.handshake_outlined,
                      onPressed: () =>
                          context.go(UserRoutePaths.teacherMatches),
                    ),
                  ],
                ),
                if (hasDualRole) ...[
                  const SizedBox(height: AppSpacing.md),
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
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(itemCount: 2),
            error: (error, _) => error is ConfigurationException
                ? const SizedBox.shrink()
                : AppErrorState(
                    title: 'Unable to Load Teacher Profile',
                    message: error is TeacherApiException
                        ? error.message
                        : 'Could not load your Teacher credentials right now.',
                    onRetry: () => ref.invalidate(teacherFullProfileProvider),
                  ),
            data: (full) => _TeacherCredentialsHub(full: full),
          ),
        ],
      ),
    );
  }
}

class _TeacherCredentialsHub extends ConsumerWidget {
  const _TeacherCredentialsHub({required this.full});

  final TeacherFullProfile full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = full.profile;
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeacherVerificationBanner(
          status: profile.verificationStatus,
          hasDocuments: full.documents.isNotEmpty,
          rejectionReason: profile.rejectionReason,
          verifiedAt: profile.verifiedAt,
          actionLabel: 'Documents & Verification',
          onAction: () => context.push(UserRoutePaths.teacherDocuments),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Tutoring Overview',
          subtitle:
              'Readiness: ${full.completedChecklistCount}/${TeacherFullProfile.totalChecklistCount} sections complete',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OverviewRow(
                label: 'Headline',
                value: profile.headline?.trim().isNotEmpty == true
                    ? profile.headline!.trim()
                    : 'Not added yet',
              ),
              _OverviewRow(
                label: 'Service Area',
                value: profile.baseCity?.trim().isNotEmpty == true
                    ? '${profile.baseCity!.trim()} · ${profile.serviceRadiusKm} km radius'
                    : '${profile.serviceRadiusKm} km radius (City not set)',
              ),
              _OverviewRow(
                label: 'Hourly Rate',
                value: _formatRateRange(
                  profile.hourlyRateMin,
                  profile.hourlyRateMax,
                ),
              ),
              if (full.publishedReviewsCount > 0 && full.averageRating != null)
                _OverviewRow(
                  label: 'Published Rating',
                  value:
                      '${full.averageRating!.toStringAsFixed(1)} / 5.0 (${full.publishedReviewsCount} published)',
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Accepting New Students'),
                subtitle: Text(
                  profile.isAcceptingStudents
                      ? 'Active in discovery when verification is approved'
                      : 'Temporarily hidden from new Parent searches',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
                value: profile.isAcceptingStudents,
                onChanged: (value) => ref
                    .read(teacherActionsControllerProvider)
                    .setAcceptingStudents(value),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Credentials & Teaching Setup',
          subtitle: 'Manage each profile section individually',
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.school_outlined),
                title: const Text('Education & Qualifications'),
                subtitle: Text('${full.qualifications.length} saved degree(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherQualifications),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.work_outline),
                title: const Text('Teaching Experience'),
                subtitle: Text('${full.experience.length} saved role(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherExperience),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Subjects & Class Levels'),
                subtitle: Text('${full.subjects.length} subject entry(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherSubjects),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('Service Area & Availability'),
                subtitle: Text(
                  '${full.availability.length} weekly slot(s) · ${profile.serviceRadiusKm} km',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherAvailability),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('Verification Documents'),
                subtitle: Text('${full.documents.length} uploaded file(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherDocuments),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Communication, Support & Account',
          subtitle: 'Messages, notifications, reviews, settings, and legal',
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_bubble_outline),
                title: const Text('Messages & Chat'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherMessages),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notifications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherNotifications),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.star_outline),
                title: const Text('Reviews & Ratings'),
                subtitle: const Text('Published feedback & moderation status'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherReviews),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Help & Support'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherSupport),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.settings_outlined),
                title: const Text('App Settings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherSettings),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy & Terms'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(UserRoutePaths.teacherPrivacy),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverviewRow extends StatelessWidget {
  const _OverviewRow({required this.label, required this.value});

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
            width: 120,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }
}

String _formatRateRange(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)} / hr';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)} / hr';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)} / hr';
  return 'Not specified';
}
