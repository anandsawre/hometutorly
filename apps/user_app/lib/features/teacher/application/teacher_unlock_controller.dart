import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../data/idempotency_key_generator.dart';
import '../data/razorpay_checkout_service.dart';
import '../data/teacher_unlock_repository.dart';
import '../domain/teacher_unlock_models.dart';

/// Provides [RazorpayCheckoutService] for launching Razorpay Standard Checkout.
final razorpayCheckoutServiceProvider = Provider<RazorpayCheckoutService>(
  (ref) => FlutterRazorpayCheckoutService(),
);

/// Provides the client idempotency key generator.
final idempotencyKeyGeneratorProvider = Provider<IdempotencyKeyGenerator>(
  (ref) => generateUuidV4,
);

/// Provides teacher overview state (approval status + owned matches).
final teacherUnlockOverviewProvider =
    FutureProvider.autoDispose<TeacherUnlockOverview>((ref) async {
  final user = ref.watch(currentAppUserProvider);
  if (user == null ||
      user.status != AccountStatus.active ||
      !user.userAppRoles.contains(UserRole.teacher)) {
    throw const PaymentApiException(
      'Active teacher role is required to view teacher matches.',
      code: 'TEACHER_ROLE_REQUIRED',
      statusCode: 403,
    );
  }
  return ref.watch(teacherUnlockRepositoryProvider).loadTeacherUnlockOverview();
});

/// Lifecycle phases for [TeacherUnlockController].
enum TeacherUnlockPhase {
  /// Initial match + verification + unlock state load.
  loading,

  /// Current user lacks active teacher authorization or verification approval.
  blockedUnauthorized,

  /// Match loaded cleanly and ready to create or resume unlock payment.
  readyToUnlock,

  /// Calling `create-payment-order`.
  creatingOrder,

  /// Server order created/reused with authoritative INR fee; ready for Checkout.
  orderReadyForCheckout,

  /// Native Razorpay Checkout sheet is active.
  checkoutInProgress,

  /// Calling `verify-payment` to reconcile against authoritative Razorpay state.
  verifyingPayment,

  /// Payment submitted or delayed; waiting for backend capture confirmation.
  pendingReconciliation,

  /// Late capture or duplicate charge requires admin manual review; fail-closed.
  manualReviewRequired,

  /// Payment cancelled by teacher prior to completion.
  paymentCancelled,

  /// Checkout failure or invalid callback occurred without confirmed capture.
  paymentFailed,

  /// Verified unlock confirmed and parent contact loaded from `get_unlocked_parent_contact`.
  unlocked,

  /// Unexpected repository or configuration error.
  error,
}

/// Immutable UI & orchestration state for unlocking one match's parent contact.
@immutable
class TeacherUnlockState {
  /// Creates a [TeacherUnlockState].
  const TeacherUnlockState({
    required this.matchId,
    required this.phase,
    this.match,
    this.verificationStatus,
    this.activeOrder,
    this.lastVerification,
    this.unlockedContact,
    this.clientIdempotencyKey,
    this.statusMessage,
    this.errorMessage,
    this.errorCode,
    this.isBusy = false,
  });

  /// Creates the initial loading state for [matchId].
  factory TeacherUnlockState.initial(String matchId) {
    return TeacherUnlockState(
      matchId: matchId,
      phase: TeacherUnlockPhase.loading,
      isBusy: true,
    );
  }

  /// Target match UUID.
  final String matchId;

  /// Current orchestration phase.
  final TeacherUnlockPhase phase;

  /// Match details visible to the assigned teacher.
  final TeacherMatchSummary? match;

  /// Teacher's `verification_status`.
  final VerificationStatus? verificationStatus;

  /// Server-created active or latest order for this match.
  final PaymentOrderSummary? activeOrder;

  /// Most recent backend verification result.
  final PaymentVerificationResult? lastVerification;

  /// Unlocked parent contact (strictly non-null only after backend unlock confirmation).
  final UnlockedParentContact? unlockedContact;

  /// Client idempotency key retained across retries of the active intent.
  final String? clientIdempotencyKey;

  /// Informational status message for UI display.
  final String? statusMessage;

  /// User-facing error message when an operation fails or is blocked.
  final String? errorMessage;

