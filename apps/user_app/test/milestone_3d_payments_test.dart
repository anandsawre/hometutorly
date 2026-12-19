import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/app.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/teacher/application/teacher_payment_providers.dart';
import 'package:user_app/features/teacher/application/teacher_unlock_controller.dart';
import 'package:user_app/features/teacher/data/payment_receipt_actions_service.dart';
import 'package:user_app/features/teacher/data/razorpay_checkout_service.dart';
import 'package:user_app/features/teacher/data/teacher_payment_repository.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_payment_models.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';
import 'package:user_app/features/teacher/presentation/teacher_payment_detail_screen.dart';
import 'package:user_app/features/teacher/presentation/teacher_payment_history_screen.dart';
import 'package:user_app/features/teacher/presentation/teacher_payment_processing_screen.dart';
import 'package:user_app/features/teacher/presentation/teacher_payment_receipt_screen.dart';
import 'package:user_app/features/teacher/presentation/teacher_payments_dashboard_screen.dart';
import 'package:user_app/features/teacher/presentation/widgets/payment_status_components.dart';

class _TestAppUserNotifier extends CurrentAppUserNotifier {
  _TestAppUserNotifier(this._initial);

  final AppUser? _initial;

  @override
  AppUser? build() => _initial;
}

class _FakeTeacherPaymentRepository implements TeacherPaymentRepository {
  _FakeTeacherPaymentRepository(this.records);

  final List<TeacherPaymentRecord> records;
  PaymentApiException? nextError;
  int pageSizeOverride = 20;
  int dashboardLoadCalls = 0;
  int historyLoadCalls = 0;

  @override
  Future<TeacherPaymentDashboardData> loadDashboard() async {
    dashboardLoadCalls += 1;
    if (nextError != null) throw nextError!;
    return TeacherPaymentDashboardData.fromRecords(records);
  }

  @override
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) async {
    historyLoadCalls += 1;
    if (nextError != null) throw nextError!;
    return SupabaseTeacherPaymentRepository.paginateAndFilterRecords(
      records,
      page: page,
      pageSize: pageSizeOverride == 20 ? pageSize : pageSizeOverride,
      category: category,
      searchQuery: searchQuery,
    );
  }

  @override
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId) async {
    if (nextError != null) throw nextError!;
    for (final record in records) {
      if (record.recordId == paymentId ||
          record.transactionId == paymentId ||
          record.orderId == paymentId ||
          record.gatewayPaymentId == paymentId) {
        return record;
      }
    }
    throw const PaymentApiException(
      'Payment record not found or belongs to another account.',
      code: 'PAYMENT_NOT_FOUND',
      statusCode: 404,
    );
  }
}

class _FakeReceiptActionsService implements PaymentReceiptActionsService {
  final List<String> calls = <String>[];

  @override
  Future<ReceiptActionOutcome> shareReceipt(TeacherPaymentRecord record) async {
    calls.add('share:${record.receiptReference}');
    ReceiptDocumentBuilder.buildPlainTextReceipt(record);
    return ReceiptActionOutcome(
      message: 'Receipt shared: ${record.receiptReference}',
    );
  }

  @override
  Future<ReceiptActionOutcome> printReceipt(TeacherPaymentRecord record) async {
    calls.add('print:${record.receiptReference}');
    ReceiptDocumentBuilder.buildPdfBytes(record);
    return ReceiptActionOutcome(
      message: 'Print prepared: ${record.receiptReference}',
    );
  }

  @override
  Future<ReceiptActionOutcome> savePdfReceipt(
    TeacherPaymentRecord record,
  ) async {
    calls.add('pdf:${record.receiptReference}');
    ReceiptDocumentBuilder.buildPdfBytes(record);
    return ReceiptActionOutcome(
      message: 'Saved PDF: ${record.receiptReference}.pdf',
      savedPathOrUri: 'file:///tmp/${record.receiptReference}.pdf',
    );
  }
}

