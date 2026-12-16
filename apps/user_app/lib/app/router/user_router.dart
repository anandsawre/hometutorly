import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/parent/presentation/parent_home_screen.dart';
import '../../features/teacher/presentation/teacher_home_screen.dart';

/// Route paths specific to the User App.
abstract final class UserRoutePaths {
  /// Parent home route.
  static const String parentHome = '/parent';

  /// Teacher home route.
  static const String teacherHome = '/teacher';
}

/// Provides the [GoRouter] instance for the Home Tutorly User App.
final userRouterProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: SharedRoutePaths.signIn,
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
        path: SharedRoutePaths.designSystem,
        builder: (context, state) => const DesignSystemPlaygroundScreen(),
      ),
    ],
  ),
);
