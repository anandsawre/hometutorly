import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../domain/parent_extras_models.dart';

/// Screen 1 — Refer & Earn (`/parent/referrals`).
///
/// Honest policy boundary: referral rewards, eligibility rules, and referral
/// code generation are NOT approved in the frozen V1.6.3 specification.
/// Zero fake ₹100 rewards, fake referral codes, or fabricated credits appear.
class ParentReferAndEarnScreen extends StatelessWidget {
  /// Creates a [ParentReferAndEarnScreen].
  const ParentReferAndEarnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Refer & Earn',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.card_giftcard_rounded,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Refer & Earn',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Invite friends to Home Tutorly when referrals launch.',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Referral Program Not Yet Active',
            message:
                'Referral rewards, eligibility criteria, and payout rules are pending business approval. No referral code is active and no rewards are credited in this build.',
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'Your Referral Code',
            subtitle: 'Generated automatically once the program is approved',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Unavailable — Program Pending Approval',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'Referral Summary',
            child: Row(
              children: [
                Expanded(child: _ZeroMetricTile(label: 'Invited')),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: _ZeroMetricTile(label: 'Successful')),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: _ZeroMetricTile(label: 'Rewards')),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'How Referrals Will Work',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1. Receive your unique code once approved.'),
                SizedBox(height: 6),
                Text('2. Share safely with friends and family.'),
                SizedBox(height: 6),
                Text(
                  '3. Track verified referral status under Referral History.',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: () => context.push(UserRoutePaths.parentReferralHistory),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: const Text('View Referral History'),
          ),
        ],
      ),
    );
  }
}

class _ZeroMetricTile extends StatelessWidget {
  const _ZeroMetricTile({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '—',
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen 2 — Referral History (`/parent/referrals/history`).
///
/// Honest empty state powered by [referralRepositoryProvider] with zero fake
/// referral rows or exposed contact details.
class ParentReferralHistoryScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentReferralHistoryScreen].
  const ParentReferralHistoryScreen({super.key});

  @override
  ConsumerState<ParentReferralHistoryScreen> createState() =>
      _ParentReferralHistoryScreenState();
}

class _ParentReferralHistoryScreenState
    extends ConsumerState<ParentReferralHistoryScreen> {
  ReferralStatus? _filter;

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Referral History',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Referral History',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Track invited referrals and approved reward status.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == null,
                  selectedColor: AppColors.primary,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: _filter == null ? Colors.white : AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _filter = null),
                ),
                for (final status in ReferralStatus.values) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    label: Text(status.label),
                    selected: _filter == status,
                    selectedColor: AppColors.primary,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: _filter == status ? Colors.white : AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _filter = status),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Referral Backend Pending Approval',
            message:
                'No referral ledger table exists in the frozen V1.6.3 database schema.',
          ),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<List<ReferralEntry>>(
            future: ref.read(referralRepositoryProvider).fetchHistory(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const AppSkeletonList(itemCount: 2);
              }
              if (snapshot.hasError) {
                return const AppErrorState(
                  title: 'Unable to Load History',
                  message: 'Could not load referral history right now.',
                );
              }
              final entries = (snapshot.data ?? const <ReferralEntry>[])
                  .where((e) => _filter == null || e.status == _filter)
                  .toList(growable: false);
              if (entries.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.history_rounded,
                    title: 'No Referral Records Yet',
                    message:
                        'Verified referrals will appear here once the referral program is activated.',
                    actionLabel: 'Back to Refer & Earn',
                    onAction: () => context.canPop()
                        ? context.pop()
                        : context.go(UserRoutePaths.parentReferrals),
                  ),
                );
              }
              return Column(
                children: [
                  for (final entry in entries)
                    AppCard(
                      title: entry.inviteeLabel,
                      subtitle:
                          entry.rewardLabel ?? 'Status: ${entry.status.label}',
                      child: const SizedBox.shrink(),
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
