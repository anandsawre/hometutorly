import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/auth_scaffold.dart';

/// Screen displayed when an active authenticated user has no `parent` or
/// `teacher` role assigned in `public.user_roles`.
class OnboardingRequiredScreen extends ConsumerStatefulWidget {
  /// Creates an [OnboardingRequiredScreen].
  const OnboardingRequiredScreen({super.key});

  @override
  ConsumerState<OnboardingRequiredScreen> createState() =>
      _OnboardingRequiredScreenState();
}

class _OnboardingRequiredScreenState
    extends ConsumerState<OnboardingRequiredScreen> {
  bool _refreshing = false;
  String? _statusMessage;

  Future<void> _refreshRoles() async {
    setState(() {
      _refreshing = true;
      _statusMessage = null;
    });
    try {
      final user = await ref.read(currentAppUserProvider.notifier).refresh();
      if (mounted && (user == null || user.userAppRoles.isEmpty)) {
        setState(
          () => _statusMessage =
              'No active Parent or Teacher role found yet. Check again after role provisioning.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider);
    final profileName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : (user?.email ?? user?.phone ?? 'Account');

    return AuthCenteredCardScaffold(
      appBarTitle: 'Role Onboarding',
      appBarActions: [
        IconButton(
          tooltip: 'Sign Out',
          icon: const Icon(Icons.logout_outlined),
          onPressed: _refreshing
              ? null
              : () => ref.read(currentAppUserProvider.notifier).signOut(),
        ),
      ],
      showBrandHeader: false,
      title: 'No Parent or Teacher Role Assigned',
      subtitle:
          'Complete Profile Setup while awaiting Parent or Teacher role provisioning.',
      badgeLabel: 'Onboarding',
      badgeVariant: AppBadgeVariant.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppEmptyState(
            icon: Icons.person_add_alt_1_outlined,
            title: 'Role Setup Required',
            message:
                '$profileName does not yet hold an active Parent or Teacher role in user_roles.',
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            message:
                'Database RLS strictly prevents self-assigning roles on the client. Complete your profile below or tap Refresh once your role is provisioned.',
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppStatusBanner(
              variant: AppBadgeVariant.warning,
              message: _statusMessage!,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'Complete Profile Setup',
            icon: Icons.edit_outlined,
            isExpanded: true,
            onPressed: _refreshing
                ? null
                : () => context.push(UserRoutePaths.onboardingProfileSetup),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppOutlinedButton(
            label: 'Refresh Account Status',
            icon: Icons.refresh_outlined,
            isExpanded: true,
            isLoading: _refreshing,
            onPressed: _refreshing ? null : _refreshRoles,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Sign Out',
            isExpanded: true,
            onPressed: _refreshing
                ? null
                : () => ref.read(currentAppUserProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}
