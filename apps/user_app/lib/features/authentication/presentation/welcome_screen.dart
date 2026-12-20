import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import 'widgets/auth_scaffold.dart';

/// Welcome screen introducing Parent and Teacher journeys and directing new or
/// returning users to registration or sign-in.
class WelcomeScreen extends StatelessWidget {
  /// Creates a [WelcomeScreen].
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return AuthCenteredCardScaffold(
      title: 'Welcome to Home Tutorly',
      subtitle:
          'Choose how you would like to join or sign in to an existing account.',
      badgeLabel: 'Parent & Teacher',
      maxWidth: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RoleBenefitTile(
            icon: Icons.family_restroom_outlined,
            title: 'For Parents & Guardians',
            description:
                'Post home tuition requirements, browse verified teachers, and track matches safely.',
            tint: themeExt.brandSurface,
            accent: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          _RoleBenefitTile(
            icon: Icons.cast_for_education_outlined,
            title: 'For Teachers & Tutors',
            description:
                'Complete verification, review matching tuition opportunities, and unlock parent contacts.',
            tint: themeExt.infoSurface,
            accent: themeExt.info,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Register as Parent',
            icon: Icons.person_add_alt_1_outlined,
            isExpanded: true,
            onPressed: () => context.push(
              UserRoutePaths.registerWithRole(UserRole.parent),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Register as Teacher',
            icon: Icons.school_outlined,
            isExpanded: true,
            onPressed: () => context.push(
              UserRoutePaths.registerWithRole(UserRole.teacher),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppOutlinedButton(
            label: 'Already Registered? Sign In',
            icon: Icons.login_outlined,
            isExpanded: true,
            onPressed: () => context.go(SharedRoutePaths.signIn),
          ),
        ],
      ),
    );
  }
}

class _RoleBenefitTile extends StatelessWidget {
  const _RoleBenefitTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.tint,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color tint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: themeExt.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: 22, color: accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: themeExt.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  description,
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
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
