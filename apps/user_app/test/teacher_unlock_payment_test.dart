import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/features/teacher/application/teacher_unlock_controller.dart';
import 'package:user_app/features/teacher/data/idempotency_key_generator.dart';
import 'package:user_app/features/teacher/data/razorpay_checkout_service.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';

class _TestAppUserNotifier extends CurrentAppUserNotifier {
  _TestAppUserNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AppUser? build() => _initialUser;
}

class _FakeTeacherUnlockRepository implements TeacherUnlockRepository {
  VerificationStatus verificationStatus = VerificationStatus.approved;
  TeacherMatchSummary? matchToReturn;
  PaymentOrderSummary? Function(String matchId, String key)?
      onCreatePaymentOrder;
  PaymentVerificationResult? Function({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  })? onVerifyPayment;
  bool Function(String matchId)? onIsContactUnlocked;
  UnlockedParentContact? Function(String matchId)? onGetUnlockedContact;

  int createOrderCalls = 0;
  int verifyPaymentCalls = 0;
  int getContactCalls = 0;
  final List<String> capturedIdempotencyKeys = <String>[];

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async {
    return TeacherUnlockOverview(
      verificationStatus: verificationStatus,
      matches: matchToReturn != null ? [matchToReturn!] : const [],
    );
  }

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async {
    final match = matchToReturn;
    if (match == null || match.matchId != matchId) {
      throw const PaymentApiException(
        'Match not found.',
        code: 'MATCH_NOT_FOUND',
        statusCode: 404,
      );
    }
    return match;
  }

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) async {
    createOrderCalls += 1;
    capturedIdempotencyKeys.add(clientIdempotencyKey);
    if (onCreatePaymentOrder != null) {
      final result = onCreatePaymentOrder!(matchId, clientIdempotencyKey);
      if (result != null) return result;
    }
    throw UnimplementedError('onCreatePaymentOrder not configured');
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) async {
    verifyPaymentCalls += 1;
    if (onVerifyPayment != null) {
      final result = onVerifyPayment!(
        orderId: orderId,
        gatewayOrderId: gatewayOrderId,
        gatewayPaymentId: gatewayPaymentId,
        gatewaySignature: gatewaySignature,
      );
      if (result != null) return result;
    }
    throw UnimplementedError('onVerifyPayment not configured');
  }

  @override
  Future<bool> isContactUnlocked(String matchId) async {
    if (onIsContactUnlocked != null) {
      return onIsContactUnlocked!(matchId);
    }
    return false;
  }

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) async {
    getContactCalls += 1;
    if (onGetUnlockedContact != null) {
      final result = onGetUnlockedContact!(matchId);
      if (result != null) return result;
    }
    throw const PaymentApiException(
      'Parent contact for match is not unlocked.',
      code: 'FORBIDDEN',
      statusCode: 403,
    );
  }
}

class _FakeCheckoutService implements RazorpayCheckoutService {
  Future<CheckoutOutcome> Function(RazorpayCheckoutRequest request)?
      onOpenCheckout;
  int openCalls = 0;
  final List<RazorpayCheckoutRequest> capturedRequests =
      <RazorpayCheckoutRequest>[];

  @override
  bool get isSupportedOnCurrentPlatform => true;

  @override
  Future<CheckoutOutcome> openCheckout(RazorpayCheckoutRequest request) async {
    openCalls += 1;
    capturedRequests.add(request);
    if (onOpenCheckout != null) {
      return onOpenCheckout!(request);
    }
    return const CheckoutCancelled(message: 'Cancelled in test');
  }
}

AppUser _teacherUser({
  String id = 'teacher-1',
  AccountStatus status = AccountStatus.active,
  List<UserRole> roles = const [UserRole.teacher],
  UserRole? activeRole = UserRole.teacher,
}) {
  return AppUser(
    id: id,
    email: 'teacher@example.com',
    phone: '+919999900001',
    fullName: 'Test Teacher',
    status: status,
    roles: roles,
    activeUserRole: activeRole,
  );
}

TeacherMatchSummary _eligibleMatch({
  String matchId = 'match-uuid-1',
  String teacherId = 'teacher-1',
  String status = 'parent_interested',
  bool isUnlocked = false,
  PaymentOrderSummary? latestOrder,
}) {
  return TeacherMatchSummary(
    matchId: matchId,
    requirementId: 'req-uuid-1',
    parentId: 'parent-1',
    teacherId: teacherId,
    status: status,
    studentGrade: '10',
    board: 'CBSE',
    subjects: const ['Mathematics', 'Physics'],
    sessionsPerWeek: 3,
    isUnlocked: isUnlocked,
    latestOrder: latestOrder,
  );
}

