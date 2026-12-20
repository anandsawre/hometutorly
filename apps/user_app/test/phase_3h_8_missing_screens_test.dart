import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/parent_extras/presentation/parent_info_feedback_screens.dart';
import 'package:user_app/features/parent_extras/presentation/parent_preference_security_screens.dart';
import 'package:user_app/features/parent_extras/presentation/parent_referral_screens.dart';

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

class _FakeUserNotifier extends CurrentAppUserNotifier {
  _FakeUserNotifier(this._user);

  final AppUser? _user;

  @override
  AppUser? build() => _user;

  @override
  Future<AppUser?> refresh() async => state;
}

const _parentUser = AppUser(
  id: 'parent-8m',
  fullName: 'Nisha Gupta',
  email: 'nisha@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('8 Missing Parent Screens — RBAC & Honest Boundaries', () {
    test('all 8 routes stay strictly guarded under Parent RBAC', () {
      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      for (final path in const [
        UserRoutePaths.parentReferrals,
        UserRoutePaths.parentReferralHistory,
        UserRoutePaths.parentAbout,
        UserRoutePaths.parentFeedback,
        UserRoutePaths.parentAppUpdate,
        UserRoutePaths.parentNotificationSettings,
        UserRoutePaths.parentLanguageSettings,
        UserRoutePaths.parentSecuritySettings,
      ]) {
        expect(resolveUserAppRedirect(null, path), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(teacherUser, path),
          UserRoutePaths.teacherHome,
        );
        expect(resolveUserAppRedirect(_parentUser, path), isNull);
      }
    });

    testWidgets('Refer & Earn shows honest inactive state without fake ₹100',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentReferAndEarnScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Referral Program Not Yet Active'), findsOneWidget);
      expect(find.textContaining('₹100'), findsNothing);
    });

    testWidgets('Referral History renders honest empty state', (tester) async {
      await tester.pumpWidget(_wrap(const ParentReferralHistoryScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Referral Backend Pending Approval'), findsOneWidget);
      expect(find.text('No Referral Records Yet'), findsOneWidget);
    });

    testWidgets('About Home Tutorly renders version and policy links',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentAboutScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Home Tutorly'), findsOneWidget);
      expect(find.text('v0.1.0+1'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
    });

    testWidgets(
        'App Feedback validates and reports unavailable backend honestly',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentAppFeedbackScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Feedback Backend Not Yet Configured'), findsOneWidget);
      await tester.ensureVisible(find.text('Submit Feedback'));
      await tester.tap(find.text('Submit Feedback'));
      await tester.pumpAndSettle();
      expect(
        find.text('Select a star rating before submitting.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'App Update shows installed version without fake latest version',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentAppUpdateScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('0.1.0 (Build 1)'), findsOneWidget);
      expect(
        find.text('Remote Update Endpoint Not Configured'),
        findsOneWidget,
      );
      await tester.tap(find.text('Check for Updates'));
      await tester.pumpAndSettle();
      expect(find.text('Update Check Result'), findsOneWidget);
    });

    testWidgets(
        'Notification Settings locks security alerts ON & saves locally',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentNotificationSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Local Session Preferences Only'), findsOneWidget);
      await tester.ensureVisible(find.text('Save Preferences'));
      await tester.tap(find.text('Save Preferences'));
      await tester.pumpAndSettle();
      expect(find.text('Preferences Saved Locally'), findsOneWidget);
    });

    testWidgets('Language Settings shows English active and Hindi pending',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentLanguageSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('English (English)'), findsOneWidget);
      expect(find.text('Hindi (हिन्दी)'), findsOneWidget);
      expect(find.text('Translation pending — unavailable'), findsOneWidget);
    });

    testWidgets('Security Settings avoids fake 2FA/biometric toggles',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentSecuritySettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Password Recovery'), findsOneWidget);
      expect(find.text('Two-Step Verification (MFA)'), findsOneWidget);
      expect(find.text('Biometric Login'), findsOneWidget);
      expect(find.text('Unavailable'), findsWidgets);
    });
  });
}
