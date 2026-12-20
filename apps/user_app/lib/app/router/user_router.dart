import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../features/authentication/presentation/account_blocked_screen.dart';
import '../../features/authentication/presentation/forgot_password_screen.dart';
import '../../features/authentication/presentation/onboarding_required_screen.dart';
import '../../features/authentication/presentation/onboarding_screen.dart';
import '../../features/authentication/presentation/profile_setup_screen.dart';
import '../../features/authentication/presentation/register_screen.dart';
import '../../features/authentication/presentation/role_selection_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/authentication/presentation/splash_screen.dart';
import '../../features/authentication/presentation/verification_screen.dart';
import '../../features/authentication/presentation/welcome_screen.dart';
import '../../features/communication/presentation/conversation_chat_screen.dart';
import '../../features/communication/presentation/conversations_list_screen.dart';
import '../../features/communication/presentation/notifications_feed_screen.dart';
import '../../features/communication/presentation/reviews_screen.dart';
import '../../features/communication/presentation/support_ticket_detail_screen.dart';
import '../../features/communication/presentation/support_tickets_screen.dart';
import '../../features/parent/presentation/parent_active_tuition_screen.dart';
import '../../features/parent/presentation/parent_add_child_screen.dart';
import '../../features/parent/presentation/parent_address_setup_screen.dart';
import '../../features/parent/presentation/parent_addresses_screen.dart';
import '../../features/parent/presentation/parent_children_screen.dart';
import '../../features/parent/presentation/parent_compare_tutors_screen.dart';
import '../../features/parent/presentation/parent_edit_child_screen.dart';
import '../../features/parent/presentation/parent_edit_profile_screen.dart';
import '../../features/parent/presentation/parent_find_teachers_screen.dart';
import '../../features/parent/presentation/parent_help_support_screen.dart';
import '../../features/parent/presentation/parent_home_screen.dart';
import '../../features/parent/presentation/parent_match_detail_screen.dart';
import '../../features/parent/presentation/parent_matches_screen.dart';
import '../../features/parent/presentation/parent_notifications_screen.dart';
import '../../features/parent/presentation/parent_payment_screen.dart';
import '../../features/parent/presentation/parent_profile_screen.dart';
import '../../features/parent/presentation/parent_request_connect_screen.dart';
import '../../features/parent/presentation/parent_request_sent_screen.dart';
import '../../features/parent/presentation/parent_requirement_detail_screen.dart';
import '../../features/parent/presentation/parent_requirement_wizard_screen.dart';
import '../../features/parent/presentation/parent_requirements_screen.dart';
import '../../features/parent/presentation/parent_saved_tutors_screen.dart';
import '../../features/parent/presentation/parent_teacher_detail_screen.dart';
import '../../features/parent/presentation/parent_tuition_ops_screens.dart';
import '../../features/parent/presentation/payment_success_screen.dart';
import '../../features/parent_extras/presentation/parent_info_feedback_screens.dart';
import '../../features/parent_extras/presentation/parent_preference_security_screens.dart';
import '../../features/parent_extras/presentation/parent_referral_screens.dart';
import '../../features/settings/presentation/app_settings_screen.dart';
import '../../features/settings/presentation/legal_document_screen.dart';
import '../../features/teacher/presentation/teacher_availability_screen.dart';
import '../../features/teacher/presentation/teacher_documents_screen.dart';
import '../../features/teacher/presentation/teacher_edit_profile_screen.dart';
import '../../features/teacher/presentation/teacher_experience_screen.dart';
import '../../features/teacher/presentation/teacher_home_screen.dart';
import '../../features/teacher/presentation/teacher_match_unlock_screen.dart';
import '../../features/teacher/presentation/teacher_matches_screen.dart';
import '../../features/teacher/presentation/teacher_onboarding_wizard_screen.dart';
import '../../features/teacher/presentation/teacher_opportunities_screen.dart';
import '../../features/teacher/presentation/teacher_opportunity_detail_screen.dart';
import '../../features/teacher/presentation/teacher_payment_detail_screen.dart';
import '../../features/teacher/presentation/teacher_payment_history_screen.dart';
import '../../features/teacher/presentation/teacher_payment_processing_screen.dart';
import '../../features/teacher/presentation/teacher_payment_receipt_screen.dart';
import '../../features/teacher/presentation/teacher_payments_dashboard_screen.dart';
import '../../features/teacher/presentation/teacher_profile_screen.dart';
import '../../features/teacher/presentation/teacher_qualifications_screen.dart';
import '../../features/teacher/presentation/teacher_subjects_screen.dart';

