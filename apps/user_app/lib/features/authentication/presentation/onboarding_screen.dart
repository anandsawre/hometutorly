import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/home_tutorly_entry_components.dart';

/// Phase 1 redesigned 2-page swipeable Onboarding Intro flow:
/// - Page 0: Find the Best Home Tutor for Your Child
/// - Page 1: Safe & Trusted Learning at Home
class OnboardingIntroScreen extends ConsumerStatefulWidget {
  /// Creates an [OnboardingIntroScreen].
  const OnboardingIntroScreen({
    super.key,
    this.initialPage = 0,
  });

  /// Initial onboarding page (`0` or `1`).
  final int initialPage;

  @override
  ConsumerState<OnboardingIntroScreen> createState() =>
      _OnboardingIntroScreenState();
}

class _OnboardingIntroScreenState extends ConsumerState<OnboardingIntroScreen> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, 1);
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _completeToRoleSelection() {
    ref.read(onboardingIntroCompletedProvider.notifier).state = true;
    context.go(UserRoutePaths.welcome);
  }

  void _handleNext() {
    if (_currentPage == 0) {
      _pageController.animateToPage(
        1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _completeToRoleSelection();
  }

  void _handleBack() {
    if (_currentPage > 0) {
      _pageController.animateToPage(
        _currentPage - 1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const EntryTopWaveBackdrop(),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: EntryBottomCornerWave(height: 82),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top brand header bar with Back (on page 2) and Skip.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: SizedBox(
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_currentPage > 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: _handleBack,
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                          ),
                        const HomeTutorlyLogoLockup.horizontal(
                          markSize: 50,
                          fontSize: 21,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _completeToRoleSelection,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                            ),
                            child: Text(
                              'Skip',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Swipeable onboarding content pages.
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    children: const [
                      _OnboardingPageOne(),
                      _OnboardingPageTwo(),
                    ],
                  ),
                ),
                // Persistent dots & Next pill CTA button.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OnboardingPageDots(activeIndex: _currentPage),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: EntryPillButton(
                          label: 'Next',
                          onPressed: _handleNext,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPageOne extends StatelessWidget {
  const _OnboardingPageOne();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 590;
        final imageHeight = (constraints.maxHeight * 0.56).clamp(245.0, 390.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Photo framed over soft pink organic blob.
                SizedBox(
                  height: imageHeight,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        right: -28,
                        top: 8,
                        width: imageHeight * 0.92,
                        height: imageHeight * 0.92,
                        child: const OrganicBlobShape(
                          color: Color(0xFFFFDEEB),
                        ),
                      ),
                      Positioned.fill(
                        child: PhotoBottomFadeMask(
                          topFade: true,
                          bottomFadeHeight: 0.20,
                          child: Image.asset(
                            'assets/images/parent_child_studying.jpg',
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, 0.45),
                            semanticLabel:
                                'Indian mother and child studying together',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: isCompact ? 29 : 34,
                            fontWeight: FontWeight.w800,
                            height: 1.14,
                            letterSpacing: -0.6,
                            color: AppColors.navy,
                          ),
                          children: const [
                            TextSpan(text: 'Find the Best\n'),
                            TextSpan(
                              text: 'Home Tutor\n',
                              style: TextStyle(color: AppColors.primary),
                            ),
                            TextSpan(text: 'for Your Child'),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const HomeTutorlySwooshUnderline(width: 112),
                      SizedBox(
                        height: isCompact ? AppSpacing.md : AppSpacing.xl,
                      ),
                      const Row(
                        children: [
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.verified_rounded,
                              label: 'Verified\nTutors',
                            ),
                          ),
                          EntryVerticalDivider(height: 52),
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.location_on_rounded,
                              label: 'Near Your\nLocation',
                            ),
                          ),
                          EntryVerticalDivider(height: 52),
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.layers_rounded,
                              label: 'All Classes\n& Subjects',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingPageTwo extends StatelessWidget {
  const _OnboardingPageTwo();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 590;
        final imageHeight = (constraints.maxHeight * 0.53).clamp(235.0, 370.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Laptop learning photo with floating shield badge.
                SizedBox(
                  height: imageHeight,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Positioned(
                        left: -24,
                        top: 4,
                        width: imageHeight * 1.1,
                        height: imageHeight * 0.92,
                        child: const OrganicBlobShape(
                          color: Color(0xFFFFE7F1),
                          mirror: true,
                        ),
                      ),
                      Positioned.fill(
                        child: PhotoBottomFadeMask(
                          topFade: true,
                          bottomFadeHeight: 0.24,
                          child: Image.asset(
                            'assets/images/mother_daughter_laptop.jpg',
                            fit: BoxFit.cover,
                            alignment: const Alignment(-0.22, 0.35),
                            semanticLabel:
                                'Mother and daughter smiling while learning on a laptop',
                          ),
                        ),
                      ),
                      Positioned(
                        right: AppSpacing.md,
                        top: imageHeight * 0.28,
                        child: SafetyShieldBadge(
                          size: isCompact ? 62 : 76,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: isCompact ? 27 : 31,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            letterSpacing: -0.6,
                            color: AppColors.navy,
                          ),
                          children: const [
                            TextSpan(text: 'Safe & Trusted\n'),
                            TextSpan(
                              text: 'Learning at Home',
                              style: TextStyle(color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Verified tutors, secure contact\nand transparent process.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: const Color(0xFF475569),
                          fontSize: isCompact ? 14 : 15.5,
                          fontWeight: FontWeight.w500,
                          height: 1.38,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const HomeTutorlySwooshUnderline(width: 112),
                      SizedBox(
                        height: isCompact ? AppSpacing.md : AppSpacing.lg,
                      ),
                      const Row(
                        children: [
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.groups_rounded,
                              label: 'Verified\nProfiles',
                            ),
                          ),
                          EntryVerticalDivider(height: 52),
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.verified_user_rounded,
                              label: 'Safe &\nSecure',
                            ),
                          ),
                          EntryVerticalDivider(height: 52),
                          Expanded(
                            child: EntryFeatureColumn(
                              icon: Icons.bolt_rounded,
                              label: 'Quick\nMatching',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
