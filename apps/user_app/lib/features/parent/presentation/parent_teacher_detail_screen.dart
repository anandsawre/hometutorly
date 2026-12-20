import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Displays an approved Teacher's public profile, qualifications, experience,
/// weekly availability, and published reviews without exposing private contact PII.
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

class _TeacherProfileBody extends StatelessWidget {
  const _TeacherProfileBody({required this.detail});

  final TeacherPublicDetail detail;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final listing = detail.listing;
    final avgRating = detail.averageRating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppOutlinedButton(
              label: 'Back to Search',
              icon: Icons.arrow_back_outlined,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(UserRoutePaths.parentFindTeachers),
            ),
            PrimaryButton(
              label: 'Post Tuition Requirement',
              icon: Icons.add_circle_outline,
              onPressed: () =>
                  context.push(UserRoutePaths.parentRequirementNew),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const AppStatusBanner(
          title: 'Contact Privacy Protected',
          message:
              'Teacher phone number and email are never exposed during discovery.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppHeroBanner(
          eyebrow: 'Verified Educator',
          title: listing.fullName,
          subtitle: listing.headline?.trim().isNotEmpty == true
              ? listing.headline
              : listing.baseCity,
          leading: AppAvatar(
            label: listing.fullName,
            size: 52,
            verified: true,
          ),
          trailing: const AppBadge(
            label: 'Verified Tutor',
            variant: AppBadgeVariant.success,
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoLine(
                label: 'City & Radius',
                value: listing.baseCity?.trim().isNotEmpty == true
                    ? '${listing.baseCity} · ${listing.serviceRadiusKm} km'
                    : '${listing.serviceRadiusKm} km radius',
              ),
              _InfoLine(
                label: 'Hourly Rate',
                value: _formatRateRange(
                  listing.hourlyRateMin,
                  listing.hourlyRateMax,
                ),
              ),
              _InfoLine(
                label: 'Availability',
                value: listing.isAcceptingStudents
                    ? 'Accepting new students'
                    : 'Not accepting students',
              ),
              if (avgRating != null)
                _InfoLine(
                  label: 'Rating',
                  value:
                      '${avgRating.toStringAsFixed(1)} / 5.0 (${detail.publishedReviews.length} published)',
                ),
              if (listing.bio != null && listing.bio!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                const Text('About Tutor', style: AppTypography.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(listing.bio!.trim(), style: AppTypography.bodyMedium),
              ],
              if (listing.subjects.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Subjects & Grades Taught',
                  style: AppTypography.labelLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final subject in listing.subjects)
                      Chip(
                        label: Text(
                          subject.board != null && subject.board!.isNotEmpty
                              ? '${subject.subjectName} · ${subject.gradeLevel} (${subject.board})'
                              : '${subject.subjectName} · ${subject.gradeLevel}',
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Qualifications',
          subtitle: 'Academic degrees & verified credentials metadata',
          child: detail.qualifications.isEmpty
              ? Text(
                  'No public qualifications listed yet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final qual in detail.qualifications) ...[
                      Text(qual.degree, style: AppTypography.titleSmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        qual.graduationYear != null
                            ? '${qual.institution} · ${qual.graduationYear}'
                            : qual.institution,
                        style: AppTypography.bodySmall.copyWith(
                          color: themeExt.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Teaching Experience',
          child: detail.experience.isEmpty
              ? Text(
                  'No teaching experience records published yet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final exp in detail.experience) ...[
                      Text(exp.roleTitle, style: AppTypography.titleSmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${exp.organization} · ${_formatYearMonth(exp.startDate)} – ${exp.endDate != null ? _formatYearMonth(exp.endDate!) : 'Present'}',
                        style: AppTypography.bodySmall.copyWith(
                          color: themeExt.textSecondary,
                        ),
                      ),
                      if (exp.description != null &&
                          exp.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          exp.description!.trim(),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Weekly Availability Slots',
          child: detail.availability.isEmpty
              ? Text(
                  'No weekly schedule slots published.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                )
              : Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final slot in detail.availability)
                      Chip(
                        label: Text(
                          '${slot.dayLabel}: ${slot.startTime} – ${slot.endTime}',
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Ratings & Published Reviews',
          subtitle:
              'Only moderator-published reviews (is_published = true) appear here.',
          child: detail.publishedReviews.isEmpty
              ? Text(
                  'No published reviews yet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final review in detail.publishedReviews) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 18,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${review.rating} / 5',
                            style: AppTypography.labelLarge,
                          ),
                        ],
                      ),
                      if (review.comment != null &&
                          review.comment!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          review.comment!.trim(),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }
}

String _formatRateRange(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)} / hr';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)} / hr';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)} / hr';
  return 'Negotiable';
}

String _formatYearMonth(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  return '${date.year}-$month';
}