class _FakeUnlockRepository implements TeacherUnlockRepository {
  VerificationStatus verificationStatus = VerificationStatus.approved;
  TeacherMatchSummary match = const TeacherMatchSummary(
    matchId: 'match-3d-1',
    requirementId: 'req-3d-1',
    parentId: 'parent-3d-1',
    teacherId: 'teacher-1',
    status: 'teacher_accepted',
    studentGrade: '10',
    board: 'CBSE',
    subjects: ['Mathematics'],
  );
  Completer<PaymentOrderSummary>? orderCompleter;
  PaymentOrderSummary? orderToReturn;
  Completer<PaymentVerificationResult>? verifyCompleter;
  PaymentVerificationResult? verificationToReturn;
  UnlockedParentContact? contactToReturn;

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async {
    return TeacherUnlockOverview(
      verificationStatus: verificationStatus,
      matches: [match],
    );
  }

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async => match;

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) async {
    if (orderCompleter != null) return orderCompleter!.future;
    return orderToReturn!;
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) async {
    if (verifyCompleter != null) return verifyCompleter!.future;
    return verificationToReturn!;
  }

  @override
  Future<bool> isContactUnlocked(String matchId) async =>
      verificationToReturn?.unlocked == true || match.isUnlocked;

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) async {
    return contactToReturn!;
  }
}

class _FakeCheckoutService implements RazorpayCheckoutService {
  Completer<CheckoutOutcome>? completer;
  CheckoutOutcome? outcome;

  @override
  bool get isSupportedOnCurrentPlatform => true;

  @override
  Future<CheckoutOutcome> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    if (completer != null) return completer!.future;
    return outcome!;
  }
}

const _teacherUser = AppUser(
  id: 'teacher-1',
  email: 'teacher@example.com',
  fullName: 'Aarav Sharma',
  roles: [UserRole.teacher],
  activeUserRole: UserRole.teacher,
);