/// Route paths specific to the User App.
abstract final class UserRoutePaths {
  /// Session bootstrap splash route.
  static const String splash = '/splash';

  /// Welcome & onboarding entry route (Phase 1 Account Role Selection).
  static const String welcome = '/welcome';

  /// Phase 1 swipeable onboarding intro route (Screens 2 & 3).
  static const String onboardingIntro = '/onboarding-intro';

  /// Parent & Teacher registration route.
  static const String register = '/register';

  /// Email & Phone OTP verification route.
  static const String verifyContact = '/verify-contact';

  /// Password reset route.
  static const String forgotPassword = '/forgot-password';

  /// Parent home route.
  static const String parentHome = '/parent';

  /// Parent notifications route.
  static const String parentNotifications = '/parent/notifications';

  /// Parent secure checkout route (fail-closed, zero hardcoded fees).
  static const String parentPayment = '/parent/payment';

  /// Parent backend-verified payment success route.
  static const String parentPaymentSuccess = '/parent/payment/success';

  /// Parent tutor discovery tab.
  static const String parentFindTeachers = '/parent/find-teachers';

  /// Parent neutral side-by-side tutor comparison route (Phase 3).
  static const String parentCompareTutors = '/parent/compare-tutors';

  /// Parent session-scoped saved/shortlisted tutors route (Phase 3).
  static const String parentSavedTutors = '/parent/saved-tutors';

  /// Parent Request to Connect route template (fail-closed under C-02).
  static const String parentRequestConnect = '/parent/connect/:teacherId';

  /// Builds the Request to Connect route for [teacherId].
  static String parentRequestConnectPath(String teacherId) =>
      '/parent/connect/$teacherId';

  /// Parent backend-confirmed Request Sent screen (Phase 3H).
  static const String parentRequestSent = '/parent/request-sent';

  /// Parent Active Tuition dashboard (Phase 3H).
  static const String parentActiveTuition = '/parent/active-tuition';

  /// Parent Attendance status screen (Phase 3I).
  static const String parentAttendance = '/parent/attendance';

  /// Parent Schedule status screen (Phase 3I).
  static const String parentSchedule = '/parent/schedule';

  /// Parent Payments & Fee History status screen (Phase 3I).
  static const String parentFeeHistory = '/parent/fee-history';

  /// Parent Learning Progress status screen (Phase 3I).
  static const String parentLearningProgress = '/parent/learning-progress';

  /// Parent My Children overview screen (Phase 3I).
  static const String parentChildren = '/parent/children';

  /// Parent 3-step Add Child UI screen (Phase 3I).
  static const String parentAddChild = '/parent/children/add';

  /// Parent Edit Child UI screen (Phase 3J, fail-closed pending schema).
  static const String parentEditChild = '/parent/children/edit';

  /// Parent Help & Support hub (Phase 3J).
  static const String parentHelpSupport = '/parent/help-support';

  /// Parent Refer & Earn screen (Phase 3H 8-screen batch).
  static const String parentReferrals = '/parent/referrals';

  /// Parent Referral History screen (Phase 3H 8-screen batch).
  static const String parentReferralHistory = '/parent/referrals/history';

  /// Parent About Home Tutorly screen (Phase 3H 8-screen batch).
  static const String parentAbout = '/parent/about';

