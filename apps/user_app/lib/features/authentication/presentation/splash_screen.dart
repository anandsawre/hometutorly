import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';

/// Branded session bootstrap splash screen that hydrates active auth state and
/// navigates cleanly to the Welcome or Sign In portal when unauthenticated.
class SplashScreen extends ConsumerStatefulWidget {
  /// Creates a [SplashScreen].
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_hydrateSession);
  }

  Future<void> _hydrateSession() async {
    if (SupabaseInitializer.isInitialized) {
      try {
        await ref.read(currentAppUserProvider.notifier).refresh();
      } on Object {
        // Unauthenticated or transient hydration error falls through to CTA.
      }
    }
    if (mounted) {
      setState(() => _checkingSession = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ResponsiveContainer(
            maxWidth: AppDimensions.maxFormWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: AppBrandMark(
                    subtitle: 'Home Tuition Matching Platform',
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppCard(
                  elevated: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_checkingSession)
                        const AppLoader(
                          message: 'Checking your session securely...',
                        )
                      else ...[
                        Text(
                          'Trusted Home Tuitions Near You',
                          textAlign: TextAlign.center,
                          style: AppTypography.titleLarge.copyWith(
                            color: themeExt.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Connecting Parents seeking dedicated tutors with verified Teachers.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: themeExt.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PrimaryButton(
                          label: 'Get Started',
                          isExpanded: true,
                          onPressed: () => context.go(UserRoutePaths.welcome),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppOutlinedButton(
                          label: 'Sign In',
                          isExpanded: true,
                          onPressed: () => context.go(SharedRoutePaths.signIn),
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
    );
  }
}
