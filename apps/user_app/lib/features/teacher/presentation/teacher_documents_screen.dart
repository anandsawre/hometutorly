import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';
import 'widgets/teacher_verification_components.dart';

/// Displays Teacher verification status (`unsubmitted`, `pending`, `approved`,
/// `rejected`, `resubmission_required`) and manages private document uploads.
class TeacherDocumentsScreen extends ConsumerWidget {
  /// Creates a [TeacherDocumentsScreen].
  const TeacherDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullAsync = ref.watch(teacherFullProfileProvider);

    return UserShellScaffold(
      title: 'Verification & Documents',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Profile',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.teacherProfile),
              ),
              SecondaryButton(
                label: 'Open Onboarding Wizard',
                icon: Icons.checklist_outlined,
                onPressed: () => context.push(UserRoutePaths.teacherOnboarding),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Verification Documents',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not retrieve your verification documents.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TeacherVerificationBanner(
                  status: full.profile.verificationStatus,
                  hasDocuments: full.documents.isNotEmpty,
                  rejectionReason: full.profile.rejectionReason,
                  verifiedAt: full.profile.verifiedAt,
                ),
                const SizedBox(height: AppSpacing.lg),
                TeacherDocumentUploadSection(documents: full.documents),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