const _parentUser = AppUser(
  id: 'parent-1',
  email: 'parent@example.com',
  fullName: 'Parent User',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

const _dualRoleInParentMode = AppUser(
  id: 'dual-1',
  email: 'dual@example.com',
  fullName: 'Dual User',
  roles: [UserRole.parent, UserRole.teacher],
  activeUserRole: UserRole.parent,
);

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

List<TeacherPaymentRecord> _sampleRecords() {
  return [
    TeacherPaymentRecord(
      recordId: 'tx-captured-1',
      orderId: 'order-captured-1',
      matchId: 'match-1',
      teacherUserId: 'teacher-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.captured,
      orderStatus: PaymentOrderStatus.captured,
      createdAt: DateTime.utc(2026, 5, 10, 10, 30),
      gatewayOrderId: 'order_rzp_captured_01',
      transactionId: 'tx-captured-1',
      gatewayPaymentId: 'pay_rzp_captured_01',
      paymentMethod: 'upi',
      verifiedAt: DateTime.utc(2026, 5, 10, 10, 31),
      isContactUnlocked: true,
      unlockedAt: DateTime.utc(2026, 5, 10, 10, 31),
      matchStatus: 'contact_unlocked',
      requirementLabel: 'Grade 10 · CBSE · Mathematics',
    ),
    TeacherPaymentRecord(
      recordId: 'order-pending-2',
      orderId: 'order-pending-2',
      matchId: 'match-2',
      teacherUserId: 'teacher-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.pending,
      orderStatus: PaymentOrderStatus.pending,
      createdAt: DateTime.utc(2026, 5, 11, 9),
      expiresAt: DateTime.utc(2026, 5, 11, 9, 30),
      gatewayOrderId: 'order_rzp_pending_02',
      matchStatus: 'teacher_accepted',
      requirementLabel: 'Grade 8 · ICSE · Science',
    ),
    TeacherPaymentRecord(
      recordId: 'order-failed-3',
      orderId: 'order-failed-3',
      matchId: 'match-3',
      teacherUserId: 'teacher-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.failed,
      orderStatus: PaymentOrderStatus.failed,
      createdAt: DateTime.utc(2026, 5, 9, 14),
      gatewayOrderId: 'order_rzp_failed_03',
      matchStatus: 'teacher_accepted',
      requirementLabel: 'Grade 12 · CBSE · Physics',
    ),
    TeacherPaymentRecord(
      recordId: 'tx-refunded-4',
      orderId: 'order-refunded-4',
      matchId: 'match-4',
      teacherUserId: 'teacher-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.refunded,
      orderStatus: PaymentOrderStatus.refunded,
      createdAt: DateTime.utc(2026, 5, 8, 12),
      gatewayOrderId: 'order_rzp_refunded_04',
      transactionId: 'tx-refunded-4',
      gatewayPaymentId: 'pay_rzp_refunded_04',
      paymentMethod: 'card',
      verifiedAt: DateTime.utc(2026, 5, 8, 12, 2),
      reconciliationFlag: ReconciliationFlagType.secondCharge,
      reconciliationReason: 'Duplicate payment capture reviewed by billing ops',
      refunds: [
        TeacherRefundRecord(
          id: 'refund-4',
          transactionId: 'tx-refunded-4',
          amountMinor: 19900,
          status: RefundStatusType.succeeded,
          reason: 'Duplicate gateway capture refund completed',
          gatewayRefundId: 'rfnd_rzp_04',
          createdAt: DateTime.utc(2026, 5, 8, 13),
          updatedAt: DateTime.utc(2026, 5, 8, 13, 5),
        ),
      ],
      matchStatus: 'contact_unlocked',
      requirementLabel: 'Grade 9 · State Board · English',
    ),
  ];
}

Widget _wrapScreen(
  Widget child, {
  required _FakeTeacherPaymentRepository paymentRepo,
  _FakeReceiptActionsService? receiptActions,
  _FakeUnlockRepository? unlockRepo,
  _FakeCheckoutService? checkoutService,
  AppUser? user = _teacherUser,
}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _TestAppUserNotifier(user)),
      teacherPaymentRepositoryProvider.overrideWithValue(paymentRepo),
      if (receiptActions != null)
        paymentReceiptActionsProvider.overrideWithValue(receiptActions),
      if (unlockRepo != null)
        teacherUnlockRepositoryProvider.overrideWithValue(unlockRepo),
      if (checkoutService != null)
        razorpayCheckoutServiceProvider.overrideWithValue(checkoutService),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('Milestone 3D — RBAC, Redirects & Domain Integrity', () {
    test('enforces strict Teacher RBAC on all Milestone 3D routes', () {
      const protectedPaymentRoutes = [
        UserRoutePaths.teacherPayments,
        UserRoutePaths.teacherPaymentHistory,
        '/teacher/payments/tx-captured-1',
        '/teacher/payments/tx-captured-1/receipt',
        '/teacher/matches/match-1/processing',
      ];

      for (final path in protectedPaymentRoutes) {
        expect(resolveUserAppRedirect(null, path), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(_parentUser, path),
          UserRoutePaths.parentHome,
        );
        expect(resolveUserAppRedirect(_teacherUser, path), isNull);
      }

      const suspendedTeacher = AppUser(
        id: 'susp-t',
        email: 'susp@example.com',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        status: AccountStatus.suspended,
      );
      expect(
        resolveUserAppRedirect(
          suspendedTeacher,
          UserRoutePaths.teacherPayments,
        ),
        UserRoutePaths.accountBlocked,
      );
    });

    test('fails closed on dual-role account currently switched to Parent role',
        () async {
      final repo = _FakeTeacherPaymentRepository(_sampleRecords());
      final container = ProviderContainer(
        overrides: [
          currentAppUserProvider.overrideWith(
            () => _TestAppUserNotifier(_dualRoleInParentMode),
          ),
          teacherPaymentRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(teacherPaymentDashboardProvider.future),
        throwsA(
          isA<PaymentApiException>()
              .having((e) => e.code, 'code', 'SWITCH_TO_TEACHER_ROLE')
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      await expectLater(
        container.read(teacherPaymentDetailProvider('tx-captured-1').future),
        throwsA(
          isA<PaymentApiException>()
              .having((e) => e.code, 'code', 'SWITCH_TO_TEACHER_ROLE')
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      expect(repo.dashboardLoadCalls, 0);
    });

    test('ReceiptDocumentBuilder emits valid PDF only when backend confirmed',
        () {
      final records = _sampleRecords();
      final confirmed = records[0];
      final pending = records[1];
      final failed = records[2];

      final lateCaptureOnFailedOrder = TeacherPaymentRecord(
        recordId: 'tx-late-1',
        orderId: 'order-failed-9',
        matchId: 'match-9',
        teacherUserId: 'teacher-1',
        purpose: 'contact_unlock',
        amountMinor: 19900,
        currency: 'INR',
        gateway: 'razorpay',
        status: PaymentOrderStatus.captured,
        orderStatus: PaymentOrderStatus.failed,
        createdAt: DateTime.utc(2026, 5, 11),
        transactionId: 'tx-late-1',
        gatewayPaymentId: 'pay_late_1',
        reconciliationFlag: ReconciliationFlagType.lateCapture,
      );

      expect(confirmed.isReceiptEligible, isTrue);
      final bytes = ReceiptDocumentBuilder.buildPdfBytes(confirmed);
      final decoded = utf8.decode(bytes);
      expect(decoded.startsWith('%PDF-1.4'), isTrue);
      expect(decoded.trim().endsWith('%%EOF'), isTrue);
      expect(decoded, contains('HOME TUTORLY'));
      expect(decoded, contains(confirmed.receiptReference));
      expect(decoded, contains('INR 199.00'));

      expect(pending.isReceiptEligible, isFalse);
      expect(failed.isReceiptEligible, isFalse);
      expect(lateCaptureOnFailedOrder.isReceiptEligible, isFalse);

      expect(
        () => ReceiptDocumentBuilder.buildPdfBytes(pending),
        throwsA(
          isA<PaymentApiException>()
              .having((e) => e.code, 'code', 'RECEIPT_NOT_CONFIRMED'),
        ),
      );
      expect(
        () => ReceiptDocumentBuilder.buildPdfBytes(lateCaptureOnFailedOrder),
        throwsA(
          isA<PaymentApiException>()
              .having((e) => e.code, 'code', 'RECEIPT_NOT_CONFIRMED'),
        ),
      );
    });
  });

  group('Milestone 3D — Payment Dashboard & History Screens', () {
    testWidgets(
      'Payment Dashboard renders authentic metrics, empty state, and navigates cleanly',
      (tester) async {
        final emptyRepo = _FakeTeacherPaymentRepository(const []);
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentsDashboardScreen(),
            paymentRepo: emptyRepo,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No Payments Yet'), findsOneWidget);
        expect(find.text('Browse Matches to Unlock'), findsOneWidget);

        final populatedRepo = _FakeTeacherPaymentRepository(_sampleRecords());
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              currentAppUserProvider.overrideWith(
                () => _TestAppUserNotifier(_teacherUser),
              ),
              teacherPaymentRepositoryProvider.overrideWithValue(populatedRepo),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.payments_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Total Payments'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('₹398.00 confirmed'), findsOneWidget);
        expect(find.text('Manual Review Holds'), findsOneWidget);
        expect(find.text('View Full History'), findsOneWidget);
      },
    );

    testWidgets(
      'Payment History supports search, status filters, pagination, pull-to-refresh, and error recovery',
      (tester) async {
        final manyRecords = [
          ..._sampleRecords(),
          for (var i = 5; i <= 8; i++)
            TeacherPaymentRecord(
              recordId: 'tx-extra-$i',
              orderId: 'order-extra-$i',
              matchId: 'match-$i',
              teacherUserId: 'teacher-1',
              purpose: 'contact_unlock',
              amountMinor: 19900,
              currency: 'INR',
              gateway: 'razorpay',
              status: PaymentOrderStatus.captured,
              orderStatus: PaymentOrderStatus.captured,
              createdAt: DateTime.utc(2026, 5, i, 11),
              transactionId: 'tx-extra-$i',
              gatewayPaymentId: 'pay_extra_$i',
            ),
        ];

        final repo = _FakeTeacherPaymentRepository(manyRecords)
          ..pageSizeOverride = 4;

        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentHistoryScreen(),
            paymentRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        // Page 1 shows first 4 items + Load More (4 of 8).
        expect(find.text('Reference: order-pending-2'), findsOneWidget);
        expect(find.text('Reference: pay_rzp_captured_01'), findsOneWidget);
        expect(find.text('Load More (4 of 8)'), findsOneWidget);

        // Tap Load More appends next page.
        await tester.ensureVisible(find.text('Load More (4 of 8)'));
        await tester.tap(find.text('Load More (4 of 8)'));
        await tester.pumpAndSettle();
        expect(find.text('Reference: pay_extra_5'), findsOneWidget);

        // Filter by Failed.
        final failedChip = find.widgetWithText(ChoiceChip, 'Failed');
        await tester.ensureVisible(failedChip);
        await tester.tap(failedChip);
        await tester.pumpAndSettle();
        expect(find.text('Reference: order-failed-3'), findsOneWidget);
        expect(find.text('Reference: pay_rzp_captured_01'), findsNothing);

        // Filter back to All and search by gateway ID.
        final allChip = find.widgetWithText(ChoiceChip, 'All');
        await tester.ensureVisible(allChip);
        await tester.tap(allChip);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Search transactions'),
          'pay_rzp_refunded_04',
        );
        await tester.pumpAndSettle();
        expect(find.text('Reference: pay_rzp_refunded_04'), findsOneWidget);
        expect(find.text('Reference: pay_rzp_captured_01'), findsNothing);

        // Pull-to-refresh / explicit refresh works.
        final callsBeforeRefresh = repo.historyLoadCalls;
        await tester.ensureVisible(find.text('Refresh'));
        await tester.tap(find.text('Refresh'));
        await tester.pumpAndSettle();
        expect(repo.historyLoadCalls, greaterThan(callsBeforeRefresh));
      },
    );

    testWidgets(
      'Payment History displays retryable error state when query fails',
      (tester) async {
        final repo = _FakeTeacherPaymentRepository(const [])
          ..nextError = const PaymentApiException(
            'RLS policy denied payment query.',
            code: 'FORBIDDEN',
            statusCode: 403,
          );

        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentHistoryScreen(),
            paymentRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unable to Load Payment History'), findsOneWidget);
        expect(find.text('RLS policy denied payment query.'), findsOneWidget);
      },
    );
  });

  group('Milestone 3D — Payment Details, Refund Visibility & Receipts', () {
    testWidgets(
      'Payment Details renders real metadata without fabricating missing fields and enforces C-01',
      (tester) async {
        final records = _sampleRecords();
        final repo = _FakeTeacherPaymentRepository(records);

        // Pending order without payment method or verified timestamp.
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentDetailScreen(paymentId: 'order-pending-2'),
            paymentRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Order ID'), findsOneWidget);
        expect(find.text('order-pending-2'), findsOneWidget);
        expect(find.text('Not assigned yet'), findsOneWidget);
        expect(find.text('Payment Method'), findsNothing);
        expect(find.text('Verified At'), findsNothing);
        expect(find.text('View Verified Receipt'), findsNothing);
        expect(
          find.textContaining('Refund rules'),
          findsNothing,
        );
        expect(
          find.text('Refund Policy (Fail-Closed · Pending C-01)'),
          findsOneWidget,
        );
        expect(find.text('Request Refund'), findsNothing);

        // Refunded + Manual Review flagged record.
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentDetailScreen(paymentId: 'tx-refunded-4'),
            paymentRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Card'), findsOneWidget);
        expect(find.text('Verified At'), findsOneWidget);
        expect(find.text('Manual Review Required'), findsOneWidget);
        expect(find.text('Refund Completed'), findsWidgets);
        expect(find.text('Refund ID: rfnd_rzp_04'), findsOneWidget);
      },
    );

    testWidgets(
      'Payment Details denies unauthorized 403 / 404 records safely',
      (tester) async {
        final repo = _FakeTeacherPaymentRepository(_sampleRecords());

        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentDetailScreen(paymentId: 'other-teacher-tx'),
            paymentRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment Record Unavailable'), findsOneWidget);
        expect(
          find.text('Payment record not found or belongs to another account.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Verified Receipt renders branding, triggers Share/Print/PDF, and denies unconfirmed payments',
      (tester) async {
        final repo = _FakeTeacherPaymentRepository(_sampleRecords());
        final actions = _FakeReceiptActionsService();

        // Confirmed payment renders full receipt + export actions.
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentReceiptScreen(paymentId: 'tx-captured-1'),
            paymentRepo: repo,
            receiptActions: actions,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home Tutorly'), findsOneWidget);
        expect(find.text('Verified Payment Receipt'), findsOneWidget);
        expect(find.text('HT-RCPT-TXCAPTURED'), findsOneWidget);
        expect(find.text('pay_rzp_captured_01'), findsOneWidget);
        expect(find.text('UPI'), findsOneWidget);

        await tester.ensureVisible(find.text('Save PDF'));
        await tester.tap(find.text('Save PDF'));
        await tester.pumpAndSettle();
        expect(find.text('Saved PDF: HT-RCPT-TXCAPTURED.pdf'), findsOneWidget);

        await tester.ensureVisible(find.text('Share Receipt'));
        await tester.tap(find.text('Share Receipt'));
        await tester.pumpAndSettle();
        expect(
          find.text('Receipt shared: HT-RCPT-TXCAPTURED'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Print Receipt'));
        await tester.tap(find.text('Print Receipt'));
        await tester.pumpAndSettle();
        expect(
          find.text('Print prepared: HT-RCPT-TXCAPTURED'),
          findsOneWidget,
        );

        expect(actions.calls, [
          'pdf:HT-RCPT-TXCAPTURED',
          'share:HT-RCPT-TXCAPTURED',
          'print:HT-RCPT-TXCAPTURED',
        ]);

        // Unconfirmed pending order is strictly blocked from receipt generation.
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentReceiptScreen(paymentId: 'order-pending-2'),
            paymentRepo: repo,
            receiptActions: actions,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Receipt Not Available'), findsOneWidget);
        expect(find.text('Save PDF'), findsNothing);
        expect(find.text('Share Receipt'), findsNothing);
        expect(find.text('Print Receipt'), findsNothing);
      },
    );

    testWidgets(
      'RefundStatusCard renders requested, processing, and failed states accurately',
      (tester) async {
        final baseRecord = _sampleRecords()[0];

        for (final status in [
          RefundStatusType.requested,
          RefundStatusType.processing,
          RefundStatusType.failed,
        ]) {
          final recordWithRefund = TeacherPaymentRecord(
            recordId: baseRecord.recordId,
            orderId: baseRecord.orderId,
            matchId: baseRecord.matchId,
            teacherUserId: baseRecord.teacherUserId,
            purpose: baseRecord.purpose,
            amountMinor: baseRecord.amountMinor,
            currency: baseRecord.currency,
            gateway: baseRecord.gateway,
            status: baseRecord.status,
            orderStatus: baseRecord.orderStatus,
            createdAt: baseRecord.createdAt,
            transactionId: baseRecord.transactionId,
            gatewayPaymentId: baseRecord.gatewayPaymentId,
            refunds: [
              TeacherRefundRecord(
                id: 'rfnd-state-${status.wireValue}',
                transactionId: baseRecord.transactionId!,
                amountMinor: 19900,
                status: status,
                createdAt: DateTime.utc(2026, 5, 11),
                updatedAt: DateTime.utc(2026, 5, 11),
              ),
            ],
          );

          await tester.pumpWidget(
            _wrapScreen(
              Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: RefundStatusCard(record: recordWithRefund),
                  ),
                ),
              ),
              paymentRepo: _FakeTeacherPaymentRepository([recordWithRefund]),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(status.displayLabel), findsWidgets);
        }
      },
    );
  });

  group('Milestone 3D — Payment Processing States & Responsive Viewports', () {
    testWidgets(
      'PaymentProcessingScreen transitions through creatingOrder, checkout, verifying, delayed webhook, failed, and unlocked states',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final paymentRepo = _FakeTeacherPaymentRepository(_sampleRecords());
        final orderCompleter = Completer<PaymentOrderSummary>();
        final checkoutCompleter = Completer<CheckoutOutcome>();
        final verifyCompleter = Completer<PaymentVerificationResult>();

        final unlockRepo = _FakeUnlockRepository()
          ..orderCompleter = orderCompleter
          ..verifyCompleter = verifyCompleter
          ..contactToReturn = const UnlockedParentContact(
            matchId: 'match-3d-1',
            parentId: 'parent-3d-1',
            parentFullName: 'Sunita Rao',
            parentPhone: '+91-9811111111',
            city: 'Pune',
            state: 'Maharashtra',
          );
        final checkout = _FakeCheckoutService()..completer = checkoutCompleter;

        await tester.pumpWidget(
          _wrapScreen(
            const TeacherPaymentProcessingScreen(matchId: 'match-3d-1'),
            paymentRepo: paymentRepo,
            unlockRepo: unlockRepo,
            checkoutService: checkout,
          ),
        );
        await tester.pumpAndSettle();

        // Trigger payment order creation -> creatingOrder state visible.
        await tester.tap(find.text('Unlock Parent Contact'));
        await tester.pump();
        expect(find.text('Creating Order'), findsOneWidget);

        orderCompleter.complete(
          PaymentOrderSummary(
            orderId: 'order-captured-1',
            matchId: 'match-3d-1',
            purpose: 'contact_unlock',
            gateway: 'razorpay',
            gatewayOrderId: 'order_rzp_proc_1',
            amountMinor: 19900,
            currency: 'INR',
            status: PaymentOrderStatus.created,
            expiresAt: DateTime.utc(2026, 5, 12),
            keyId: 'rzp_test_key',
          ),
        );
        await tester.pump();
        expect(find.text('Checkout Open'), findsOneWidget);

        checkoutCompleter.complete(
          const CheckoutSuccess(
            gatewayOrderId: 'order_rzp_proc_1',
            gatewayPaymentId: 'pay_rzp_proc_1',
            gatewaySignature: 'sig_valid',
          ),
        );
        await tester.pump();
        expect(find.text('Verifying'), findsOneWidget);

        // First server response: webhook delayed -> pending verification state.
        verifyCompleter.complete(
          const PaymentVerificationResult(
            orderId: 'order-captured-1',
            status: PaymentOrderStatus.pending,
            unlocked: false,
            gatewayPaymentStatus: 'authorized',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Verification Pending'), findsOneWidget);
        expect(find.text('Check Payment Status'), findsOneWidget);

        // Second check: backend confirms failure -> Payment Failed state.
        unlockRepo.verifyCompleter = null;
        unlockRepo.verificationToReturn = const PaymentVerificationResult(
          orderId: 'order-captured-1',
          status: PaymentOrderStatus.failed,
          unlocked: false,
          gatewayPaymentStatus: 'failed',
        );
        await tester.tap(find.text('Check Payment Status'));
        await tester.pumpAndSettle();
        expect(find.text('Payment Failed'), findsWidgets);

        // Third check: backend confirms capture & unlock -> Payment Successful.
        unlockRepo.verificationToReturn = const PaymentVerificationResult(
          orderId: 'order-captured-1',
          status: PaymentOrderStatus.captured,
          unlocked: true,
          gatewayPaymentStatus: 'captured',
        );
        await tester.tap(find.text('Check Payment Status'));
        await tester.pumpAndSettle();
        expect(find.text('Payment Successful'), findsWidgets);
        expect(find.text('View Unlocked Parent Contact'), findsOneWidget);
        expect(find.text('View Verified Receipt'), findsOneWidget);
      },
    );

    for (final viewport in [
      (label: 'Mobile', size: const Size(390, 844)),
      (label: 'Tablet', size: const Size(800, 1024)),
      (label: 'Desktop', size: const Size(1280, 800)),
    ]) {
      testWidgets(
        'renders all Milestone 3D screens cleanly on ${viewport.label} without overflow',
        (tester) async {
          tester.view.physicalSize = viewport.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final repo = _FakeTeacherPaymentRepository(_sampleRecords());
          final actions = _FakeReceiptActionsService();
          final unlockRepo = _FakeUnlockRepository();

          for (final screen in [
            const TeacherPaymentsDashboardScreen(),
            const TeacherPaymentHistoryScreen(),
            const TeacherPaymentDetailScreen(paymentId: 'tx-captured-1'),
            const TeacherPaymentProcessingScreen(matchId: 'match-3d-1'),
            const TeacherPaymentReceiptScreen(paymentId: 'tx-captured-1'),
          ]) {
            await tester.pumpWidget(
              _wrapScreen(
                screen,
                paymentRepo: repo,
                receiptActions: actions,
                unlockRepo: unlockRepo,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  });
}