  /// Parent App Feedback screen (Phase 3H 8-screen batch).
  static const String parentFeedback = '/parent/feedback';

  /// Parent App Update screen (Phase 3H 8-screen batch).
  static const String parentAppUpdate = '/parent/app-update';

  /// Parent Notification Settings screen (Phase 3H 8-screen batch).
  static const String parentNotificationSettings =
      '/parent/notification-settings';

  /// Parent Language Settings screen (Phase 3H 8-screen batch).
  static const String parentLanguageSettings = '/parent/language-settings';

  /// Parent Security Settings screen (Phase 3H 8-screen batch).
  static const String parentSecuritySettings = '/parent/security-settings';

  /// Approved teacher public profile route template.
  static const String parentTeacherDetail = '/parent/find-teachers/:teacherId';

  /// Builds the teacher public profile route for [teacherId].
  static String parentTeacherDetailPath(String teacherId) =>
      '/parent/find-teachers/$teacherId';

  /// Parent requirements tab.
  static const String parentRequirements = '/parent/requirements';

  /// Parent tuition requirement creation wizard route.
  static const String parentRequirementNew = '/parent/requirements/new';

  /// Parent tuition requirement detail route template.
  static const String parentRequirementDetail = '/parent/requirements/:reqId';

  /// Builds the requirement detail route for [reqId].
  static String parentRequirementDetailPath(String reqId) =>
      '/parent/requirements/$reqId';

  /// Parent tuition requirement edit wizard route template.
  static const String parentRequirementEdit =
      '/parent/requirements/:reqId/edit';

  /// Builds the requirement edit route for [reqId].
  static String parentRequirementEditPath(String reqId) =>
      '/parent/requirements/$reqId/edit';

  /// Parent assigned matches route.
  static const String parentMatches = '/parent/matches';

  /// Parent single match detail route template.
  static const String parentMatchDetail = '/parent/matches/:matchId';

  /// Builds the parent match detail route for [matchId].
  static String parentMatchDetailPath(String matchId) =>
      '/parent/matches/$matchId';

  /// Parent messages tab (Milestone 3E).
  static const String parentMessages = '/parent/messages';

  /// Parent chat thread detail route template.
  static const String parentMessageDetail = '/parent/messages/:conversationId';

  /// Builds the Parent chat detail route for [conversationId].
  static String parentMessageDetailPath(String conversationId) =>
      '/parent/messages/$conversationId';

  /// Parent support tickets list route.
  static const String parentSupport = '/parent/support';

  /// Parent support ticket detail route template.
  static const String parentSupportDetail = '/parent/support/:ticketId';

  /// Builds the Parent support ticket detail route for [ticketId].
  static String parentSupportDetailPath(String ticketId) =>
      '/parent/support/$ticketId';

  /// Parent reviews & moderation visibility route.
  static const String parentReviews = '/parent/reviews';

  /// Parent application settings route.
  static const String parentSettings = '/parent/settings';

  /// Parent privacy policy route.
  static const String parentPrivacy = '/parent/privacy';

  /// Parent terms of service route.
  static const String parentTerms = '/parent/terms';

  /// Parent profile tab.
  static const String parentProfile = '/parent/profile';

  /// Parent full profile and preferences editor route.
  static const String parentProfileEdit = '/parent/profile/edit';

  /// Parent saved addresses management route.
  static const String parentAddresses = '/parent/addresses';

  /// Parent initial profile setup route.
  static const String parentProfileSetup = '/parent/profile-setup';

  /// Parent location and address setup route.
  static const String parentAddressSetup = '/parent/address-setup';

  /// Teacher home route.
  static const String teacherHome = '/teacher';

  /// Teacher multi-step onboarding wizard route.
  static const String teacherOnboarding = '/teacher/onboarding';

  /// Teacher tuition opportunities tab.
  static const String teacherOpportunities = '/teacher/opportunities';

  /// Teacher open opportunity detail route template.
  static const String teacherOpportunityDetail =
      '/teacher/opportunities/:reqId';

