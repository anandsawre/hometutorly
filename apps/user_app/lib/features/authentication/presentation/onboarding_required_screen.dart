import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Screen displayed when an active authenticated user has no `parent` or
/// `teacher` role assigned in `public.user_roles`.
class OnboardingRequiredScreen extends ConsumerWidget {
  /// Creates an [OnboardingRequiredScreen].
  const OnboardingRequiredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Role Onboarding', style: AppTypography.titleLarge),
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
            title: 'No Parent or Teacher Role Assigned',
            subtitle:
                'Complete Parent or Teacher onboarding before entering the app.',
            trailing: const AppBadge(label: 'Onboarding'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppEmptyState(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Role Setup Required',
                  message: 'Your signed-in account does not yet hold an active '
                      'Parent or Teacher role.',
                ),
                const SizedBox(height: AppSpacing.lg),
                SecondaryButton(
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
