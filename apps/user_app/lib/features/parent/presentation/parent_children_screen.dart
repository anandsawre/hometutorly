import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';

/// Phase 3I My Children screen matching Reference Image 31.
///
/// Honest schema boundary: the frozen V1.6.3 database schema (30 public tables)
/// does not contain a standalone `children` table. Instead of fabricating child
/// profiles, this screen surfaces real requirement counts and directs parents
/// to the Add Child UI preview or active Tuition Requirement workflow.
class ParentChildrenScreen extends ConsumerWidget {
  /// Creates a [ParentChildrenScreen].
  const ParentChildrenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reqsCount = ref.watch(parentRequirementsProvider).maybeWhen(
          data: (list) => list.length,
          orElse: () => 0,
        );

    return UserShellScaffold(
      title: 'My Children',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Children',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    "Manage your children's profiles, class, subjects and learning needs.",
                    style: AppTypography.bodySmall.copyWith(
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => context.push(UserRoutePaths.parentAddChild),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Add Child'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Standalone Child Profiles Not Yet in Schema',
            message:
                'The frozen V1.6.3 database schema stores student grade and subjects per Tuition Requirement rather than in a standalone `children` table. No synthetic child records are shown.',
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: AppEmptyState(
              icon: Icons.family_restroom_outlined,
              title: 'No Standalone Child Profiles Stored',
              message: reqsCount > 0
                  ? 'You currently have $reqsCount tuition requirement${reqsCount == 1 ? '' : 's'} with student class and subject details.'
                  : 'Create a Tuition Requirement to specify student grade, board, subjects, and schedule.',
              actionLabel: 'View My Requirements',
              onAction: () => context.go(UserRoutePaths.parentRequirements),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () => context.push(UserRoutePaths.parentAddChild),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(color: AppColors.primary),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(
              Icons.person_add_alt_1_outlined,
              color: AppColors.primary,
              size: 18,
            ),
            label: const Text('Preview Add Child Form'),
          ),
        ],
      ),
    );
  }
}
