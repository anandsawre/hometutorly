import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/auth_scaffold.dart';

/// Screen displayed when an active authenticated user does not yet hold an
/// active `parent` or `teacher` role in `public.user_roles`.
///
/// Offers secure server-side role provisioning via the `enable-user-role` Edge
/// Function for non-admin users while keeping `admin` / `super_admin` accounts
/// strictly isolated and never issuing direct client writes to `user_roles`.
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
  UserRole? _provisioningRole;
  String? _statusMessage;
  String? _errorMessage;

  bool get _isBusy => _refreshing || _provisioningRole != null;

  Future<void> _provisionRole(UserRole role) async {
    setState(() {
      _provisioningRole = role;
      _statusMessage = null;
      _errorMessage = null;
    });
    try {
      final updated =
          await ref.read(currentAppUserProvider.notifier).provisionRole(role);
      if (mounted && (updated == null || updated.userAppRoles.isEmpty)) {
        setState(
          () => _statusMessage =
              'Role provisioning completed, waiting for account refresh. Tap Refresh Account Status.',
        );
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Unable to provision role right now. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _provisioningRole = null);
      }
    }
  }

  Future<void> _refreshRoles() async {
    setState(() {
      _refreshing = true;
      _statusMessage = null;
      _errorMessage = null;
    });
    try {
      final user = await ref
          .read(currentAppUserProvider.notifier)
          .retryProvisioningAndRefresh();
      if (mounted && (user == null || user.userAppRoles.isEmpty)) {
        setState(
          () => _statusMessage =
              'No active Parent or Teacher role found yet. Select your onboarding role below or tap Refresh again.',
        );
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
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
    final pendingRegistrationRole =
        ref.watch(authRepositoryProvider).pendingRegistrationRole;
    final profileName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : (user?.email ?? user?.phone ?? 'Account');
    final isPrivilegedAccount = user != null &&
        (user.roles.contains(UserRole.admin) ||
            user.roles.contains(UserRole.superAdmin));

    return AuthCenteredCardScaffold(
      appBarTitle: 'Role Onboarding',
      appBarActions: [
        IconButton(
          tooltip: 'Sign Out',
          icon: const Icon(Icons.logout_outlined),
          onPressed: _isBusy
              ? null
              : () => ref.read(currentAppUserProvider.notifier).signOut(),
        ),
      ],
      showBrandHeader: false,
      title: 'No Parent or Teacher Role Assigned',
      subtitle: isPrivilegedAccount
          ? 'Administrator accounts cannot self-assign Parent or Teacher portal roles.'
          : 'Activate your Parent or Teacher onboarding role on the server to continue.',
      badgeLabel: 'Onboarding',
      badgeVariant: AppBadgeVariant.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppEmptyState(
            icon: Icons.person_add_alt_1_outlined,
            title: 'Role Setup Required',
            message: isPrivilegedAccount
                ? '$profileName holds an administrator role without an assigned Parent or Teacher role.'
                : '$profileName does not yet hold an active Parent or Teacher role in user_roles.',
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            message:
                'Roles are strictly validated and provisioned server-side; client apps cannot directly modify user_roles.',
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppStatusBanner(
              variant: AppBadgeVariant.error,
              message: _errorMessage!,
            ),
          ],
          if (_statusMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppStatusBanner(
              variant: AppBadgeVariant.warning,
              message: _statusMessage!,
            ),
          ],
          if (!isPrivilegedAccount) ...[
            const SizedBox(height: AppSpacing.lg),
            if (pendingRegistrationRole == UserRole.teacher) ...[
              PrimaryButton(
                label: 'Complete Teacher Role Setup',
                icon: Icons.school_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.teacher,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.teacher),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Switch & Continue as Parent Instead',
                icon: Icons.family_restroom_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.parent,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.parent),
              ),
            ] else if (pendingRegistrationRole == UserRole.parent) ...[
              PrimaryButton(
                label: 'Complete Parent Role Setup',
                icon: Icons.family_restroom_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.parent,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.parent),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Switch & Continue as Teacher Instead',
                icon: Icons.school_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.teacher,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.teacher),
              ),
            ] else ...[
              PrimaryButton(
                label: 'Continue Onboarding as Teacher',
                icon: Icons.school_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.teacher,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.teacher),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Continue Onboarding as Parent',
                icon: Icons.family_restroom_outlined,
                isExpanded: true,
                isLoading: _provisioningRole == UserRole.parent,
                onPressed:
                    _isBusy ? null : () => _provisionRole(UserRole.parent),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          AppOutlinedButton(
            label: 'Complete Profile Setup',
            icon: Icons.edit_outlined,
            isExpanded: true,
            onPressed: _isBusy
                ? null
                : () => context.push(UserRoutePaths.onboardingProfileSetup),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppOutlinedButton(
            label: 'Refresh Account Status',
            icon: Icons.refresh_outlined,
            isExpanded: true,
            isLoading: _refreshing,
            onPressed: _isBusy ? null : _refreshRoles,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Sign Out',
            isExpanded: true,
            onPressed: _isBusy
                ? null
                : () => ref.read(currentAppUserProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}
