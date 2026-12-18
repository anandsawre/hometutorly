import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

/// Fail-closed screen displayed when an authenticated user's account is
/// suspended or deactivated.
class AccountBlockedScreen extends ConsumerWidget {
  /// Creates an [AccountBlockedScreen].
  const AccountBlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final status = user?.status ?? AccountStatus.suspended;
    final isSuspended = status == AccountStatus.suspended;

    return Scaffold(
      appBar: AppBar(
        title:
            const Text('Account Restricted', style: AppTypography.titleLarge),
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
            title: isSuspended ? 'Account Suspended' : 'Account Deactivated',
            subtitle: 'Access to Home Tutorly services is currently blocked.',
            trailing: AppBadge(
              label: status.name.toUpperCase(),
              variant: AppBadgeVariant.warning,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppEmptyState(
                  icon: Icons.block_outlined,
                  title: 'Access Blocked',
                  message:
                      'Your account does not currently have active status. '
                      'Contact support if you believe this is an error.',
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
