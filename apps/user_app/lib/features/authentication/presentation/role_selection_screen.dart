import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

/// Role selection screen displayed when a dual-role user has no valid
/// persisted `active_user_role` or needs to resolve a stale role choice.
class RoleSelectionScreen extends ConsumerStatefulWidget {
  /// Creates a [RoleSelectionScreen].
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole? _submittingRole;
  String? _errorMessage;

  Future<void> _selectRole(UserRole role) async {
    setState(() {
      _submittingRole = role;
      _errorMessage = null;
    });
    try {
      await ref.read(currentAppUserProvider.notifier).switchActiveRole(role);
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'Unable to update your active role right now.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submittingRole = null);
      }
    }
  }

  Future<void> _signOut() async {
    await ref.read(currentAppUserProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider);
    final availableRoles = user?.userAppRoles ?? <UserRole>{};
    final resolution = user?.resolveUserAppRole();
    final isInvalidRole = resolution is UserAppInvalidActiveRole;

    return Scaffold(
      appBar: AppBar(
        title:
            const Text('Select Active Role', style: AppTypography.titleLarge),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_outlined),
            onPressed: _submittingRole != null ? null : _signOut,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: AppDimensions.maxFormWidth,
            child: AppCard(
              title: isInvalidRole
                  ? 'Active Role Requires Confirmation'
                  : 'Choose How to Continue',
              subtitle: isInvalidRole
                  ? 'Your previous active role is unavailable on this account. '
                      'Select one of your verified roles below.'
                  : 'Your account holds multiple roles. Select an explicit '
                      'role for this session.',
              trailing: const AppBadge(label: 'Role Required'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: AppTypography.bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (availableRoles.contains(UserRole.parent))
                    PrimaryButton(
                      label: 'Continue as Parent',
                      isExpanded: true,
                      isLoading: _submittingRole == UserRole.parent,
                      onPressed: _submittingRole != null
                          ? null
                          : () => _selectRole(UserRole.parent),
                    ),
                  if (availableRoles.contains(UserRole.parent) &&
                      availableRoles.contains(UserRole.teacher))
                    const SizedBox(height: AppSpacing.sm),
                  if (availableRoles.contains(UserRole.teacher))
                    SecondaryButton(
                      label: 'Continue as Teacher',
                      isExpanded: true,
                      isLoading: _submittingRole == UserRole.teacher,
                      onPressed: _submittingRole != null
                          ? null
                          : () => _selectRole(UserRole.teacher),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: _submittingRole != null ? null : _signOut,
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
