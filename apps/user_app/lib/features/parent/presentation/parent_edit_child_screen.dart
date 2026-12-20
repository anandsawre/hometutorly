import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Phase 3J Edit Child screen matching Reference Image 33.
///
/// Honest schema boundary: no standalone `children` table exists in the frozen
/// V1.6.3 database schema (30 public tables). No fake child profile is loaded,
/// sensitive fields (DOB, gender, photo) are omitted pending child-privacy
/// policy approval, and `Update Changes` remains **disabled / fail-closed**.
class ParentEditChildScreen extends StatelessWidget {
  /// Creates a [ParentEditChildScreen].
  const ParentEditChildScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Edit Child',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Edit Child',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            'Update student academic details and learning needs.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Standalone Child Profiles Pending Schema Approval',
            message:
                'The frozen V1.6.3 schema stores student grade and subjects per Tuition Requirement rather than in a standalone `children` table. Editing standalone child profiles is disabled; edit your Tuition Requirement instead.',
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: AppEmptyState(
              icon: Icons.edit_note_outlined,
              title: 'No Standalone Child Record to Edit',
              message:
                  'To update a student’s class, board, subjects, or schedule preferences today, open the matching Tuition Requirement.',
              actionLabel: 'Go to My Requirements',
              onAction: () => context.go(UserRoutePaths.parentRequirements),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            // Strictly fail-closed pending `children` schema approval.
            onPressed: null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.lock_outline_rounded, size: 18),
            label: const Text('Update Changes (Schema Pending)'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(UserRoutePaths.parentChildren),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            child: const Text('Back to My Children'),
          ),
        ],
      ),
    );
  }
}