  /// Machine-readable error code for diagnostics and retry decisions.
  final String? errorCode;

  /// True while an async network/SDK call is running to suppress duplicate taps.
  final bool isBusy;

  /// Returns a copy with specified fields overridden.
  TeacherUnlockState copyWith({
    TeacherUnlockPhase? phase,
    TeacherMatchSummary? match,
    VerificationStatus? verificationStatus,
    PaymentOrderSummary? activeOrder,
    bool clearActiveOrder = false,
    PaymentVerificationResult? lastVerification,
    UnlockedParentContact? unlockedContact,
    String? clientIdempotencyKey,
    String? statusMessage,
    bool clearStatusMessage = false,
    String? errorMessage,
    bool clearError = false,
    String? errorCode,
    bool? isBusy,
  }) {
    return TeacherUnlockState(
      matchId: matchId,
      phase: phase ?? this.phase,
      match: match ?? this.match,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      activeOrder: clearActiveOrder ? null : (activeOrder ?? this.activeOrder),
      lastVerification: lastVerification ?? this.lastVerification,
      unlockedContact: unlockedContact ?? this.unlockedContact,
      clientIdempotencyKey: clientIdempotencyKey ?? this.clientIdempotencyKey,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

/// Coordinates Step A–E of the Teacher Contact Unlock payment flow.
///
/// Strictly enforces:
/// - Client never calculates or supplies payment amounts
/// - Client never marks contact unlocked based on checkout callback alone
/// - Parent contact is fetched solely via `get_unlocked_parent_contact` after
///   authoritative backend verification
class TeacherUnlockController
    extends AutoDisposeFamilyNotifier<TeacherUnlockState, String> {
  DateTime Function() get _now => () => DateTime.now().toUtc();

  TeacherUnlockRepository get _repo =>
      ref.read(teacherUnlockRepositoryProvider);

  RazorpayCheckoutService get _checkoutService =>
      ref.read(razorpayCheckoutServiceProvider);

  IdempotencyKeyGenerator get _keyGenerator =>
      ref.read(idempotencyKeyGeneratorProvider);

  @override
  TeacherUnlockState build(String arg) {
    return TeacherUnlockState.initial(arg);
  }

  /// Loads prerequisites, match details, active order, and current unlock status.
  Future<void> load() async {
    final keepAlive = ref.keepAlive();
    try {
      await _loadInternal();
    } finally {
      keepAlive.close();
    }
  }

  Future<void> _loadInternal() async {
    final user = ref.read(currentAppUserProvider);
    state = state.copyWith(
      phase: TeacherUnlockPhase.loading,
      isBusy: true,
      clearError: true,
      clearStatusMessage: true,
    );

    final authFailure = _validateTeacherAccount(user);
    if (authFailure != null) {
      state = state.copyWith(
        phase: TeacherUnlockPhase.blockedUnauthorized,
        isBusy: false,
        errorCode: authFailure.$1,
        errorMessage: authFailure.$2,
      );
      return;
    }

    try {
      final overview = await _repo.loadTeacherUnlockOverview();
      final match = await _repo.loadMatchSummary(arg);
      final latestOrder = match.latestOrder;
      final reusableOrder = latestOrder != null &&
              latestOrder.status.isActiveLock &&
              !latestOrder.isExpiredAt(_now())
          ? latestOrder
          : null;

      if (!overview.isApprovedTeacher) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.blockedUnauthorized,
          match: match,
          verificationStatus: overview.verificationStatus,
          isBusy: false,
          errorCode: 'TEACHER_NOT_APPROVED',
          errorMessage:
              'Your teacher profile must be approved before unlocking parent contacts '
              '(current status: ${overview.verificationStatus.name}).',
        );
        return;
      }

      if (match.isUnlocked) {
        final contact =
            match.unlockedContact ?? await _repo.getUnlockedParentContact(arg);
        state = state.copyWith(
          phase: TeacherUnlockPhase.unlocked,
          match: match.copyWith(isUnlocked: true, unlockedContact: contact),
          verificationStatus: overview.verificationStatus,
          activeOrder: latestOrder,
          unlockedContact: contact,
          isBusy: false,
          statusMessage: 'Parent contact is unlocked and verified.',
        );
        return;
      }

      if (user != null && match.teacherId != user.id) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.blockedUnauthorized,
          match: match,
          verificationStatus: overview.verificationStatus,
          isBusy: false,
          errorCode: 'NOT_MATCH_TEACHER',
          errorMessage: 'Only the assigned teacher can unlock this match.',
        );
        return;
      }

      if (reusableOrder != null) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.orderReadyForCheckout,
          match: match,
          verificationStatus: overview.verificationStatus,
          activeOrder: reusableOrder,
          isBusy: false,
          statusMessage:
              'Existing active order loaded (${reusableOrder.formattedAmount}).',
        );
        return;
      }

      if (latestOrder != null && latestOrder.status.isCapturedOrBeyond) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.pendingReconciliation,
          match: match,
          verificationStatus: overview.verificationStatus,
          activeOrder: latestOrder,
          isBusy: false,
          statusMessage:
              'Payment order appears captured (${latestOrder.formattedAmount}). Tap Check Payment Status to sync unlock.',
        );
        return;
      }

      state = state.copyWith(
        phase: TeacherUnlockPhase.readyToUnlock,
        match: match,
        verificationStatus: overview.verificationStatus,
        clearActiveOrder: true,
        isBusy: false,
      );
    } on PaymentApiException catch (error) {
      final isUnauthorized = error.statusCode == 401 || error.statusCode == 403;
      state = state.copyWith(
        phase: isUnauthorized
            ? TeacherUnlockPhase.blockedUnauthorized
            : TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: error.code,
        errorMessage: error.message,
      );
    } on AppException catch (error) {
      state = state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'APP_EXCEPTION',
        errorMessage: error.message,
      );
    } on Object {
      state = state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'UNKNOWN_ERROR',
        errorMessage: 'Unable to load match unlock details right now.',
      );
    }
  }

  /// Step A–B: Requests or reuses the authoritative backend order without
  /// launching Razorpay Checkout yet, allowing UI to render server price upfront.
  Future<PaymentOrderSummary?> preparePaymentOrder() async {
    if (state.isBusy) return null;

    final keepAlive = ref.keepAlive();
    try {
      final prereqError = _ensureEligibleToUnlock();
      if (prereqError != null) {
        state = prereqError;
        return null;
      }

      state = state.copyWith(
        phase: TeacherUnlockPhase.creatingOrder,
        isBusy: true,
        clearError: true,
        statusMessage:
            'Fetching authoritative order and pricing from server...',
      );

      final order = await _createOrReuseOrderWithKeyRotation();
      return order;
    } finally {
      keepAlive.close();
    }
  }

  /// Step A–E: Creates/reuses order (if needed), launches Razorpay Checkout,
  /// verifies payment server-side, and loads `get_unlocked_parent_contact`.
  ///
  /// Concurrent or duplicate taps while an operation is active are ignored.
  Future<void> startUnlockCheckout() async {
    if (state.isBusy) return;

    final keepAlive = ref.keepAlive();
    try {
      await _startUnlockCheckoutInternal();
    } finally {
      keepAlive.close();
    }
  }

  Future<void> _startUnlockCheckoutInternal() async {
    final prereqError = _ensureEligibleToUnlock();
    if (prereqError != null) {
      state = prereqError;
      return;
    }

    state = state.copyWith(
      phase: TeacherUnlockPhase.creatingOrder,
      isBusy: true,
      clearError: true,
      statusMessage: 'Preparing Razorpay checkout order...',
    );

    var order = state.activeOrder;
    final needsOrderCall = order == null ||
        order.isExpiredAt(_now()) ||
        order.keyId == null ||
        order.keyId!.trim().isEmpty ||
        order.gatewayOrderId == null ||
        order.gatewayOrderId!.trim().isEmpty;

    if (needsOrderCall) {
      order = await _createOrReuseOrderWithKeyRotation();
      if (order == null) {
        return;
      }
    }

    final gatewayOrderId = order.gatewayOrderId;
    final keyId = order.keyId;
    if (gatewayOrderId == null ||
        gatewayOrderId.isEmpty ||
        keyId == null ||
        keyId.isEmpty) {
      state = state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'MISSING_GATEWAY_ORDER',
        errorMessage: 'Server did not return Razorpay checkout order details.',
      );
      return;
    }

    final user = ref.read(currentAppUserProvider);
    state = state.copyWith(
      phase: TeacherUnlockPhase.checkoutInProgress,
      activeOrder: order,
      isBusy: true,
      clearError: true,
      statusMessage:
          'Opening Razorpay Checkout for ${order.formattedAmount}...',
    );

    final outcome = await _checkoutService.openCheckout(
      RazorpayCheckoutRequest(
        keyId: keyId,
        localOrderId: order.orderId,
        gatewayOrderId: gatewayOrderId,
        matchId: arg,
        amountMinor: order.amountMinor,
        currency: order.currency,
        description: 'Unlock parent contact details',
        prefillEmail: user?.email,
        prefillPhone: user?.phone,
      ),
    );

    switch (outcome) {
      case CheckoutSuccess(
          :final gatewayPaymentId,
          :final gatewayOrderId,
          :final gatewaySignature,
        ):
        await _verifyWithBackend(
          order: order,
          gatewayOrderId: gatewayOrderId,
          gatewayPaymentId: gatewayPaymentId,
          gatewaySignature: gatewaySignature,
        );
      case CheckoutCancelled(:final message):
        state = state.copyWith(
          phase: TeacherUnlockPhase.paymentCancelled,
          activeOrder: order,
          isBusy: false,
          errorCode: 'PAYMENT_CANCELLED',
          errorMessage: message,
          statusMessage:
              'Checkout was cancelled. If you already completed payment, tap Check Payment Status.',
        );
      case CheckoutExternalWallet(:final walletName):
        state = state.copyWith(
          phase: TeacherUnlockPhase.pendingReconciliation,
          activeOrder: order,
          isBusy: false,
          clearError: true,
          statusMessage:
              'External wallet ($walletName) selected. Confirming payment status with server...',
        );
      case CheckoutFailure(
          :final code,
          :final message,
          :final isUnsupportedPlatform,
        ):
        state = state.copyWith(
          phase: isUnsupportedPlatform
              ? TeacherUnlockPhase.orderReadyForCheckout
              : TeacherUnlockPhase.paymentFailed,
          activeOrder: order,
          isBusy: false,
          errorCode: 'CHECKOUT_FAILED_$code',
          errorMessage: message,
          statusMessage: isUnsupportedPlatform
              ? 'Order ${order.formattedAmount} ready on server. Complete checkout on Android/iOS or reconcile payment status.'
              : null,
        );
    }
  }

  /// Step D–E recovery: Reconciles active order or checks backend unlock state
  /// without creating another Razorpay order (handles delayed webhooks and reconnects).
  Future<void> verifyAndRefreshStatus() async {
    if (state.isBusy) return;

    final keepAlive = ref.keepAlive();
    try {
      await _verifyAndRefreshStatusInternal();
    } finally {
      keepAlive.close();
    }
  }

  Future<void> _verifyAndRefreshStatusInternal() async {
    state = state.copyWith(
      phase: TeacherUnlockPhase.verifyingPayment,
      isBusy: true,
      clearError: true,
      statusMessage: 'Checking authoritative payment & unlock status...',
    );

    try {
      final unlocked = await _repo.isContactUnlocked(arg);
      if (unlocked) {
        final contact = await _repo.getUnlockedParentContact(arg);
        state = state.copyWith(
          phase: TeacherUnlockPhase.unlocked,
          match:
              state.match?.copyWith(isUnlocked: true, unlockedContact: contact),
          unlockedContact: contact,
          isBusy: false,
          statusMessage: 'Parent contact unlocked and verified.',
        );
        return;
      }

      final order =
          state.activeOrder ?? (await _repo.loadMatchSummary(arg)).latestOrder;
      if (order == null) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.readyToUnlock,
          isBusy: false,
          statusMessage: 'No payment order found yet for this match.',
        );
        return;
      }

      await _verifyWithBackend(order: order);
    } on PaymentApiException catch (error) {
      state = state.copyWith(
        phase: TeacherUnlockPhase.pendingReconciliation,
        isBusy: false,
        errorCode: error.code,
        errorMessage: error.message,
      );
    } on Object {
      state = state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'VERIFICATION_ERROR',
        errorMessage: 'Unable to verify payment status right now.',
      );
    }
  }

  Future<PaymentOrderSummary?> _createOrReuseOrderWithKeyRotation() async {
    var key = state.clientIdempotencyKey ?? _keyGenerator();
    state = state.copyWith(clientIdempotencyKey: key);

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final order = await _repo.createPaymentOrder(
          matchId: arg,
          clientIdempotencyKey: key,
        );
        state = state.copyWith(
          phase: TeacherUnlockPhase.orderReadyForCheckout,
          activeOrder: order,
          clientIdempotencyKey: key,
          isBusy: false,
          clearError: true,
          statusMessage: order.reused
              ? 'Active server order reused (${order.formattedAmount}).'
              : 'Authoritative order created (${order.formattedAmount}).',
        );
        return order;
      } on PaymentApiException catch (error) {
        if (error.isAlreadyUnlocked) {
          try {
            final contact = await _repo.getUnlockedParentContact(arg);
            state = state.copyWith(
              phase: TeacherUnlockPhase.unlocked,
              match: state.match?.copyWith(
                isUnlocked: true,
                unlockedContact: contact,
              ),
              unlockedContact: contact,
              isBusy: false,
              clearError: true,
              statusMessage: 'Parent contact is already unlocked.',
            );
            return null;
          } on PaymentApiException catch (contactError) {
            state = state.copyWith(
              phase: TeacherUnlockPhase.error,
              isBusy: false,
              errorCode: contactError.code,
              errorMessage: contactError.message,
            );
            return null;
          }
        }

        if (error.isOrderExpiredOrFailed && attempt == 0) {
          key = _keyGenerator();
          state = state.copyWith(
            clientIdempotencyKey: key,
            clearActiveOrder: true,
          );
          continue;
        }

        final isUnauthorized =
            error.statusCode == 401 || error.statusCode == 403;
        state = state.copyWith(
          phase: isUnauthorized
              ? TeacherUnlockPhase.blockedUnauthorized
              : TeacherUnlockPhase.error,
          isBusy: false,
          errorCode: error.code,
          errorMessage: error.message,
        );
        return null;
      } on AppException catch (error) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.error,
          isBusy: false,
          errorCode: 'APP_EXCEPTION',
          errorMessage: error.message,
        );
        return null;
      }
    }

    return null;
  }

  Future<void> _verifyWithBackend({
    required PaymentOrderSummary order,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) async {
    state = state.copyWith(
      phase: TeacherUnlockPhase.verifyingPayment,
      activeOrder: order,
      isBusy: true,
      clearError: true,
      statusMessage: 'Verifying payment with Home Tutorly server...',
    );

    try {
      final result = await _repo.verifyPayment(
        orderId: order.orderId,
        gatewayOrderId: gatewayOrderId,
        gatewayPaymentId: gatewayPaymentId,
        gatewaySignature: gatewaySignature,
      );

      final updatedOrder = order.copyWith(status: result.status);

      if (result.isLateCaptureManualReview ||
          result.isExtraChargeManualReview) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.manualReviewRequired,
          activeOrder: updatedOrder,
          lastVerification: result,
          isBusy: false,
          errorCode: result.reconciliationOutcome,
          errorMessage: result.isLateCaptureManualReview
              ? 'Payment arrived after the checkout order expired/failed. '
                  'It has been logged for manual review; contact remains locked.'
              : 'An additional charge was detected for this order and logged for manual review.',
        );
        return;
      }

      if (result.unlocked) {
        final contact = await _repo.getUnlockedParentContact(arg);
        state = state.copyWith(
          phase: TeacherUnlockPhase.unlocked,
          match: state.match?.copyWith(
            isUnlocked: true,
            unlockedContact: contact,
          ),
          activeOrder: updatedOrder,
          lastVerification: result,
          unlockedContact: contact,
          isBusy: false,
          clearError: true,
          statusMessage: 'Payment captured and parent contact unlocked.',
        );
        return;
      }

      if (result.status == PaymentOrderStatus.failed) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.paymentFailed,
          activeOrder: updatedOrder,
          lastVerification: result,
          isBusy: false,
          errorCode: 'PAYMENT_FAILED',
          errorMessage:
              'Payment did not complete (gateway status: ${result.gatewayPaymentStatus ?? 'failed'}). '
              'You can start a new checkout order.',
        );
        return;
      }

      state = state.copyWith(
        phase: TeacherUnlockPhase.pendingReconciliation,
        activeOrder: updatedOrder,
        lastVerification: result,
        isBusy: false,
        clearError: true,
        statusMessage:
            'Payment is still awaiting capture confirmation (status: ${result.status.wireValue}). '
            'Tap Check Payment Status again shortly.',
      );
    } on PaymentApiException catch (error) {
      if (error.isTimeoutOrGatewayError) {
        state = state.copyWith(
          phase: TeacherUnlockPhase.pendingReconciliation,
          activeOrder: order,
          isBusy: false,
          errorCode: error.code,
          errorMessage: error.message,
          statusMessage:
              'Server verification was interrupted. Tap Check Payment Status to confirm.',
        );
        return;
      }

      final nextPhase = error.statusCode == 400 || error.statusCode == 422
          ? TeacherUnlockPhase.paymentFailed
          : TeacherUnlockPhase.error;
      state = state.copyWith(
        phase: nextPhase,
        activeOrder: order,
        isBusy: false,
        errorCode: error.code,
        errorMessage: error.message,
      );
    } on Object {
      state = state.copyWith(
        phase: TeacherUnlockPhase.error,
        activeOrder: order,
        isBusy: false,
        errorCode: 'VERIFY_UNKNOWN_ERROR',
        errorMessage: 'Unable to complete server payment verification.',
      );
    }
  }

  TeacherUnlockState? _ensureEligibleToUnlock() {
    final user = ref.read(currentAppUserProvider);
    final authFailure = _validateTeacherAccount(user);
    if (authFailure != null) {
      return state.copyWith(
        phase: TeacherUnlockPhase.blockedUnauthorized,
        isBusy: false,
        errorCode: authFailure.$1,
        errorMessage: authFailure.$2,
      );
    }

    if (state.verificationStatus != VerificationStatus.approved) {
      return state.copyWith(
        phase: TeacherUnlockPhase.blockedUnauthorized,
        isBusy: false,
        errorCode: 'TEACHER_NOT_APPROVED',
        errorMessage:
            'Approved teacher verification is required to unlock contacts.',
      );
    }

    final match = state.match;
    if (match == null) {
      return state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'MATCH_NOT_LOADED',
        errorMessage: 'Match details must be loaded before unlocking.',
      );
    }

    if (user != null && match.teacherId != user.id) {
      return state.copyWith(
        phase: TeacherUnlockPhase.blockedUnauthorized,
        isBusy: false,
        errorCode: 'NOT_MATCH_TEACHER',
        errorMessage: 'Only the assigned teacher may unlock this contact.',
      );
    }

    if (!match.isUnlocked && !match.isStatusEligibleForUnlock) {
      return state.copyWith(
        phase: TeacherUnlockPhase.error,
        isBusy: false,
        errorCode: 'INVALID_MATCH_STATUS',
        errorMessage:
            'Match status "${match.status}" is not eligible for contact unlock.',
      );
    }

    return null;
  }

  (String, String)? _validateTeacherAccount(AppUser? user) {
    if (user == null) {
      return ('UNAUTHENTICATED', 'Sign in as an approved teacher to continue.');
    }
    if (user.status != AccountStatus.active) {
      return (
        'ACCOUNT_SUSPENDED',
        'Your account status (${user.status.name}) cannot perform unlocks.',
      );
    }
    if (!user.userAppRoles.contains(UserRole.teacher)) {
      return (
        'TEACHER_ROLE_REQUIRED',
        'Teacher role is required to unlock parent contacts.',
      );
    }
    if (user.activeUserRole == UserRole.parent) {
      return (
        'SWITCH_TO_TEACHER_ROLE',
        'Switch your active role to Teacher to unlock parent contacts.',
      );
    }
    return null;
  }
}

/// Provides [TeacherUnlockController] scoped per `matchId`.
final teacherUnlockControllerProvider = NotifierProvider.autoDispose
    .family<TeacherUnlockController, TeacherUnlockState, String>(
  TeacherUnlockController.new,
);