PaymentOrderSummary _sampleOrder({
  String orderId = 'order-local-1',
  String matchId = 'match-uuid-1',
  String? gatewayOrderId = 'order_RzpTest123',
  int amountMinor = 19900,
  PaymentOrderStatus status = PaymentOrderStatus.created,
  String? keyId = 'rzp_test_publicOnly',
  bool reused = false,
  DateTime? expiresAt,
}) {
  return PaymentOrderSummary(
    orderId: orderId,
    matchId: matchId,
    purpose: 'contact_unlock',
    gateway: 'razorpay',
    gatewayOrderId: gatewayOrderId,
    receipt: orderId,
    amountMinor: amountMinor,
    currency: 'INR',
    status: status,
    expiresAt:
        expiresAt ?? DateTime.now().toUtc().add(const Duration(minutes: 25)),
    keyId: keyId,
    reused: reused,
  );
}

const _sampleContact = UnlockedParentContact(
  matchId: 'match-uuid-1',
  parentId: 'parent-1',
  parentFullName: 'Synthetic Parent',
  parentPhone: '+919800000001',
  city: 'Bengaluru',
  state: 'Karnataka',
);

ProviderContainer _createContainer({
  required AppUser? user,
  required _FakeTeacherUnlockRepository repo,
  required _FakeCheckoutService checkout,
  IdempotencyKeyGenerator? keyGenerator,
}) {
  var seq = 0;
  final container = ProviderContainer(
    overrides: [
      currentAppUserProvider.overrideWith(() => _TestAppUserNotifier(user)),
      teacherUnlockRepositoryProvider.overrideWithValue(repo),
      razorpayCheckoutServiceProvider.overrideWithValue(checkout),
      idempotencyKeyGeneratorProvider.overrideWithValue(
        keyGenerator ?? () => 'idem-key-${++seq}',
      ),
    ],
  );
  // Simulate an active UI watcher so AutoDisposeFamilyNotifier state persists
  // across asynchronous checkout and verification waits during unit tests.
  container.listen(teacherUnlockControllerProvider('match-uuid-1'), (_, __) {});
  return container;
}

