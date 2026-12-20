import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/home_tutorly_entry_components.dart';

/// Phase 1 redesigned Account Role Selection screen (`Parent` or `Teacher`).
///
/// Distinct from the authenticated dual-role switcher (`RoleSelectionScreen` at
/// `/select-role`), this unauthenticated entry screen passes the chosen role
/// directly into the existing registration route (`/register?role=...`).
class WelcomeScreen extends StatefulWidget {
  /// Creates a [WelcomeScreen] defaulting selection to [initialRole].
  const WelcomeScreen({
    super.key,
    this.initialRole = UserRole.parent,
  });

  /// Pre-selected onboarding role (`parent` or `teacher`).
  final UserRole initialRole;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late UserRole _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole == UserRole.teacher
        ? UserRole.teacher
        : UserRole.parent;
  }

  void _handleContinue() {
    context.push(UserRoutePaths.registerWithRole(_selectedRole));
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('${UserRoutePaths.onboardingIntro}?page=1');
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
                // Top bar: Back arrow & centered Home Tutorly lockup.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.sm,
                    0,
                  ),
                  child: SizedBox(
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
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
                      ],
                    ),
                  ),
                ),
                // Main scrollable role selection cards.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxHeight < 580;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - AppSpacing.xl)
                                .clamp(0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Join as a Parent or Teacher',
                                textAlign: TextAlign.center,
                                style: AppTypography.headlineSmall.copyWith(
                                  color: AppColors.navy,
                                  fontSize: isCompact ? 22 : 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Choose your role to get started',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: const Color(0xFF5B697D),
                                  fontSize: isCompact ? 14 : 15.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(
                                height:
                                    isCompact ? AppSpacing.md : AppSpacing.lg,
                              ),
                              _RoleChoiceCard(
                                title: 'Parent',
                                imageAsset:
                                    'assets/images/onboarding_1_hero.png',
                                imageSemanticLabel:
                                    'Mother helping her child study',
                                icon: Icons.groups_rounded,
                                iconBg: AppColors.surface,
                                accentColor: AppColors.primary,
                                blobColor: const Color(0xFFFDE0EC),
                                imageAlignment: Alignment.center,
                                imageScale: 1.08,
                                showBackgroundBlob: false,
                                useMultiplyBlend: true,
                                isSelected: _selectedRole == UserRole.parent,
                                features: const [
                                  'Post tuition requirement',
                                  'Find and connect with tutors',
                                  "Track your child's learning",
                                ],
                                isCompact: isCompact,
                                onTap: () => setState(
                                  () => _selectedRole = UserRole.parent,
                                ),
                              ),
                              SizedBox(
                                height:
                                    isCompact ? AppSpacing.md : AppSpacing.lg,
                              ),
                              _RoleChoiceCard(
                                title: 'Teacher',
                                imageAsset:
                                    'assets/images/female_teacher_books.png',
                                imageSemanticLabel:
                                    'Smiling female teacher holding books',
                                icon: Icons.school_rounded,
                                iconBg: AppColors.teacherSurface,
                                accentColor: AppColors.teacherAccent,
                                blobColor: const Color(0xFFEDE6FE),
                                imageAlignment: const Alignment(0, -0.35),
                                isSelected: _selectedRole == UserRole.teacher,
                                features: const [
                                  'Create your tutor profile',
                                  'Get tuition leads nearby',
                                  'Connect with parents',
                                ],
                                isCompact: isCompact,
                                useMultiplyBlend: true,
                                onTap: () => setState(
                                  () => _selectedRole = UserRole.teacher,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Bottom pinned Continue pill CTA & subtle Sign In link.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xs,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: EntryPillButton(
                          label: 'Continue',
                          onPressed: _handleContinue,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextButton(
                        onPressed: () => context.go(SharedRoutePaths.signIn),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: AppTypography.bodySmall.copyWith(
                              color: const Color(0xFF5B697D),
                              fontWeight: FontWeight.w500,
                            ),
                            children: const [
                              TextSpan(text: 'Already have an account? '),
                              TextSpan(
                                text: 'Sign In',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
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

class _RoleChoiceCard extends StatelessWidget {
  const _RoleChoiceCard({
    required this.title,
    required this.imageAsset,
    required this.imageSemanticLabel,
    required this.icon,
    required this.iconBg,
    required this.accentColor,
    required this.blobColor,
    required this.imageAlignment,
    required this.isSelected,
    required this.features,
    required this.isCompact,
    required this.onTap,
    this.useMultiplyBlend = false,
    this.imageScale = 1.0,
    this.showBackgroundBlob = true,
  });

  final String title;
  final String imageAsset;
  final String imageSemanticLabel;
  final IconData icon;
  final Color iconBg;
  final Color accentColor;
  final Color blobColor;
  final Alignment imageAlignment;
  final bool isSelected;
  final List<String> features;
  final bool isCompact;
  final VoidCallback onTap;
  final bool useMultiplyBlend;
  final double imageScale;
  final bool showBackgroundBlob;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isSelected ? AppColors.primary : const Color(0xFFE0E5EE);
    final bgColor = isSelected ? const Color(0xFFFFF8FB) : Colors.white;
    final imageWidth = isCompact ? 116.0 : 132.0;

    return Semantics(
      selected: isSelected,
      button: true,
      label: '$title role card',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.8 : 1.15,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x1EE30B5D),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x0A102747),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(21),
          child: InkWell(
            borderRadius: BorderRadius.circular(21),
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xs,
                  isCompact ? AppSpacing.xs : AppSpacing.sm,
                  AppSpacing.md,
                  isCompact ? AppSpacing.xs : AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    // Left visual image panel over organic pastel blob.
                    SizedBox(
                      width: imageWidth,
                      height: isCompact ? 140 : 158,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (showBackgroundBlob)
                            Positioned.fill(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: OrganicBlobShape(color: blobColor),
                              ),
                            ),
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Transform.scale(
                                scale: imageScale,
                                alignment: imageAlignment,
                                child: Image.asset(
                                  imageAsset,
                                  fit: useMultiplyBlend
                                      ? BoxFit.contain
                                      : BoxFit.cover,
                                  alignment: imageAlignment,
                                  semanticLabel: imageSemanticLabel,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // Right details: Icon + Title + Radio indicator + 3 bullets.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 36 : 40,
                                height: isCompact ? 36 : 40,
                                decoration: BoxDecoration(
                                  color: iconBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  icon,
                                  color: accentColor,
                                  size: isCompact ? 20 : 22,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  title,
                                  style: AppTypography.titleLarge.copyWith(
                                    color: AppColors.navy,
                                    fontSize: isCompact ? 20 : 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              _SelectionRadioCircle(isSelected: isSelected),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          for (final feature in features) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Container(
                                      width: 17,
                                      height: 17,
                                      decoration: BoxDecoration(
                                        color: accentColor,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      feature,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.navy,
                                        fontSize: isCompact ? 12 : 12.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.28,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionRadioCircle extends StatelessWidget {
  const _SelectionRadioCircle({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? AppColors.primary : const Color(0xFFB7C0CE),
          width: 1.6,
        ),
      ),
      alignment: Alignment.center,
      child: isSelected
          ? const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 15,
            )
          : null,
    );
  }
}