  /// Builds the opportunity detail route for [reqId].
  static String teacherOpportunityDetailPath(String reqId) =>
      '/teacher/opportunities/$reqId';

  /// Teacher assigned matches route.
  static const String teacherMatches = '/teacher/matches';

  /// Teacher match detail and parent-contact unlock route template.
  static const String teacherMatchUnlock = '/teacher/matches/:matchId';

  /// Teacher dedicated Razorpay payment processing route template.
  static const String teacherMatchProcessing =
      '/teacher/matches/:matchId/processing';

  /// Teacher payment dashboard tab (Milestone 3D).
  static const String teacherPayments = '/teacher/payments';

  /// Teacher searchable & paginated payment history route (Milestone 3D).
  static const String teacherPaymentHistory = '/teacher/payments/history';

  /// Teacher individual payment & refund detail route template.
  static const String teacherPaymentDetail = '/teacher/payments/:paymentId';

  /// Teacher verified payment receipt & export route template.
  static const String teacherPaymentReceipt =
      '/teacher/payments/:paymentId/receipt';

  /// Teacher profile tab.
  static const String teacherProfile = '/teacher/profile';

  /// Complete Teacher profile editor route.
  static const String teacherProfileEdit = '/teacher/profile/edit';

  /// Teacher qualifications management route.
  static const String teacherQualifications = '/teacher/qualifications';

  /// Teacher teaching experience management route.
  static const String teacherExperience = '/teacher/experience';

  /// Teacher subjects & class levels management route.
  static const String teacherSubjects = '/teacher/subjects';

  /// Teacher service area & availability management route.
  static const String teacherAvailability = '/teacher/availability';

  /// Teacher verification status & document upload route.
  static const String teacherDocuments = '/teacher/documents';

  /// Teacher conversations list route (Milestone 3E).
  static const String teacherMessages = '/teacher/messages';

  /// Teacher chat thread detail route template.
  static const String teacherMessageDetail =
      '/teacher/messages/:conversationId';

  /// Builds the Teacher chat detail route for [conversationId].
  static String teacherMessageDetailPath(String conversationId) =>
      '/teacher/messages/$conversationId';

  /// Teacher notifications feed route.
  static const String teacherNotifications = '/teacher/notifications';

  /// Teacher support tickets list route.
  static const String teacherSupport = '/teacher/support';

  /// Teacher support ticket detail route template.
  static const String teacherSupportDetail = '/teacher/support/:ticketId';

  /// Builds the Teacher support ticket detail route for [ticketId].
  static String teacherSupportDetailPath(String ticketId) =>
      '/teacher/support/$ticketId';

  /// Teacher reviews & moderation status route.
  static const String teacherReviews = '/teacher/reviews';

  /// Teacher application settings route.
  static const String teacherSettings = '/teacher/settings';

  /// Teacher privacy policy route.
  static const String teacherPrivacy = '/teacher/privacy';

  /// Teacher terms of service route.
  static const String teacherTerms = '/teacher/terms';

  /// Teacher initial profile setup route.
  static const String teacherProfileSetup = '/teacher/profile-setup';

  /// Builds the unlock route for a concrete [matchId].
  static String teacherMatchUnlockPath(String matchId) =>
      '/teacher/matches/$matchId';

  /// Builds the payment processing screen route for a concrete [matchId].
  static String teacherMatchProcessingPath(String matchId) =>
      '/teacher/matches/$matchId/processing';

  /// Builds the payment detail route for a concrete [paymentId].
  static String teacherPaymentDetailPath(String paymentId) =>
      '/teacher/payments/$paymentId';

  /// Builds the payment receipt route for a concrete [paymentId].
  static String teacherPaymentReceiptPath(String paymentId) =>
      '/teacher/payments/$paymentId/receipt';

  /// Builds a registration URL pre-selecting `parent` or `teacher`.
  static String registerWithRole(UserRole role) =>
      Uri(path: register, queryParameters: {'role': role.name}).toString();

