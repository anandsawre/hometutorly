import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Backend-confirmed connection request snapshot required before
/// [ParentRequestSentScreen] may display a success confirmation.
@immutable
class ConfirmedConnectRequest {
  /// Creates a [ConfirmedConnectRequest].
  const ConfirmedConnectRequest({
    required this.requestId,
    required this.teacherName,
    required this.statusLabel,
    this.summaryText,
  });

  /// Real backend-assigned request/match identifier.
  final String requestId;

  /// Selected tutor display name.
  final String teacherName;

  /// Real backend status label.
  final String statusLabel;

  /// Optional short summary line.
  final String? summaryText;

  /// True strictly when real non-empty server identity and status are present.
  bool get isValid =>
      requestId.trim().isNotEmpty &&
      teacherName.trim().isNotEmpty &&
      statusLabel.trim().isNotEmpty;
}

/// Phase 3H Request Sent Confirmation screen matching Reference Image 21.
///
/// Never fabricates request IDs or claims a request was sent without a real
/// backend-confirmed [ConfirmedConnectRequest].
class ParentRequestSentScreen extends StatelessWidget {
  /// Creates a [ParentRequestSentScreen].
  const ParentRequestSentScreen({
    super.key,
    this.request,
  });

  /// Real backend-confirmed request record, if available.
  final ConfirmedConnectRequest? request;

  @override
  Widget build(BuildContext context) {
    final confirmed = request;
    final hasValid = confirmed != null && confirmed.isValid;

    return UserShellScaffold(
      title: 'Request Status',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: hasValid
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Color(0xFF15803D),
                      size: 46,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Request Sent Successfully!',
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your tuition request has been sent to ${confirmed.teacherName}.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  title: 'Your Request Summary',
                  trailing: AppBadge(
                    label: confirmed.statusLabel,
                    variant: AppBadgeVariant.success,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Request ID: ${confirmed.requestId}',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (confirmed.summaryText != null &&
                          confirmed.summaryText!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          confirmed.summaryText!.trim(),
                          style: AppTypography.bodySmall.copyWith(
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () => context.go(UserRoutePaths.parentMessages),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AppColors.primary),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  label: const Text('Go to Messages'),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: () =>
                      context.go(UserRoutePaths.parentRequirements),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.assignment_outlined, size: 18),
                  label: const Text('My Requirements'),
                ),
              ],
            )
          : AppCard(
              child: AppEmptyState(
                icon: Icons.verified_user_outlined,
                title: 'No Confirmed Request Found',
                message:
                    'A backend-confirmed request record is required before a confirmation can be displayed here. Direct request initiation remains pending C-02 approval.',
                actionLabel: 'Back to My Requirements',
                onAction: () => context.go(UserRoutePaths.parentRequirements),
              ),
            ),
    );
  }
}