void main() {
  group('Contracts, Formatting & SDK Wrappers', () {
    test('formats authoritative INR minor units cleanly without client calc',
        () {
      expect(formatInrFromMinorUnits(19900), '₹199.00');
      expect(formatInrFromMinorUnits(100), '₹1.00');
      expect(formatInrFromMinorUnits(2550), '₹25.50');
    });

    test('parses create-payment-order & FunctionException envelopes accurately',
        () {
      final order = SupabaseTeacherUnlockRepository.parseCreateOrderResponse({
        'ok': true,
        'reused': false,
        'order': {
          'order_id': 'ord-1',
          'match_id': 'match-1',
          'purpose': 'contact_unlock',
          'gateway': 'razorpay',
          'gateway_order_id': 'order_rzp_1',
          'receipt': 'ord-1',
          'amount_minor': 29900,
          'currency': 'INR',
          'status': 'created',
          'expires_at': '2030-01-01T00:00:00.000Z',
          'key_id': 'rzp_test_12345',
        },
      });
      expect(order.amountMinor, 29900);
      expect(order.formattedAmount, '₹299.00');
      expect(order.gatewayOrderId, 'order_rzp_1');
      expect(order.keyId, 'rzp_test_12345');
      expect(order.reused, isFalse);

      final mapped = SupabaseTeacherUnlockRepository.mapFunctionException(
        const FunctionException(
          status: 409,
          details: {
            'ok': false,
            'error': {
              'code': 'ORDER_EXPIRED_OR_FAILED',
              'message': 'Prior checkout intent expired',
            },
          },
        ),
      );
      expect(mapped.statusCode, 409);
      expect(mapped.isOrderExpiredOrFailed, isTrue);
    });

    test('generates distinct RFC 4122 v4 UUIDs', () {
      final uuidRegex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final k1 = generateUuidV4();
      final k2 = generateUuidV4();
      expect(uuidRegex.hasMatch(k1), isTrue);
      expect(uuidRegex.hasMatch(k2), isTrue);
      expect(k1, isNot(equals(k2)));
    });

    test('normalizes Razorpay success, incomplete callback, and cancel codes',
        () {
      final valid = FlutterRazorpayCheckoutService.normalizeSuccessResponse(
        PaymentSuccessResponse('pay_1', 'order_1', 'sig_1', const {}),
      );
      expect(valid, isA<CheckoutSuccess>());

      final invalidCallback =
          FlutterRazorpayCheckoutService.normalizeSuccessResponse(
        PaymentSuccessResponse('pay_1', 'order_1', '', const {}),
      );
      expect(invalidCallback, isA<CheckoutFailure>());

      final cancelled = FlutterRazorpayCheckoutService.normalizeFailureResponse(
        PaymentFailureResponse(
          Razorpay.PAYMENT_CANCELLED,
          'Cancelled by user',
          null,
        ),
      );
      expect(cancelled, isA<CheckoutCancelled>());

      final gatewayFailed =
          FlutterRazorpayCheckoutService.normalizeFailureResponse(
        PaymentFailureResponse(
          Razorpay.NETWORK_ERROR,
          'Bank network error',
          null,
        ),
      );
      expect(gatewayFailed, isA<CheckoutFailure>());
    });

    test('guard blocks unsupported desktop/web Razorpay open safely', () async {
      final service = FlutterRazorpayCheckoutService(
        platformSupportedCheck: () => false,
      );
      final outcome = await service.openCheckout(
        const RazorpayCheckoutRequest(
          keyId: 'rzp_test_only',
          localOrderId: 'ord-1',
          gatewayOrderId: 'order_1',
          matchId: 'match-1',
          amountMinor: 19900,
          currency: 'INR',
          description: 'Unlock',
        ),
      );
      expect(
        outcome,
        isA<CheckoutFailure>().having(
          (f) => f.isUnsupportedPlatform,
          'isUnsupportedPlatform',
          isTrue,
        ),
      );
    });

    test('router protects /teacher/matches routes from Parent active role', () {
      const parentUser = AppUser(
        id: 'p-1',
        email: 'parent@example.com',
        roles: [UserRole.parent, UserRole.teacher],
        activeUserRole: UserRole.parent,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.teacherMatches),
        UserRoutePaths.parentHome,
      );
      expect(
        resolveUserAppRedirect(
          parentUser,
          UserRoutePaths.teacherMatchUnlockPath('match-uuid-1'),
        ),
        UserRoutePaths.parentHome,
      );

      final teacherUser = _teacherUser();
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.teacherMatches),
        isNull,
      );
      expect(
        resolveUserAppRedirect(
          teacherUser,
          UserRoutePaths.teacherMatchUnlockPath('match-uuid-1'),
        ),
        isNull,
      );
    });
  });

  group('TeacherUnlockController End-to-End & Security Scenarios', () {
    test(
        'completes full Step A-E flow and only fetches contact after backend unlock',
        () async {
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = ((_, __) => _sampleOrder())
        ..onVerifyPayment = ({
          required String orderId,
          String? gatewayOrderId,
          String? gatewayPaymentId,
          String? gatewaySignature,
        }) {
          expect(gatewayOrderId, 'order_RzpTest123');
          expect(gatewayPaymentId, 'pay_RzpTest999');
          expect(gatewaySignature, 'valid_sig');
          return PaymentVerificationResult(
            orderId: orderId,
            status: PaymentOrderStatus.captured,
            unlocked: true,
            reconciliationOutcome: 'captured_and_unlocked',
            gatewayPaymentStatus: 'captured',
          );
        }
        ..onGetUnlockedContact = ((_) => _sampleContact);

      final checkout = _FakeCheckoutService()
        ..onOpenCheckout = (_) async => const CheckoutSuccess(
              gatewayPaymentId: 'pay_RzpTest999',
              gatewayOrderId: 'order_RzpTest123',
              gatewaySignature: 'valid_sig',
            );

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      expect(
        container.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.readyToUnlock,
      );
      expect(repo.getContactCalls, 0);

      final prepared = await controller.preparePaymentOrder();
      expect(prepared?.amountMinor, 19900);
      expect(
        container.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.orderReadyForCheckout,
      );
      expect(repo.getContactCalls, 0);

      await controller.startUnlockCheckout();
      final finalState =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(finalState.phase, TeacherUnlockPhase.unlocked);
      expect(finalState.unlockedContact?.parentFullName, 'Synthetic Parent');
      expect(finalState.unlockedContact?.parentPhone, '+919800000001');
      expect(repo.createOrderCalls, 1);
      expect(repo.verifyPaymentCalls, 1);
      expect(repo.getContactCalls, 1);
      expect(checkout.capturedRequests.single.amountMinor, 19900);
      expect(checkout.capturedRequests.single.keyId, 'rzp_test_publicOnly');
    });

    test(
        'blocks unapproved teacher, suspended user, and unauthorized match owner',
        () async {
      final unapprovedRepo = _FakeTeacherUnlockRepository()
        ..verificationStatus = VerificationStatus.pending
        ..matchToReturn = _eligibleMatch();
      final checkout = _FakeCheckoutService();

      final container1 = _createContainer(
        user: _teacherUser(),
        repo: unapprovedRepo,
        checkout: checkout,
      );
      addTearDown(container1.dispose);
      await container1
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier)
          .load();
      expect(
        container1.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.blockedUnauthorized,
      );
      expect(unapprovedRepo.createOrderCalls, 0);
      expect(unapprovedRepo.getContactCalls, 0);

      final wrongOwnerRepo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch(teacherId: 'other-teacher-2');
      final container2 = _createContainer(
        user: _teacherUser(),
        repo: wrongOwnerRepo,
        checkout: checkout,
      );
      addTearDown(container2.dispose);
      await container2
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier)
          .load();
      expect(
        container2.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.blockedUnauthorized,
      );

      final container3 = _createContainer(
        user: _teacherUser(status: AccountStatus.suspended),
        repo: wrongOwnerRepo,
        checkout: checkout,
      );
      addTearDown(container3.dispose);
      await container3
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier)
          .load();
      expect(
        container3.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.blockedUnauthorized,
      );
    });

    test(
        'checkout cancellation never unlocks contact and preserves active order',
        () async {
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = (_, __) => _sampleOrder();
      final checkout = _FakeCheckoutService()
        ..onOpenCheckout = (_) async =>
            const CheckoutCancelled(message: 'User dismissed sheet');

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      await controller.startUnlockCheckout();

      final state =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.paymentCancelled);
      expect(state.activeOrder?.orderId, 'order-local-1');
      expect(state.unlockedContact, isNull);
      expect(repo.getContactCalls, 0);
    });

    test('checkout failure & invalid signature reject unlock cleanly',
        () async {
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = ((_, __) => _sampleOrder())
        ..onVerifyPayment = ({
          required String orderId,
          String? gatewayOrderId,
          String? gatewayPaymentId,
          String? gatewaySignature,
        }) {
          throw const PaymentApiException(
            'Invalid Razorpay payment signature',
            code: 'INVALID_PAYMENT_SIGNATURE',
            statusCode: 400,
          );
        };
      final checkout = _FakeCheckoutService()
        ..onOpenCheckout = (_) async => const CheckoutSuccess(
              gatewayPaymentId: 'pay_tampered',
              gatewayOrderId: 'order_RzpTest123',
              gatewaySignature: 'bad_sig',
            );

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      await controller.startUnlockCheckout();

      final state =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.paymentFailed);
      expect(state.errorCode, 'INVALID_PAYMENT_SIGNATURE');
      expect(state.unlockedContact, isNull);
      expect(repo.getContactCalls, 0);
    });

    test(
        'delayed webhook & network disconnect reconcile without double-charging',
        () async {
      var webhookArrived = false;
      final existingOrderFromDb = _sampleOrder(
        keyId: null,
        status: PaymentOrderStatus.pending,
      );

      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch(latestOrder: existingOrderFromDb)
        ..onIsContactUnlocked = ((_) => webhookArrived)
        ..onVerifyPayment = ({
          required String orderId,
          String? gatewayOrderId,
          String? gatewayPaymentId,
          String? gatewaySignature,
        }) {
          if (!webhookArrived) {
            throw const PaymentApiException(
              'Timed out waiting for verify-payment',
              code: 'NETWORK_TIMEOUT',
              statusCode: 504,
            );
          }
          return PaymentVerificationResult(
            orderId: orderId,
            status: PaymentOrderStatus.captured,
            unlocked: true,
          );
        }
        ..onGetUnlockedContact = ((_) => _sampleContact);

      final checkout = _FakeCheckoutService();
      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      expect(
        container.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.orderReadyForCheckout,
      );

      // Network drop during verification -> pendingReconciliation
      await controller.verifyAndRefreshStatus();
      var state =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.pendingReconciliation);
      expect(state.unlockedContact, isNull);
      expect(repo.createOrderCalls, 0);

      // Webhook arrives in background while frontend disconnected
      webhookArrived = true;
      await controller.verifyAndRefreshStatus();
      state = container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.unlocked);
      expect(state.unlockedContact?.parentPhone, '+919800000001');
      expect(repo.createOrderCalls, 0);
    });

    test('rotates idempotency key on ORDER_EXPIRED_OR_FAILED recovery',
        () async {
      var attempt = 0;
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = (_, key) {
          attempt += 1;
          if (attempt == 1) {
            throw const PaymentApiException(
              'Prior checkout intent expired or failed',
              code: 'ORDER_EXPIRED_OR_FAILED',
              statusCode: 409,
            );
          }
          return _sampleOrder(orderId: 'fresh-order-2');
        };
      final checkout = _FakeCheckoutService();

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      final order = await controller.preparePaymentOrder();

      expect(order?.orderId, 'fresh-order-2');
      expect(repo.createOrderCalls, 2);
      expect(repo.capturedIdempotencyKeys, ['idem-key-1', 'idem-key-2']);
    });

    test('double-tap concurrency guard prevents duplicate checkout launches',
        () async {
      final completer = Completer<CheckoutOutcome>();
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = ((_, __) => _sampleOrder())
        ..onVerifyPayment = (({
          required String orderId,
          String? gatewayOrderId,
          String? gatewayPaymentId,
          String? gatewaySignature,
        }) =>
            PaymentVerificationResult(
              orderId: orderId,
              status: PaymentOrderStatus.captured,
              unlocked: true,
            ))
        ..onGetUnlockedContact = ((_) => _sampleContact);

      final checkout = _FakeCheckoutService()
        ..onOpenCheckout = (_) => completer.future;

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();

      // Rapid double tap while native checkout is still open
      final firstTap = controller.startUnlockCheckout();
      await pumpEventQueue();
      final secondTap = controller.startUnlockCheckout();
      await secondTap;

      expect(repo.createOrderCalls, 1);
      expect(checkout.openCalls, 1);

      completer.complete(
        const CheckoutSuccess(
          gatewayPaymentId: 'pay_1',
          gatewayOrderId: 'order_RzpTest123',
          gatewaySignature: 'sig_1',
        ),
      );
      await firstTap;

      expect(
        container.read(teacherUnlockControllerProvider('match-uuid-1')).phase,
        TeacherUnlockPhase.unlocked,
      );
    });

    test(
        'multi-session ALREADY_UNLOCKED error seamlessly reconciles unlocked contact',
        () async {
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = (_, __) {
          throw const PaymentApiException(
            'Contact for this match is already unlocked',
            code: 'ALREADY_UNLOCKED',
            statusCode: 409,
          );
        }
        ..onGetUnlockedContact = (_) => _sampleContact;

      final checkout = _FakeCheckoutService();
      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      await controller.startUnlockCheckout();

      final state =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.unlocked);
      expect(state.unlockedContact?.parentPhone, '+919800000001');
      expect(checkout.openCalls, 0);
    });

    test('late_capture_manual_review fails closed and withholds contact',
        () async {
      final repo = _FakeTeacherUnlockRepository()
        ..matchToReturn = _eligibleMatch()
        ..onCreatePaymentOrder = ((_, __) => _sampleOrder())
        ..onVerifyPayment = ({
          required String orderId,
          String? gatewayOrderId,
          String? gatewayPaymentId,
          String? gatewaySignature,
        }) =>
            PaymentVerificationResult(
              orderId: orderId,
              status: PaymentOrderStatus.failed,
              unlocked: false,
              reconciliationOutcome: 'late_capture_manual_review',
              gatewayPaymentStatus: 'captured',
            );

      final checkout = _FakeCheckoutService()
        ..onOpenCheckout = (_) async => const CheckoutSuccess(
              gatewayPaymentId: 'pay_late_1',
              gatewayOrderId: 'order_RzpTest123',
              gatewaySignature: 'valid_sig',
            );

      final container = _createContainer(
        user: _teacherUser(),
        repo: repo,
        checkout: checkout,
      );
      addTearDown(container.dispose);

      final controller = container
          .read(teacherUnlockControllerProvider('match-uuid-1').notifier);
      await controller.load();
      await controller.startUnlockCheckout();

      final state =
          container.read(teacherUnlockControllerProvider('match-uuid-1'));
      expect(state.phase, TeacherUnlockPhase.manualReviewRequired);
      expect(state.unlockedContact, isNull);
      expect(repo.getContactCalls, 0);
    });
  });
}
