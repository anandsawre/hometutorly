import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

/// Fail-closed screen displayed in the Admin App when an authenticated user
/// lacks an active `admin` or `super_admin` role or has non-active status.
class AdminUnauthorizedScreen extends ConsumerWidget {
  /// Creates an [AdminUnauthorizedScreen].
  const AdminUnauthorizedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final isBlockedStatus = user != null && user.status != AccountStatus.active;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Denied', style: AppTypography.titleLarge),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_outlined),
            onPressed: () =>
                ref.read(currentAppUserProvider.notifier).signOut(),
          ),
        ],
      ),
      body: Center(
        child: ResponsiveContainer(
          maxWidth: AppDimensions.maxFormWidth,
          child: AppCard(
            title: isBlockedStatus
                ? 'Account Restricted'
                : 'Admin Authorization Required',
            subtitle: isBlockedStatus
                ? 'Suspended or deactivated accounts cannot access admin tools.'
                : 'Only active Admin and Super Admin accounts are permitted.',
            trailing: const AppBadge(
              label: 'Unauthorized',
              variant: AppBadgeVariant.warning,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppEmptyState(
                  icon: Icons.gpp_bad_outlined,
                  title: 'Access Denied',
                  message:
                      'Your signed-in account does not have active Admin or '
                      'Super Admin authorization.',
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Sign Out',
                  isExpanded: true,
                  onPressed: () =>
                      ref.read(currentAppUserProvider.notifier).signOut(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
