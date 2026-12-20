import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';

/// Phase 3I Attendance screen matching Reference Image 25.
///
/// Honest data boundary: no `attendance` table exists in the frozen V1.6.3
/// 30-table schema. Renders zero fake percentages, counts, or class logs.
class ParentAttendanceScreen extends ConsumerWidget {
  /// Creates a [ParentAttendanceScreen].
  const ParentAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCount = ref.watch(parentMatchesProvider).maybeWhen(
          data: (m) => m
              .where(
                (x) => x.status == 'active' || x.status == 'contact_unlocked',
              )
              .length,
          orElse: () => 0,
        );

    return _TuitionOpsScaffold(
      title: 'Attendance',
      subtitle: 'Track daily classes, attendance and class details.',
      icon: Icons.fact_check_outlined,
      activeCount: activeCount,
      tabs: const ['Attendance', 'Class Log', 'Reports', 'Notes'],
      bannerTitle: 'Attendance Backend Not Yet Enabled',
      bannerMessage:
          'No attendance records table exists in the frozen V1.6.3 database schema. Attendance percentages, calendars, and PDF reports remain unavailable until an approved schema update.',
      emptyTitle: 'No Attendance Records Available',
      emptyMessage:
          'Daily attendance marked by your tutor will appear here once attendance tracking is enabled. Parents cannot mark attendance on a tutor’s behalf.',
      secondaryActionLabel: 'View Active Tuition',
      onSecondaryAction: () => context.push(UserRoutePaths.parentActiveTuition),
    );
  }
}

/// Phase 3I Schedule screen matching Reference Image 26.
///
/// Honest data boundary: no `class_schedules` / `holidays` tables exist in the
/// frozen V1.6.3 schema, and mutually agreed schedule transitions remain gated
/// under **C-02**.
class ParentScheduleScreen extends ConsumerWidget {
  /// Creates a [ParentScheduleScreen].
  const ParentScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCount = ref.watch(parentMatchesProvider).maybeWhen(
          data: (m) => m
              .where(
                (x) => x.status == 'active' || x.status == 'contact_unlocked',
              )
              .length,
          orElse: () => 0,
        );

    return _TuitionOpsScaffold(
      title: 'Schedule',
      subtitle: 'Manage your tuition schedule, upcoming classes and timings.',
      icon: Icons.calendar_month_outlined,
      activeCount: activeCount,
      tabs: const [
        'Schedule',
        'Upcoming',
        'Reschedule',
        'Change Timing',
        'Reminders',
      ],
      bannerTitle: 'Schedule Operations Pending Approval (C-02)',
      bannerMessage:
          'No standalone class-schedule or holiday table exists in V1.6.3. Rescheduling and timing changes require mutual approval workflows under C-02.',
      emptyTitle: 'No Upcoming Classes Scheduled',
      emptyMessage:
          'Confirmed class sessions and weekly timetables will appear here when supported by the backend. Use Messages to coordinate directly with matched tutors.',
      secondaryActionLabel: 'Open Messages',
      onSecondaryAction: () => context.go(UserRoutePaths.parentMessages),
    );
  }
}

/// Phase 3I Payments & Fee History screen matching Reference Image 27.
///
/// Critical business/security rules preserved:
/// - Parent registration and Teacher registration remain **FREE**.
/// - Existing Razorpay flow is strictly for Teacher contact unlock.
/// - No recurring monthly tuition collection, auto-pay, fake paid records, or
///   synthetic invoices are created or displayed.
/// - Refunds remain fail-closed pending **C-01**.
class ParentFeeHistoryScreen extends ConsumerWidget {
  /// Creates a [ParentFeeHistoryScreen].
  const ParentFeeHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCount = ref.watch(parentMatchesProvider).maybeWhen(
          data: (m) => m
              .where(
                (x) => x.status == 'active' || x.status == 'contact_unlocked',
              )
              .length,
          orElse: () => 0,
        );

    return _TuitionOpsScaffold(
      title: 'Payments & Fee History',
      subtitle: 'Review verified payment status and tuition fee policy.',
      icon: Icons.account_balance_wallet_outlined,
      activeCount: activeCount,
      tabs: const ['Overview', 'Pay Fee', 'History', 'Invoices', 'Settings'],
      bannerTitle: 'Parent Registration & Posting are Free',
      bannerMessage:
          'Home Tutorly does not charge a Parent registration fee or operate recurring monthly tuition auto-pay in V1.6.3. Razorpay checkout is currently scoped to authorized Teacher contact unlocks. Refunds remain fail-closed under C-01.',
      emptyTitle: 'No Recurring Tuition Payments',
      emptyMessage:
          'No backend-confirmed tuition fee invoices or pending dues exist for your account. View your checkout status page anytime if a server-authorized order is issued.',
      secondaryActionLabel: 'Open Secure Checkout',
      onSecondaryAction: () => context.push(UserRoutePaths.parentPayment),
    );
  }
}

/// Phase 3I Learning Progress screen matching Reference Image 28.
///
/// Honest data boundary: no `assessments` / `learning_goals` /
/// `learning_progress` tables exist in V1.6.3. Zero fake scores, charts, or
/// tutor remarks are rendered.
class ParentLearningProgressScreen extends ConsumerWidget {
  /// Creates a [ParentLearningProgressScreen].
  const ParentLearningProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCount = ref.watch(parentMatchesProvider).maybeWhen(
          data: (m) => m
              .where(
                (x) => x.status == 'active' || x.status == 'contact_unlocked',
              )
              .length,
          orElse: () => 0,
        );

    return _TuitionOpsScaffold(
      title: 'Learning Progress',
      subtitle:
          "Track your child's learning, subject-wise performance and growth.",
      icon: Icons.trending_up_rounded,
      activeCount: activeCount,
      tabs: const ['Overview', 'Subjects', 'Goals', 'Tests', 'Reports'],
      bannerTitle: 'Progress Tracking Not Yet Enabled',
      bannerMessage:
          'No assessments, learning-goals, or progress-trend tables exist in the frozen V1.6.3 schema. Fake scores, charts, and remarks are intentionally never displayed.',
      emptyTitle: 'No Progress Reports Yet',
      emptyMessage:
          'Once academic assessments and tutor remarks are supported by the backend, verified progress summaries will appear here.',
      secondaryActionLabel: 'Discuss in Messages',
      onSecondaryAction: () => context.go(UserRoutePaths.parentMessages),
    );
  }
}

class _TuitionOpsScaffold extends StatelessWidget {
  const _TuitionOpsScaffold({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.activeCount,
    required this.tabs,
    required this.bannerTitle,
    required this.bannerMessage,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.secondaryActionLabel,
    required this.onSecondaryAction,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final int activeCount;
  final List<String> tabs;
  final String bannerTitle;
  final String bannerMessage;
  final String emptyTitle;
  final String emptyMessage;
  final String secondaryActionLabel;
  final VoidCallback onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: title,
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              if (activeCount > 0)
                AppBadge(
                  label: '$activeCount Active',
                  variant: AppBadgeVariant.success,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: i == 0 ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: i == 0
                            ? AppColors.primary
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      tabs[i],
                      style: AppTypography.labelSmall.copyWith(
                        color: i == 0 ? Colors.white : AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (i < tabs.length - 1)
                    const SizedBox(width: AppSpacing.xs + 2),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: bannerTitle,
            message: bannerMessage,
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: AppEmptyState(
              icon: icon,
              title: emptyTitle,
              message: emptyMessage,
              actionLabel: secondaryActionLabel,
              onAction: onSecondaryAction,
            ),
          ),
        ],
      ),
    );
  }
}
