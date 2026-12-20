import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/home_tutorly_entry_components.dart';

/// Phase 1 redesigned Splash / Brand Intro screen.
///
/// Hydrates any existing Supabase auth session while displaying the Home
/// Tutorly brand identity, mother-and-child study hero photo, and sweeping
/// Raspberry Pink feature wave. Authenticated users are routed automatically by
/// [resolveUserAppRedirect]; unauthenticated users proceed to Onboarding or
/// Sign In depending on [onboardingIntroCompletedProvider].
class SplashScreen extends ConsumerStatefulWidget {
  /// Creates a [SplashScreen].
  const SplashScreen({
    super.key,
    this.autoNavigateDelay = const Duration(milliseconds: 1600),
  });

  /// Delay before auto-advancing unauthenticated users after session check.
  /// Pass `null` in static visual QA captures to hold on the splash frame.
  final Duration? autoNavigateDelay;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _advanceTimer;
  bool _hasAdvanced = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_hydrateAndSchedule);
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  Future<void> _hydrateAndSchedule() async {
    if (SupabaseInitializer.isInitialized) {
      try {
        await ref.read(currentAppUserProvider.notifier).refresh();
      } on Object {
        // Unauthenticated or transient network failure falls through safely.
      }
    }
    if (!mounted) return;
    if (ref.read(currentAppUserProvider) != null) {
      // GoRouter redirect listener handles authenticated navigation.
      return;
    }

    final delay = widget.autoNavigateDelay;
    if (delay == null) return;
    if (delay == Duration.zero) {
      _advanceToEntryFlow();
      return;
    }
    _advanceTimer = Timer(delay, _advanceToEntryFlow);
  }

  void _advanceToEntryFlow() {
    if (_hasAdvanced || !mounted) return;
    if (ref.read(currentAppUserProvider) != null) return;

    _hasAdvanced = true;
    _advanceTimer?.cancel();
    final completed = ref.read(onboardingIntroCompletedProvider);
    context.go(
      completed ? SharedRoutePaths.signIn : UserRoutePaths.onboardingIntro,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.autoNavigateDelay == null ? null : _advanceToEntryFlow,
        child: Stack(
          children: [
            const EntryTopWaveBackdrop(),
            // Soft blush halo behind the stacked brand logo.
            Positioned(
              top: 56,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 290,
                    height: 290,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFFEBF3).withValues(alpha: 0.90),
                          const Color(0x00FFFFFF),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final h = constraints.maxHeight;
                final isCompact = h < 740;
                final logoSize = isCompact ? 110.0 : 128.0;
                final wordmarkSize = isCompact ? 36.0 : 42.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          isCompact ? AppSpacing.xl : AppSpacing.xxl + 12,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: Column(
                          children: [
                            HomeTutorlyLogoLockup.stacked(
                              markSize: logoSize,
                              fontSize: wordmarkSize,
                            ),
                            SizedBox(
                              height: isCompact ? AppSpacing.xs : AppSpacing.sm,
                            ),
                            Text(
                              'Find Verified Home Tutors\nfor Your Child',
                              textAlign: TextAlign.center,
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.navy,
                                fontSize: isCompact ? 16 : 18,
                                fontWeight: FontWeight.w600,
                                height: 1.28,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs + 2),
                            const HomeTutorlySwooshUnderline(width: 112),
                          ],
                        ),
                      ),
                    ),
                    // Mother & child study photo anchored smoothly above wave.
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: SizedBox(
                          height: double.infinity,
                          width: double.infinity,
                          child: PhotoBottomFadeMask(
                            topFade: true,
                            bottomFadeHeight: 0.04,
                            child: Image.asset(
                              'assets/images/parent_child_studying.jpg',
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, 0.35),
                              semanticLabel:
                                  'Mother guiding her child while studying at home',
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Bottom Raspberry Pink wave with 4 highlights & 3 dots.
                    Transform.translate(
                      offset: const Offset(0, -32),
                      child: SplashBottomWaveContainer(
                        child: ColoredBox(
                          color: Colors.transparent,
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.sm,
                                isCompact ? AppSpacing.sm : AppSpacing.md,
                                AppSpacing.sm,
                                isCompact ? AppSpacing.md : AppSpacing.lg,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Row(
                                    children: [
                                      Expanded(
                                        child: _SplashFeatureItem(
                                          icon: Icons.verified_rounded,
                                          label: 'Verified\nTutors',
                                        ),
                                      ),
                                      EntryVerticalDivider(
                                        height: 46,
                                        color: Color(0x4DFFFFFF),
                                      ),
                                      Expanded(
                                        child: _SplashFeatureItem(
                                          icon: Icons.location_on_rounded,
                                          label: 'Nearby\nMatching',
                                        ),
                                      ),
                                      EntryVerticalDivider(
                                        height: 46,
                                        color: Color(0x4DFFFFFF),
                                      ),
                                      Expanded(
                                        child: _SplashFeatureItem(
                                          icon: Icons.verified_user_rounded,
                                          label: 'Safe &\nReliable',
                                        ),
                                      ),
                                      EntryVerticalDivider(
                                        height: 46,
                                        color: Color(0x4DFFFFFF),
                                      ),
                                      Expanded(
                                        child: _SplashFeatureItem(
                                          icon: Icons.groups_rounded,
                                          label: 'All Classes\n& Subjects',
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: isCompact
                                        ? AppSpacing.md
                                        : AppSpacing.lg,
                                  ),
                                  const OnboardingPageDots(
                                    activeIndex: 0,
                                    onDarkBackground: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            // Fill the 32px bottom seam left by Transform.translate.
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 36,
              child: ColoredBox(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashFeatureItem extends StatelessWidget {
  const _SplashFeatureItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 26,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.labelSmall.copyWith(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              height: 1.22,
            ),
          ),
        ],
      ),
    );
  }
}