  /// Builds a verification screen URL after signup or OTP dispatch.
  static String verifyContactPath({
    String? email,
    String? phone,
    UserRole? role,
  }) {
    final query = <String, String>{
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (role != null) 'role': role.name,
    };
    return Uri(
      path: verifyContact,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// Explicit active-role selection route for dual-role users.
  static const String selectRole = '/select-role';

  /// Role onboarding route when no `parent` or `teacher` role is held.
  static const String onboarding = '/onboarding';

  /// Profile setup route reachable while awaiting role provisioning.
  static const String onboardingProfileSetup = '/onboarding/profile-setup';

  /// Fail-closed route when an account is suspended or deactivated.
  static const String accountBlocked = '/account-blocked';
}

const Set<String> _unauthenticatedAllowedPaths = <String>{
  SharedRoutePaths.signIn,
  SharedRoutePaths.designSystem,
  UserRoutePaths.splash,
  UserRoutePaths.onboardingIntro,
  UserRoutePaths.welcome,
  UserRoutePaths.register,
  UserRoutePaths.verifyContact,
  UserRoutePaths.forgotPassword,
};

/// Tracks whether the unauthenticated onboarding intro was completed or skipped
/// during the current app session.
final onboardingIntroCompletedProvider = StateProvider<bool>((ref) => false);

/// Initial route launched by [userRouterProvider]. Defaults to
/// [UserRoutePaths.splash] for the Phase 1 Splash -> Onboarding -> Role
/// Selection entry flow while remaining overridable in focused unit tests.
final userInitialRouteProvider =
    Provider<String>((ref) => UserRoutePaths.splash);

/// Computes the deterministic fail-closed redirect for the User App router.
String? resolveUserAppRedirect(
  AppUser? user,
  String location, {
  UserRole? pendingOnboardingRole,
}) {
  final path = Uri.tryParse(location)?.path ?? location;

  if (user == null) {
    if (_unauthenticatedAllowedPaths.contains(path)) {
      return null;
    }
    return SharedRoutePaths.signIn;
  }

  switch (user.resolveUserAppRole()) {
    case UserAppAccountBlocked():
      return path == UserRoutePaths.accountBlocked
          ? null
          : UserRoutePaths.accountBlocked;
    case UserAppRoleSelectionRequired():
    case UserAppInvalidActiveRole():
      return path == UserRoutePaths.selectRole
          ? null
          : UserRoutePaths.selectRole;
    case UserAppOnboardingRequired():
      if (path == UserRoutePaths.onboarding ||
          path == UserRoutePaths.onboardingProfileSetup) {
        return null;
      }
      return UserRoutePaths.onboarding;
    case UserAppSingleRoleAvailable(:final role):
    case UserAppRoleResolved(:final role):
      final targetHome = role == UserRole.teacher
          ? UserRoutePaths.teacherHome
          : UserRoutePaths.parentHome;
      if (path == targetHome ||
          path.startsWith('$targetHome/') ||
          path == SharedRoutePaths.designSystem) {
        return null;
      }
      if (pendingOnboardingRole == role) {
        return role == UserRole.teacher
            ? UserRoutePaths.teacherOnboarding
            : UserRoutePaths.parentProfileSetup;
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
  ref.listen<UserRole?>(
    pendingOnboardingRoleProvider,
    (_, __) => refreshNotifier.notify(),
  );
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: ref.read(userInitialRouteProvider),
    refreshListenable: refreshNotifier,
    redirect: (context, state) => resolveUserAppRedirect(
      ref.read(currentAppUserProvider),
      state.matchedLocation,
      pendingOnboardingRole: ref.read(pendingOnboardingRoleProvider),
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
        path: UserRoutePaths.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.onboardingIntro,
        builder: (context, state) {
          final page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 0;
          return OnboardingIntroScreen(initialPage: page);
        },
      ),
      GoRoute(
        path: UserRoutePaths.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.register,
        builder: (context, state) {
          final roleParam = state.uri.queryParameters['role'];
          final initialRole =
              roleParam == 'teacher' ? UserRole.teacher : UserRole.parent;
          return RegisterScreen(initialRole: initialRole);
        },
      ),
      GoRoute(
        path: UserRoutePaths.verifyContact,
        builder: (context, state) {
          final roleParam = state.uri.queryParameters['role'];
          final requestedRole = roleParam == 'teacher'
              ? UserRole.teacher
              : roleParam == 'parent'
                  ? UserRole.parent
                  : null;
          return VerificationScreen(
            email: state.uri.queryParameters['email'],
            phone: state.uri.queryParameters['phone'],
            requestedRole: requestedRole,
          );
        },
      ),
      GoRoute(
        path: UserRoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentHome,
        builder: (context, state) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentNotifications,
        builder: (context, state) => const ParentNotificationsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentPayment,
        builder: (context, state) => const ParentPaymentScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentPaymentSuccess,
        builder: (context, state) => PaymentSuccessScreen(
          record: state.extra is VerifiedPaymentRecord
              ? state.extra! as VerifiedPaymentRecord
              : null,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentFindTeachers,
        builder: (context, state) => const ParentFindTeachersScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentCompareTutors,
        builder: (context, state) => const ParentCompareTutorsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentSavedTutors,
        builder: (context, state) => const ParentSavedTutorsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequestConnect,
        builder: (context, state) => ParentRequestConnectScreen(
          teacherId: state.pathParameters['teacherId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequestSent,
        builder: (context, state) => ParentRequestSentScreen(
          request: state.extra is ConfirmedConnectRequest
              ? state.extra! as ConfirmedConnectRequest
              : null,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentActiveTuition,
        builder: (context, state) => const ParentActiveTuitionScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAttendance,
        builder: (context, state) => const ParentAttendanceScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentSchedule,
        builder: (context, state) => const ParentScheduleScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentFeeHistory,
        builder: (context, state) => const ParentFeeHistoryScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentLearningProgress,
        builder: (context, state) => const ParentLearningProgressScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentChildren,
        builder: (context, state) => const ParentChildrenScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAddChild,
        builder: (context, state) => const ParentAddChildScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentEditChild,
        builder: (context, state) => const ParentEditChildScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentHelpSupport,
        builder: (context, state) => const ParentHelpSupportScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentReferrals,
        builder: (context, state) => const ParentReferAndEarnScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentReferralHistory,
        builder: (context, state) => const ParentReferralHistoryScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAbout,
        builder: (context, state) => const ParentAboutScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentFeedback,
        builder: (context, state) => const ParentAppFeedbackScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAppUpdate,
        builder: (context, state) => const ParentAppUpdateScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentNotificationSettings,
        builder: (context, state) => const ParentNotificationSettingsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentLanguageSettings,
        builder: (context, state) => const ParentLanguageSettingsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentSecuritySettings,
        builder: (context, state) => const ParentSecuritySettingsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentTeacherDetail,
        builder: (context, state) => ParentTeacherDetailScreen(
          teacherId: state.pathParameters['teacherId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequirements,
        builder: (context, state) => const ParentRequirementsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequirementNew,
        builder: (context, state) => const ParentRequirementWizardScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequirementDetail,
        builder: (context, state) => ParentRequirementDetailScreen(
          requirementId: state.pathParameters['reqId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentRequirementEdit,
        builder: (context, state) => ParentRequirementWizardScreen(
          requirementId: state.pathParameters['reqId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentMatches,
        builder: (context, state) => const ParentMatchesScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentMatchDetail,
        builder: (context, state) => ParentMatchDetailScreen(
          matchId: state.pathParameters['matchId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentMessages,
        builder: (context, state) => const ConversationsListScreen(
          role: UserRole.parent,
          activeRoutePath: UserRoutePaths.parentMessages,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentMessageDetail,
        builder: (context, state) => ConversationChatScreen(
          conversationId: state.pathParameters['conversationId'] ?? '',
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentSupport,
        builder: (context, state) => const SupportTicketsScreen(
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentSupportDetail,
        builder: (context, state) => SupportTicketDetailScreen(
          ticketId: state.pathParameters['ticketId'] ?? '',
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentReviews,
        builder: (context, state) => const ReviewsScreen(
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentSettings,
        builder: (context, state) => const AppSettingsScreen(
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentPrivacy,
        builder: (context, state) => const LegalDocumentScreen(
          type: LegalDocumentType.privacyPolicy,
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentTerms,
        builder: (context, state) => const LegalDocumentScreen(
          type: LegalDocumentType.termsOfService,
          role: UserRole.parent,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.parentProfile,
        builder: (context, state) => const ParentProfileScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentProfileEdit,
        builder: (context, state) => const ParentEditProfileScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAddresses,
        builder: (context, state) => const ParentAddressesScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentProfileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.parentAddressSetup,
        builder: (context, state) => const ParentAddressSetupScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherHome,
        builder: (context, state) => const TeacherHomeScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherOnboarding,
        builder: (context, state) => const TeacherOnboardingWizardScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherOpportunities,
        builder: (context, state) => const TeacherOpportunitiesScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherOpportunityDetail,
        builder: (context, state) => TeacherOpportunityDetailScreen(
          requirementId: state.pathParameters['reqId'] ?? '',
        ),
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
        path: UserRoutePaths.teacherMatchProcessing,
        builder: (context, state) => TeacherPaymentProcessingScreen(
          matchId: state.pathParameters['matchId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherPayments,
        builder: (context, state) => const TeacherPaymentsDashboardScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherPaymentHistory,
        builder: (context, state) => const TeacherPaymentHistoryScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherPaymentDetail,
        builder: (context, state) => TeacherPaymentDetailScreen(
          paymentId: state.pathParameters['paymentId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherPaymentReceipt,
        builder: (context, state) => TeacherPaymentReceiptScreen(
          paymentId: state.pathParameters['paymentId'] ?? '',
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherProfile,
        builder: (context, state) => const TeacherProfileScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherProfileEdit,
        builder: (context, state) => const TeacherEditProfileScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherQualifications,
        builder: (context, state) => const TeacherQualificationsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherExperience,
        builder: (context, state) => const TeacherExperienceScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherSubjects,
        builder: (context, state) => const TeacherSubjectsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherAvailability,
        builder: (context, state) => const TeacherAvailabilityScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherDocuments,
        builder: (context, state) => const TeacherDocumentsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherMessages,
        builder: (context, state) => const ConversationsListScreen(
          role: UserRole.teacher,
          activeRoutePath: UserRoutePaths.teacherHome,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherMessageDetail,
        builder: (context, state) => ConversationChatScreen(
          conversationId: state.pathParameters['conversationId'] ?? '',
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherNotifications,
        builder: (context, state) => const TeacherNotificationsScreen(),
      ),
      GoRoute(
        path: UserRoutePaths.teacherSupport,
        builder: (context, state) => const SupportTicketsScreen(
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherSupportDetail,
        builder: (context, state) => SupportTicketDetailScreen(
          ticketId: state.pathParameters['ticketId'] ?? '',
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherReviews,
        builder: (context, state) => const ReviewsScreen(
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherSettings,
        builder: (context, state) => const AppSettingsScreen(
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherPrivacy,
        builder: (context, state) => const LegalDocumentScreen(
          type: LegalDocumentType.privacyPolicy,
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherTerms,
        builder: (context, state) => const LegalDocumentScreen(
          type: LegalDocumentType.termsOfService,
          role: UserRole.teacher,
        ),
      ),
      GoRoute(
        path: UserRoutePaths.teacherProfileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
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
        path: UserRoutePaths.onboardingProfileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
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
