import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_phase3_providers.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

enum _ProfileSectionTab { reviews, qualification, experience, documents }

/// Phase 3 Tutor Public Profile matching Reference Image 11.
///
/// Security invariants strictly preserved:
/// - Never exposes private phone numbers, emails, or document signed URLs.
/// - `Call` action clearly informs the parent that contact remains locked
///   until an authorized match unlock exists.
/// - Only renders published reviews (`is_published = true`) and real metadata.
class ParentTeacherDetailScreen extends ConsumerWidget {
  /// Creates a [ParentTeacherDetailScreen].
  const ParentTeacherDetailScreen({
    required this.teacherId,
    super.key,
  });

  /// Target teacher profile UUID (`teacher_profiles.user_id`).
  final String teacherId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(teacherPublicDetailProvider(teacherId));

    return UserShellScaffold(
      title: 'Teacher Profile',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentFindTeachers,
      body: detailAsync.when(
        loading: () => const AppSkeletonList(),
        error: (error, _) => AppErrorState(
          title: 'Tutor Profile Unavailable',
          message: error is ParentApiException
              ? error.message
              : 'This tutor profile could not be loaded or is not publicly available.',
          onRetry: () => ref.invalidate(teacherPublicDetailProvider(teacherId)),
        ),
        data: (detail) => _TeacherProfileBody(detail: detail),
      ),
    );
  }
}

class _TeacherProfileBody extends ConsumerStatefulWidget {
  const _TeacherProfileBody({required this.detail});

  final TeacherPublicDetail detail;

  @override
  ConsumerState<_TeacherProfileBody> createState() =>
      _TeacherProfileBodyState();
}

class _TeacherProfileBodyState extends ConsumerState<_TeacherProfileBody> {
  _ProfileSectionTab _activeTab = _ProfileSectionTab.reviews;

