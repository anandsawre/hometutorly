import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';

enum _ReviewsSectionTab {
  published('Published'),
  mySubmissions('My Submissions'),
  writeReview('Write Review');

  const _ReviewsSectionTab(this.label);

  final String label;
}

/// Parent & Teacher Reviews, Submitted Moderation Status (`C-05`), and
/// Match-Bound Review Submission screen (`/parent/reviews`, `/teacher/reviews`).
class ReviewsScreen extends ConsumerStatefulWidget {
  /// Creates a [ReviewsScreen].
  const ReviewsScreen({
    required this.role,
    super.key,
  });

  /// Active viewer role (`UserRole.parent` or `UserRole.teacher`).
  final UserRole role;

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  final TextEditingController _commentController = TextEditingController();
  _ReviewsSectionTab _tab = _ReviewsSectionTab.published;
  String? _selectedMatchId;
  int _rating = 5;
  bool _isSubmitting = false;
  String? _submitError;
  String? _submitSuccess;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview(EligibleReviewMatch match) async {
    setState(() {
      _isSubmitting = true;
      _submitError = null;
      _submitSuccess = null;
    });

    try {
      await ref.read(reviewSubmitControllerProvider).submitReview(
            role: widget.role,
            matchId: match.matchId,
            revieweeId: match.revieweeId,
            rating: _rating,
            comment: _commentController.text,
          );
      if (!mounted) return;
      _commentController.clear();
      setState(() {
        _isSubmitting = false;
        _selectedMatchId = null;
        _rating = 5;
        _tab = _ReviewsSectionTab.mySubmissions;
        _submitSuccess =
            'Review submitted with Pending Moderation (is_published = false per C-05).';
      });
    } on CommunicationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
      });
    } on ConfigurationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = error.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Unable to submit review right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(reviewsOverviewProvider(widget.role));
    final isParent = widget.role == UserRole.parent;

    return UserShellScaffold(
      title: 'Reviews & Moderation',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: isParent
          ? UserRoutePaths.parentProfile
          : UserRoutePaths.teacherProfile,
      onRefresh: () async {
        ref.invalidate(reviewsOverviewProvider(widget.role));
        await ref.read(reviewsOverviewProvider(widget.role).future);
      },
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
                    : context.go(
                        isParent
                            ? UserRoutePaths.parentProfile
                            : UserRoutePaths.teacherProfile,
                      ),
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: () =>
                    ref.invalidate(reviewsOverviewProvider(widget.role)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppStatusBanner(
            title: 'Pre-Moderated Review Policy (C-05)',
            message:
                'Only moderator-approved reviews (is_published = true) are shown publicly. New submissions default to unpublished until reviewed by an authorized moderator (reviews.moderate).',
            icon: Icons.verified_user_outlined,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_submitSuccess != null) ...[
            AppStatusBanner(
              message: _submitSuccess!,
              variant: AppBadgeVariant.success,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          reviewsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Reviews Unavailable',
                  subtitle: 'Connect Supabase to view and submit match reviews',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Reviews',
                message: error is CommunicationApiException
                    ? error.message
                    : 'Could not load reviews right now.',
                onRetry: () =>
                    ref.invalidate(reviewsOverviewProvider(widget.role)),
              );
            },
            data: (overview) => _buildOverviewContent(context, overview),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewContent(
    BuildContext context,
    ReviewsOverview overview,
  ) {
    final avg = overview.averagePublishedRating;
    final selectedMatch = _resolveSelectedMatch(overview.eligibleMatches);
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHeroBanner(
          eyebrow: 'Verified Feedback',
          title: avg != null
              ? '${avg.toStringAsFixed(1)} / 5.0 Published Rating'
              : 'No Published Ratings Yet',
          subtitle:
              '${overview.publishedReviews.length} published · ${overview.mySubmittedReviews.length} submitted by you · ${overview.eligibleMatches.length} eligible match(es)',
          accentColor: AppColors.accent,
          leading: AppAvatar(
            label: 'RV',
            icon: Icons.star_rounded,
            size: 48,
            backgroundColor: themeExt.warningSurface,
            foregroundColor: AppColors.accent,
          ),
          trailing: const AppBadge(
            label: 'C-05 Guarded',
            variant: AppBadgeVariant.info,
          ),
          footer: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final tab in _ReviewsSectionTab.values)
                ChoiceChip(
                  label: Text(tab.label),
                  selected: _tab == tab,
                  onSelected: (_) => setState(() {
                    _tab = tab;
                    _submitError = null;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (_tab) {
          _ReviewsSectionTab.published => _ReviewsListSection(
              reviews: overview.publishedReviews,
              emptyTitle: 'No Published Reviews Yet',
              emptyMessage:
                  'Moderator-approved reviews for your matches and profile appear here.',
            ),
          _ReviewsSectionTab.mySubmissions => _ReviewsListSection(
              reviews: overview.mySubmittedReviews,
              emptyTitle: 'No Reviews Submitted Yet',
              emptyMessage:
                  'Reviews you submit for matched sessions appear here with their moderation status.',
            ),
          _ReviewsSectionTab.writeReview => overview.eligibleMatches.isEmpty
              ? const AppCard(
                  child: AppEmptyState(
                    icon: Icons.rate_review_outlined,
                    title: 'No Eligible Matches to Review',
                    message:
                        'Each match permits at most one review (`reviews.match_id UNIQUE`). No unreviewed matches are currently available.',
                  ),
                )
              : AppCard(
                  title: 'Submit Pre-Moderated Review',
                  subtitle:
                      'Reviews cannot be edited after submission and publish only after admin moderation',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_submitError != null) ...[
                        AppStatusBanner(
                          message: _submitError!,
                          variant: AppBadgeVariant.error,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Text(
                        'Select Match',
                        style: AppTypography.labelMedium.copyWith(
                          color: themeExt.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final match in overview.eligibleMatches)
                            ChoiceChip(
                              label: Text(
                                match.requirementLabel != null
                                    ? '${match.revieweeLabel} · ${match.requirementLabel}'
                                    : match.revieweeLabel,
                              ),
                              selected: selectedMatch?.matchId == match.matchId,
                              onSelected: (_) => setState(
                                () => _selectedMatchId = match.matchId,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Rating (1 to 5)',
                        style: AppTypography.labelMedium.copyWith(
                          color: themeExt.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          for (var stars = 1; stars <= 5; stars++)
                            ChoiceChip(
                              label: Text('$stars ★'),
                              selected: _rating == stars,
                              onSelected: (_) =>
                                  setState(() => _rating = stars),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _commentController,
                        label: 'Review Comment (Optional)',
                        hintText: 'Share constructive tutoring feedback...',
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: 'Submit Review for Moderation',
                        icon: Icons.rate_review_outlined,
                        isExpanded: true,
                        isLoading: _isSubmitting,
                        onPressed: _isSubmitting || selectedMatch == null
                            ? null
                            : () => _submitReview(selectedMatch),
                      ),
                    ],
                  ),
                ),
        },
      ],
    );
  }

  EligibleReviewMatch? _resolveSelectedMatch(
    List<EligibleReviewMatch> eligible,
  ) {
    if (eligible.isEmpty) return null;
    if (_selectedMatchId != null) {
      for (final m in eligible) {
        if (m.matchId == _selectedMatchId) return m;
      }
    }
    return eligible.first;
  }
}

class _ReviewsListSection extends StatelessWidget {
  const _ReviewsListSection({
    required this.reviews,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<ReviewRecord> reviews;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    if (reviews.isEmpty) {
      return AppCard(
        child: AppEmptyState(
          icon: Icons.reviews_outlined,
          title: emptyTitle,
          message: emptyMessage,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final review in reviews) ...[
          AppCard(
            title: '${review.rating} / 5 ★ Rating',
            subtitle: review.matchContextLabel ?? 'Match ID: ${review.matchId}',
            trailing: AppBadge(
              label: review.isPublished
                  ? 'Published'
                  : 'Pending Moderation (C-05)',
              variant: review.isPublished
                  ? AppBadgeVariant.success
                  : AppBadgeVariant.warning,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (review.comment != null &&
                    review.comment!.trim().isNotEmpty) ...[
                  Text(
                    review.comment!.trim(),
                    style: AppTypography.bodyMedium.copyWith(
                      color: themeExt.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  'Submitted ${formatCommunicationTimestamp(review.createdAt)}',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (review != reviews.last) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
