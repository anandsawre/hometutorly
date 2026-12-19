import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/features/teacher/application/teacher_unlock_controller.dart';
import 'package:user_app/features/teacher/data/razorpay_checkout_service.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';
import 'package:user_app/features/teacher/presentation/teacher_match_unlock_screen.dart';
import 'package:user_app/features/teacher/presentation/teacher_matches_screen.dart';

class _WidgetAppUserNotifier extends CurrentAppUserNotifier {
  _WidgetAppUserNotifier(this._user);

  final AppUser _user;

  @override
  AppUser? build() => _user;
}

class _WidgetFakeRepo implements TeacherUnlockRepository {
  VerificationStatus verificationStatus = VerificationStatus.approved;
  List<TeacherMatchSummary> matches = const [];
  PaymentOrderSummary? orderToReturn;
  PaymentVerificationResult? verificationToReturn;
  UnlockedParentContact? contactToReturn;

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async {
    return TeacherUnlockOverview(
      verificationStatus: verificationStatus,
      matches: matches,
    );
  }

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async {
    return matches.firstWhere((m) => m.matchId == matchId);
  }

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) async {
    return orderToReturn!;
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) async {
    return verificationToReturn!;
  }

  @override
  Future<bool> isContactUnlocked(String matchId) async =>
      verificationToReturn?.unlocked == true;

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) async {
    return contactToReturn!;
  }
}

class _WidgetFakeCheckout implements RazorpayCheckoutService {
  _WidgetFakeCheckout(this.outcome);

  final CheckoutOutcome outcome;

  @override
  bool get isSupportedOnCurrentPlatform => true;

  @override
  Future<CheckoutOutcome> openCheckout(RazorpayCheckoutRequest request) async =>
      outcome;
}

const _teacherUser = AppUser(
  id: 'teacher-1',
  email: 'teacher@example.com',
  fullName: 'Teacher Test',
  roles: [UserRole.teacher],
  activeUserRole: UserRole.teacher,
);

const _sampleMatch = TeacherMatchSummary(
  matchId: 'match-ui-1',
  requirementId: 'req-ui-1',
  parentId: 'parent-ui-1',
  teacherId: 'teacher-1',
  status: 'parent_interested',
  studentGrade: '10',
  board: 'CBSE',
  subjects: ['Mathematics', 'Science'],
  sessionsPerWeek: 4,
);

void main() {
  testWidgets(
    'TeacherMatchesScreen shows unapproved banner when verification is pending',
    (tester) async {
      final repo = _WidgetFakeRepo()
        ..verificationStatus = VerificationStatus.pending
        ..matches = const [_sampleMatch];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAppUserProvider
                .overrideWith(() => _WidgetAppUserNotifier(_teacherUser)),
            teacherUnlockRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const TeacherMatchesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verification Approval Required'), findsOneWidget);
      expect(find.text('Grade 10'), findsOneWidget);
      expect(find.textContaining('Mathematics, Science'), findsOneWidget);
      expect(find.text('+919800000001'), findsNothing);
    },
  );

  testWidgets(
    'TeacherMatchUnlockScreen displays server price and reveals contact only after verified unlock',
    (tester) async {
      final repo = _WidgetFakeRepo()
        ..matches = const [_sampleMatch]
        ..orderToReturn = PaymentOrderSummary(
          orderId: 'ord-ui-1',
          matchId: 'match-ui-1',
          purpose: 'contact_unlock',
          gateway: 'razorpay',
          gatewayOrderId: 'order_ui_rzp',
          receipt: 'ord-ui-1',
          amountMinor: 19900,
          currency: 'INR',
          status: PaymentOrderStatus.created,
          expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 20)),
          keyId: 'rzp_test_uiKey',
        )
        ..verificationToReturn = const PaymentVerificationResult(
          orderId: 'ord-ui-1',
          status: PaymentOrderStatus.captured,
          unlocked: true,
        )
        ..contactToReturn = const UnlockedParentContact(
          matchId: 'match-ui-1',
          parentId: 'parent-ui-1',
          parentFullName: 'Synthetic Parent UI',
          parentPhone: '+919800000099',
          city: 'Pune',
          state: 'Maharashtra',
        );

      final checkout = _WidgetFakeCheckout(
        const CheckoutSuccess(
          gatewayPaymentId: 'pay_ui_1',
          gatewayOrderId: 'order_ui_rzp',
          gatewaySignature: 'sig_ui_1',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAppUserProvider
                .overrideWith(() => _WidgetAppUserNotifier(_teacherUser)),
            teacherUnlockRepositoryProvider.overrideWithValue(repo),
            razorpayCheckoutServiceProvider.overrideWithValue(checkout),
            idempotencyKeyGeneratorProvider
                .overrideWithValue(() => 'ui-idem-1'),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const TeacherMatchUnlockScreen(matchId: 'match-ui-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pre-payment: contact is never visible
      expect(find.text('Synthetic Parent UI'), findsNothing);
      expect(find.text('+919800000099'), findsNothing);
      expect(find.text('Fetch Server Unlock Fee'), findsOneWidget);

      // Fetch backend price & order
      await tester.ensureVisible(find.text('Fetch Server Unlock Fee'));
      await tester.tap(find.text('Fetch Server Unlock Fee'));
      await tester.pumpAndSettle();

      expect(find.textContaining('₹199.00'), findsWidgets);
      expect(find.text('Pay ₹199.00 with Razorpay'), findsOneWidget);
      expect(find.text('+919800000099'), findsNothing);

      // Complete Razorpay checkout + verify-payment + get_unlocked_parent_contact
      await tester.ensureVisible(find.text('Pay ₹199.00 with Razorpay'));
      await tester.tap(find.text('Pay ₹199.00 with Razorpay'));
      await tester.pumpAndSettle();

      expect(find.text('Parent Contact Unlocked'), findsOneWidget);
      expect(find.text('Synthetic Parent UI'), findsOneWidget);
      expect(find.text('+919800000099'), findsOneWidget);
      expect(find.text('Pune, Maharashtra'), findsOneWidget);
    },
  );
}