  void _showContactLockedNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Direct phone numbers stay protected until an authorized match contact unlock is completed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final listing = detail.listing;
    final avgRating = detail.averageRating;
    final isSaved =
        ref.watch(savedTutorIdsProvider).contains(listing.teacherId);
    final isCompared =
        ref.watch(compareTutorIdsProvider).contains(listing.teacherId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top utility row: Back, Save, Compare.
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppOutlinedButton(
              label: 'Back to Search',
              icon: Icons.arrow_back_outlined,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(UserRoutePaths.parentFindTeachers),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.outlined(
                  tooltip: isSaved ? 'Remove from saved tutors' : 'Save tutor',
                  onPressed: () => ref
                      .read(savedTutorIdsProvider.notifier)
                      .toggle(listing.teacherId),
                  icon: Icon(
                    isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton.outlined(
                  tooltip:
                      isCompared ? 'Remove from compare' : 'Add to compare',
                  onPressed: () {
                    final ok = ref
                        .read(compareTutorIdsProvider.notifier)
                        .toggle(listing.teacherId);
                    if (!ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Compare supports up to 3 tutors.'),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    isCompared
                        ? Icons.balance_rounded
                        : Icons.compare_arrows_rounded,
                    color: isCompared ? AppColors.primary : AppColors.navy,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Educator portfolio header matching Ref 11.
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF3E4EA)),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Phase3TutorAvatar(
                name: listing.fullName,
                size: 86,
                verified: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.fullName,
                            style: AppTypography.titleLarge.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                      ],
                    ),
                    if (avgRating != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${avgRating.toStringAsFixed(1)} (${detail.publishedReviews.length} review${detail.publishedReviews.length == 1 ? '' : 's'})',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (listing.headline?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 5),
                      _MetaLine(
                        icon: Icons.school_outlined,
                        text: listing.headline!.trim(),
                      ),
                    ],
                    if (detail.qualifications.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      _MetaLine(
                        icon: Icons.workspace_premium_outlined,
                        text: detail.qualifications.first.degree,
                      ),
                    ],
                    const SizedBox(height: 3),
                    _MetaLine(
                      icon: Icons.location_on_outlined,
                      text: listing.baseCity?.trim().isNotEmpty == true
                          ? '${listing.baseCity} · ${listing.serviceRadiusKm} km radius'
                          : '${listing.serviceRadiusKm} km service radius',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // About Me card.
        if (listing.bio != null && listing.bio!.trim().isNotEmpty) ...[
          AppCard(
            title: 'About Me',
            child: Text(
              listing.bio!.trim(),
              style: AppTypography.bodyMedium.copyWith(
                color: const Color(0xFF334155),
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Three-column real snapshot strip matching Ref 11.
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 520;
            final children = <Widget>[
              _SnapshotBox(
                icon: Icons.menu_book_outlined,
                title: 'Subjects',
                value: listing.subjects.isNotEmpty
                    ? listing.subjects
                        .map((s) => s.subjectName)
                        .toSet()
                        .take(3)
                        .join(', ')
                    : 'Not listed',
              ),
              _SnapshotBox(
                icon: Icons.currency_rupee_rounded,
                title: 'Expected Fee',
                value: _formatRateRange(
                  listing.hourlyRateMin,
                  listing.hourlyRateMax,
                ),
                highlight: true,
              ),
              _SnapshotBox(
                icon: Icons.home_outlined,
                title: 'Status',
                value: listing.isAcceptingStudents
                    ? 'Accepting Students'
                    : 'Currently Full',
              ),
            ];
            if (compact) {
              return Column(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    children[i],
                    if (i < children.length - 1)
                      const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  Expanded(child: children[i]),
                  if (i < children.length - 1)
                    const SizedBox(width: AppSpacing.sm),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),

        // Weekly Availability card.
        AppCard(
          title: 'Availability',
          child: detail.availability.isEmpty
              ? Text(
                  'No weekly schedule slots published yet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                )
              : Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final slot in detail.availability)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${slot.dayLabel}: ${slot.startTime} – ${slot.endTime}',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Tabbed section pills matching Ref 11.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _TabPill(
                label: 'Reviews (${detail.publishedReviews.length})',
                icon: Icons.star_outline_rounded,
                selected: _activeTab == _ProfileSectionTab.reviews,
                onTap: () =>
                    setState(() => _activeTab = _ProfileSectionTab.reviews),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              _TabPill(
                label: 'Qualification',
                icon: Icons.school_outlined,
                selected: _activeTab == _ProfileSectionTab.qualification,
                onTap: () => setState(
                  () => _activeTab = _ProfileSectionTab.qualification,
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              _TabPill(
                label: 'Experience',
                icon: Icons.work_outline_rounded,
                selected: _activeTab == _ProfileSectionTab.experience,
                onTap: () =>
                    setState(() => _activeTab = _ProfileSectionTab.experience),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              _TabPill(
                label: 'Documents',
                icon: Icons.description_outlined,
                selected: _activeTab == _ProfileSectionTab.documents,
                onTap: () =>
                    setState(() => _activeTab = _ProfileSectionTab.documents),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Active tab content.
        _buildTabContent(detail),
        const SizedBox(height: AppSpacing.lg),

        // Bottom actions matching Ref 11 (privacy-safe!).
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: () => context.go(UserRoutePaths.parentMessages),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.primary,
                size: 18,
              ),
              label: const Text('Chat'),
            ),
            OutlinedButton.icon(
              onPressed: _showContactLockedNotice,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              icon: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.primary,
                size: 18,
              ),
              label: const Text('Call'),
            ),
            FilledButton.icon(
              onPressed: () => context.push(
                UserRoutePaths.parentRequestConnectPath(listing.teacherId),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              ),
              icon: const Icon(Icons.calendar_today_rounded, size: 17),
              label: const Text('Request to Connect'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabContent(TeacherPublicDetail detail) {
    switch (_activeTab) {
      case _ProfileSectionTab.reviews:
        return AppCard(
          subtitle: 'Only moderator-published reviews appear here.',
          child: detail.publishedReviews.isEmpty
              ? const Text(
                  'No published reviews yet.',
                  style: TextStyle(color: Color(0xFF64748B)),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final review in detail.publishedReviews) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${review.rating} / 5',
                            style: AppTypography.labelLarge.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      if (review.comment != null &&
                          review.comment!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          review.comment!.trim(),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                      if (review != detail.publishedReviews.last)
                        const Divider(height: AppSpacing.lg),
                    ],
                  ],
                ),
        );
      case _ProfileSectionTab.qualification:
        return AppCard(
          child: detail.qualifications.isEmpty
              ? const Text(
                  'No public qualifications listed yet.',
                  style: TextStyle(color: Color(0xFF64748B)),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final qual in detail.qualifications) ...[
                      Text(
                        qual.degree,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        qual.graduationYear != null
                            ? '${qual.institution} · ${qual.graduationYear}'
                            : qual.institution,
                        style: AppTypography.bodySmall.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      if (qual != detail.qualifications.last)
                        const Divider(height: AppSpacing.md),
                    ],
                  ],
                ),
        );
      case _ProfileSectionTab.experience:
        return AppCard(
          child: detail.experience.isEmpty
              ? const Text(
                  'No teaching experience records published yet.',
                  style: TextStyle(color: Color(0xFF64748B)),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final exp in detail.experience) ...[
                      Text(
                        exp.roleTitle,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${exp.organization} · ${_formatYearMonth(exp.startDate)} – ${exp.endDate != null ? _formatYearMonth(exp.endDate!) : 'Present'}',
                        style: AppTypography.bodySmall.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      if (exp.description != null &&
                          exp.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          exp.description!.trim(),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                      if (exp != detail.experience.last)
                        const Divider(height: AppSpacing.md),
                    ],
                  ],
                ),
        );
      case _ProfileSectionTab.documents:
        return const AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: Color(0xFF15803D),
                size: 22,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Verification documents are kept strictly private and reviewed by platform admins only. Raw documents and signed URLs are never exposed publicly.',
                  style: TextStyle(color: Color(0xFF475569), height: 1.45),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }
}

class _SnapshotBox extends StatelessWidget {
  const _SnapshotBox({
    required this.icon,
    required this.title,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: highlight ? AppColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? const Color(0xFFF3CEDD) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: highlight ? AppColors.primary : AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.navy,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  color: selected ? Colors.white : AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatRateRange(double? min, double? max) {
  if (min == null && max == null) return 'Not listed';
  if (min != null && max != null) {
    if (min == max) return '₹${min.toStringAsFixed(0)}/hr';
    return '₹${min.toStringAsFixed(0)}–${max.toStringAsFixed(0)}/hr';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)}/hr';
  return 'Up to ₹${max!.toStringAsFixed(0)}/hr';
}

String _formatYearMonth(DateTime date) {
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.year}';
}
