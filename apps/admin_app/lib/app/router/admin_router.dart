import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../features/authentication/presentation/admin_sign_in_screen.dart';
import '../../features/authentication/presentation/admin_unauthorized_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../shared/widgets/admin_section_screen.dart';

/// Route paths for the Home Tutorly Admin Application.
abstract final class AdminRoutePaths {
  /// Admin sign-in route.
  static const String signIn = SharedRoutePaths.signIn;

  /// Unauthorized / suspended access denial route.
  static const String unauthorized = '/unauthorized';

  /// Admin overview dashboard.
  static const String dashboard = '/dashboard';

  /// Users management section.
  static const String users = '/users';

  /// Teachers management section.
  static const String teachers = '/teachers';

  /// Parents management section.
  static const String parents = '/parents';

  /// Teacher verification queue.
  static const String verification = '/verification';

  /// Parent-teacher matching section.
  static const String matching = '/matching';

  /// Payments & payouts section.
  static const String payments = '/payments';

  /// Support tickets section.
  static const String support = '/support';

  /// Platform settings section.
  static const String settings = '/settings';
}

/// Computes the deterministic fail-closed redirect for the Admin App router.
///
/// Only active accounts holding `admin` or `super_admin` (`resolveAdminRole()`)
/// may access admin console routes. `activeUserRole` (Parent/Teacher UI state)
/// is strictly ignored.
String? resolveAdminAppRedirect(AppUser? user, String location) {
  if (user == null) {
    return location == AdminRoutePaths.signIn ? null : AdminRoutePaths.signIn;
  }

  final adminRole = user.resolveAdminRole();
  if (adminRole == null) {
    return location == AdminRoutePaths.unauthorized
        ? null
        : AdminRoutePaths.unauthorized;
  }

  if (location == AdminRoutePaths.signIn ||
      location == AdminRoutePaths.unauthorized ||
      location == SharedRoutePaths.root) {
    return AdminRoutePaths.dashboard;
  }

  return null;
}

class _AdminRouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Provides the guarded [GoRouter] instance for the Home Tutorly Admin App.
final adminRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AdminRouterRefreshNotifier();
  ref.listen<AppUser?>(
    currentAppUserProvider,
    (_, __) => refreshNotifier.notify(),
  );
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AdminRoutePaths.signIn,
    refreshListenable: refreshNotifier,
    redirect: (context, state) => resolveAdminAppRedirect(
      ref.read(currentAppUserProvider),
      state.matchedLocation,
    ),
    errorBuilder: (context, state) => RouterErrorScreen(
      error: state.error,
      fallbackRoute: AdminRoutePaths.dashboard,
    ),
    routes: [
      GoRoute(
        path: AdminRoutePaths.signIn,
        builder: (context, state) => const AdminSignInScreen(),
      ),
      GoRoute(
        path: AdminRoutePaths.unauthorized,
        builder: (context, state) => const AdminUnauthorizedScreen(),
      ),
      GoRoute(
        path: AdminRoutePaths.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: AdminRoutePaths.users,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Users',
          currentRoute: AdminRoutePaths.users,
          description: 'User directory and account controls will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.teachers,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Teachers',
          currentRoute: AdminRoutePaths.teachers,
          description: 'Teacher profiles and status management will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.parents,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Parents',
          currentRoute: AdminRoutePaths.parents,
          description: 'Parent accounts and request history will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.verification,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Verification',
          currentRoute: AdminRoutePaths.verification,
          description: 'Teacher document verification queue will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.matching,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Matching',
          currentRoute: AdminRoutePaths.matching,
          description: 'Parent-teacher matching oversight will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.payments,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Payments',
          currentRoute: AdminRoutePaths.payments,
          description: 'Billing, payouts, and ledger views will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.support,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Support',
          currentRoute: AdminRoutePaths.support,
          description: 'Support tickets and escalations will live here.',
        ),
      ),
      GoRoute(
        path: AdminRoutePaths.settings,
        builder: (context, state) => const AdminSectionScreen(
          title: 'Settings',
          currentRoute: AdminRoutePaths.settings,
          description: 'Platform configuration and roles will live here.',
        ),
      ),
      GoRoute(
        path: SharedRoutePaths.designSystem,
        builder: (context, state) => const DesignSystemPlaygroundScreen(),
      ),
    ],
  );
});
