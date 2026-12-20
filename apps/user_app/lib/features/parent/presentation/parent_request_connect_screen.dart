import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

/// Phase 3H Request to Connect screen matching Reference Image 20.
///
/// Strictly preserves pending business decision **C-02** (matching initiation
/// & participant transitions):
/// - Renders tutor summary, message composer with 300-char counter, and
///   "What Happens Next" flow preview.
/// - Keeps `Send Request` **disabled / fail-closed** until the backend
///   matching-initiation RPC contract is formally approved.
/// - Never creates a fake successful request or synthetic request ID.
class ParentRequestConnectScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentRequestConnectScreen].
  const ParentRequestConnectScreen({
    required this.teacherId,
    super.key,
  });

  /// Target approved teacher UUID (`teacher_profiles.user_id`).
  final String teacherId;

  @override
  ConsumerState<ParentRequestConnectScreen> createState() =>
      _ParentRequestConnectScreenState();
}

class _ParentRequestConnectScreenState
    extends ConsumerState<ParentRequestConnectScreen> {
  final _messageController = TextEditingController();
  static const int _maxNoteLength = 300;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync =
        ref.watch(teacherPublicDetailProvider(widget.teacherId));

    return UserShellScaffold(
      title: 'Request to Connect',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentFindTeachers,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.send_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  'Request to Connect',
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Review details before sending a connection request.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Matching Initiation Pending Approval (C-02)',
            message:
                'Direct Parent-to-Teacher connection requests require backend workflow approval under C-02. Use "Chat First" or post a Tuition Requirement to connect through platform operations.',
          ),
          const SizedBox(height: AppSpacing.md),
          detailAsync.when(
            loading: () => const AppSkeletonList(itemCount: 1),
            error: (error, _) => AppErrorState(
              title: 'Tutor Profile Unavailable',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not load the selected tutor summary.',
              onRetry: () => ref.invalidate(
                teacherPublicDetailProvider(widget.teacherId),
              ),
            ),
            data: (detail) {
              final listing = detail.listing;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFF3E4EA)),
                    ),
                    child: Row(
                      children: [
                        Phase3TutorAvatar(
                          name: listing.fullName,
                          size: 68,
                          verified: true,
                        ),
                        const SizedBox(width: AppSpacing.md - 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                listing.fullName,
                                style: AppTypography.titleSmall.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (listing.headline?.trim().isNotEmpty == true)
                                Text(
                                  listing.headline!.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              if (listing.baseCity?.trim().isNotEmpty == true)
                                Text(
                                  '${listing.baseCity} · ${listing.serviceRadiusKm} km radius',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    title: 'Your Message',
                    subtitle: 'Draft an intro note (300 character limit)',
                    child: TextField(
                      controller: _messageController,
                      maxLength: _maxNoteLength,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText:
                            'Share grade, subjects, preferred days, and timing (avoid sharing phone numbers).',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AppCard(
                    title: 'What Happens Next',
                    child: Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _NextFlowChip(
                          icon: Icons.send_outlined,
                          label: '1. Request Sent',
                        ),
                        _NextFlowChip(
                          icon: Icons.notifications_outlined,
                          label: '2. Tutor Responds',
                        ),
                        _NextFlowChip(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: '3. Start Discussion',
                        ),
                        _NextFlowChip(
                          icon: Icons.calendar_today_outlined,
                          label: '4. Confirm & Start',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    // Strictly fail-closed pending C-02 approval.
                    onPressed: null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: const Text('Send Request (Pending C-02 Approval)'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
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
                    label: const Text('Chat First'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NextFlowChip extends StatelessWidget {
  const _NextFlowChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
