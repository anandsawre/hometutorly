import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../features/authentication/presentation/account_blocked_screen.dart';
import '../../features/authentication/presentation/onboarding_required_screen.dart';
import '../../features/authentication/presentation/role_selection_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/parent/presentation/parent_home_screen.dart';
import '../../features/teacher/presentation/teacher_home_screen.dart';
import '../../features/teacher/presentation/teacher_match_unlock_screen.dart';
import '../../features/teacher/presentation/teacher_matches_screen.dart';

/// Route paths specific to the User App.
abstract final class UserRoutePaths {
  /// Parent home route.
  static const String parentHome = '/parent';

  /// Teacher home route.
  static const String teacherHome = '/teacher';

  /// Teacher assigned matches route.
  static const String teacherMatches = '/teacher/matches';

  /// Teacher match detail and parent-contact unlock route template.
  static const String teacherMatchUnlock = '/teacher/matches/:matchId';

  /// Builds the unlock route for a concrete [matchId].
  static String teacherMatchUnlockPath(String matchId) =>
      '/teacher/matches/$matchId';

  /// Explicit active-role selection route for dual-role users.
  static const String selectRole = '/select-role';

  /// Role onboarding route when no `parent` or `teacher` role is held.
  static const String onboarding = '/onboarding';

  /// Fail-closed route when an account is suspended or deactivated.
  static const String accountBlocked = '/account-blocked';
}

/// Computes the deterministic fail-closed redirect for the User App router.
String? resolveUserAppRedirect(AppUser? user, String location) {
  if (user == null) {
    if (location == SharedRoutePaths.signIn ||
        location == SharedRoutePaths.designSystem) {
      return null;
    }
    return SharedRoutePaths.signIn;
  }

  switch (user.resolveUserAppRole()) {
    case UserAppAccountBlocked():
      return location == UserRoutePaths.accountBlocked
          ? null
          : UserRoutePaths.accountBlocked;
    case UserAppRoleSelectionRequired():
    case UserAppInvalidActiveRole():
      return location == UserRoutePaths.selectRole
          ? null
          : UserRoutePaths.selectRole;
    case UserAppOnboardingRequired():
      return location == UserRoutePaths.onboarding
          ? null
          : UserRoutePaths.onboarding;
    case UserAppSingleRoleAvailable(:final role):
    case UserAppRoleResolved(:final role):
      final targetHome = role == UserRole.teacher
          ? UserRoutePaths.teacherHome
          : UserRoutePaths.parentHome;
      if (location == targetHome ||
          location.startsWith('$targetHome/') ||
          location == SharedRoutePaths.designSystem) {
        return null;
      }
      return targetHome;
  }
}

class _UserRouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Provides the guarded [GoRouter] instance for the Home Tutorly User App.
final userRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _UserRouterRefreshNotifier();
  ref.listen<AppUser?>(
    currentAppUserProvider,
    (_, __) => refreshNotifier.notify(),
  );
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: SharedRoutePaths.signIn,
    refreshListenable: refreshNotifier,
    redirect: (context, state) => resolveUserAppRedirect(
      ref.read(currentAppUserProvider),
      state.matchedLocation,
    ),
    errorBuilder: (context, state) => RouterErrorScreen(
      error: state.error,
      fallbackRoute: SharedRoutePaths.signIn,
    ),
    routes: [
      GoRoute(
        path: SharedRoutePaths.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentHome,
        builder: (context, state) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherHome,
        builder: (context, state) => const TeacherHomeScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherMatches,
        builder: (context, state) => const TeacherMatchesScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherMatchUnlock,
        builder: (context, state) => TeacherMatchUnlockScreen(
          matchId: state.pathParameters['matchId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.selectRole,
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.onboarding,
        builder: (context, state) => const OnboardingRequiredScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.accountBlocked,
        builder: (context, state) => const AccountBlockedScreen(),
      ),
      GoRoute(
        path: SharedRoutePaths.designSystem,
        builder: (context, state) => const DesignSystemPlaygroundScreen(),
      ),
    ],
  );
});
