import 'package:flutter/foundation.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

/// Order lifecycle status matching PostgreSQL `public.payment_status`.
enum PaymentOrderStatus {
  /// Local or gateway order created, payment not started yet.
  created('created'),

  /// Checkout initiated / awaiting capture confirmation.
  pending('pending'),

  /// Payment authorized at gateway, awaiting capture.
  authorized('authorized'),

  /// Authoritatively captured at gateway.
  captured('captured'),

  /// Payment failed or expired.
  failed('failed'),

  /// Full refund completed.
  refunded('refunded'),

  /// Partial refund completed.
  partiallyRefunded('partially_refunded');

  const PaymentOrderStatus(this.wireValue);

  /// Wire/SQL enum string representation.
  final String wireValue;

  /// Whether this status keeps the active per-match order lock open.
  bool get isActiveLock =>
      this == created || this == pending || this == authorized;

  /// Whether this status represents a completed capture.
  bool get isCapturedOrBeyond =>
      this == captured || this == refunded || this == partiallyRefunded;

  /// Parses a wire enum string into [PaymentOrderStatus].
  static PaymentOrderStatus parse(String? raw) {
    return switch (raw?.trim()) {
      'created' => PaymentOrderStatus.created,
      'pending' => PaymentOrderStatus.pending,
      'authorized' => PaymentOrderStatus.authorized,
      'captured' => PaymentOrderStatus.captured,
      'failed' => PaymentOrderStatus.failed,
      'refunded' => PaymentOrderStatus.refunded,
      'partially_refunded' => PaymentOrderStatus.partiallyRefunded,
      _ => PaymentOrderStatus.created,
    };
  }
}

/// Formats integer paise/minor currency units returned by backend into INR display text.
///
/// This utility only formats server-provided [amountMinor]; pricing is never
/// calculated or chosen on the client.
String formatInrFromMinorUnits(int amountMinor) {
  final rupees = amountMinor / 100;
  return '₹${rupees.toStringAsFixed(2)}';
}

/// Server-created payment order metadata returned by `create-payment-order`
/// or projected from `public.payment_orders`.
@immutable
class PaymentOrderSummary {
  /// Creates a [PaymentOrderSummary].
  const PaymentOrderSummary({
    required this.orderId,
    required this.matchId,
    required this.purpose,
    required this.gateway,
    required this.amountMinor,
    required this.currency,
    required this.status,
    required this.expiresAt,
    this.gatewayOrderId,
    this.receipt,
    this.keyId,
    this.reused = false,
  });

  /// Parses a [PaymentOrderSummary] from `create-payment-order` or `payment_orders`.
  factory PaymentOrderSummary.fromJson(
    Map<String, dynamic> json, {
    bool reused = false,
  }) {
    final rawOrderId =
        (json['order_id'] as String?) ?? (json['id'] as String?) ?? '';
    final rawMatchId = (json['match_id'] as String?) ?? '';
    final rawAmount = json['amount_minor'];
    final amountMinor = rawAmount is int
        ? rawAmount
        : rawAmount is num
            ? rawAmount.toInt()
            : int.tryParse(rawAmount?.toString() ?? '') ?? 0;

    return PaymentOrderSummary(
      orderId: rawOrderId,
      matchId: rawMatchId,
      purpose: (json['purpose'] as String?) ?? 'contact_unlock',
      gateway: (json['gateway'] as String?) ?? 'razorpay',
      gatewayOrderId: json['gateway_order_id'] as String?,
      receipt: (json['receipt'] as String?) ?? rawOrderId,
      amountMinor: amountMinor,
      currency: (json['currency'] as String?) ?? 'INR',
      status: PaymentOrderStatus.parse(json['status'] as String?),
      expiresAt: DateTime.parse(json['expires_at'] as String).toUtc(),
      keyId: json['key_id'] as String?,
      reused: reused,
    );
  }

  /// Local PostgreSQL `payment_orders.id` UUID.
  final String orderId;

  /// Associated match UUID.
  final String matchId;

  /// Authoritative payment purpose (`contact_unlock`).
  final String purpose;

  /// Payment gateway identifier (`razorpay`).
  final String gateway;

  /// Razorpay order ID (`order_...`).
  final String? gatewayOrderId;

  /// Receipt identifier (`payment_orders.id`).
  final String? receipt;

  /// Server-authoritative payable amount in minor units (paise).
  final int amountMinor;

  /// Currency code (`INR`).
  final String currency;

  /// Current local order status.
  final PaymentOrderStatus status;

  /// Order expiration timestamp (UTC).
  final DateTime expiresAt;

  /// Public Razorpay Key ID (`rzp_test_...` / `rzp_live_...`) supplied by server.
  final String? keyId;

  /// Whether backend reused an existing active order.
  final bool reused;

  /// Formatted INR rupee string for UI display.
  String get formattedAmount => formatInrFromMinorUnits(amountMinor);

  /// Whether the checkout order has passed [expiresAt] relative to [now].
  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now.toUtc());

  /// Returns a copy with updated fields.
  PaymentOrderSummary copyWith({
    String? gatewayOrderId,
    PaymentOrderStatus? status,
    String? keyId,
    bool? reused,
  }) {
    return PaymentOrderSummary(
      orderId: orderId,
      matchId: matchId,
      purpose: purpose,
      gateway: gateway,
      gatewayOrderId: gatewayOrderId ?? this.gatewayOrderId,
      receipt: receipt,
      amountMinor: amountMinor,
      currency: currency,
      status: status ?? this.status,
      expiresAt: expiresAt,
      keyId: keyId ?? this.keyId,
      reused: reused ?? this.reused,
    );
  }
}

/// Authoritative verification & reconciliation result from `verify-payment`.
@immutable
class PaymentVerificationResult {
  /// Creates a [PaymentVerificationResult].
  const PaymentVerificationResult({
    required this.orderId,
    required this.status,
    required this.unlocked,
    this.reconciliationOutcome,
    this.gatewayPaymentStatus,
  });

  /// Parses JSON returned by `verify-payment`.
  factory PaymentVerificationResult.fromJson(Map<String, dynamic> json) {
    return PaymentVerificationResult(
      orderId: (json['order_id'] as String?) ?? '',
      status: PaymentOrderStatus.parse(json['status'] as String?),
      unlocked: json['unlocked'] == true,
      reconciliationOutcome: json['reconciliation_outcome'] as String?,
      gatewayPaymentStatus: json['gateway_payment_status'] as String?,
    );
  }

  /// Local payment order UUID.
  final String orderId;

  /// Backend order status after verification.
  final PaymentOrderStatus status;

  /// Whether `teacher_unlocks` exists in DB for this match.
  final bool unlocked;

  /// Reconciliation outcome emitted by PostgreSQL capture RPC, if any.
  final String? reconciliationOutcome;

  /// Latest gateway payment status fetched by server, if available.
  final String? gatewayPaymentStatus;

  /// True when a late capture hit a failed/expired order and requires manual review.
  bool get isLateCaptureManualReview =>
      reconciliationOutcome == 'late_capture_manual_review';

  /// True when duplicate/extra payment evidence requires admin manual review.
  bool get isExtraChargeManualReview =>
      reconciliationOutcome == 'second_charge_manual_review' ||
      reconciliationOutcome == 'duplicate_match_charge_manual_review';
}

/// Parent contact details returned strictly post-unlock via
/// `public.get_unlocked_parent_contact(p_match_id uuid)`.
///
/// Deliberately excludes email, street address, and GPS coordinates.
@immutable
class UnlockedParentContact {
  /// Creates an [UnlockedParentContact].
  const UnlockedParentContact({
    required this.matchId,
    required this.parentId,
    required this.parentFullName,
    this.parentPhone,
    this.city,
    this.state,
  });

  /// Parses one row returned by `public.get_unlocked_parent_contact`.
  factory UnlockedParentContact.fromJson(Map<String, dynamic> json) {
    return UnlockedParentContact(
      matchId: (json['match_id'] as String?) ?? '',
      parentId: (json['parent_id'] as String?) ?? '',
      parentFullName: (json['parent_full_name'] as String?) ?? '',
      parentPhone: json['parent_phone'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
    );
  }

  /// Unlocked match UUID.
  final String matchId;

  /// Parent profile UUID.
  final String parentId;

  /// Parent full name.
  final String parentFullName;

  /// Verified parent contact phone number.
  final String? parentPhone;

  /// City from parent address.
  final String? city;

  /// State from parent address.
  final String? state;

  /// Formatted regional location (`City, State`).
  String get locationLabel {
    final parts = <String>[
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
      if (state != null && state!.trim().isNotEmpty) state!.trim(),
    ];
    return parts.join(', ');
  }
}

/// Teacher view of an assigned match before and after contact unlock.
@immutable
class TeacherMatchSummary {
  /// Creates a [TeacherMatchSummary].
  const TeacherMatchSummary({
    required this.matchId,
    required this.requirementId,
    required this.parentId,
    required this.teacherId,
    required this.status,
    this.studentGrade,
    this.board,
    this.subjects = const <String>[],
    this.budgetMin,
    this.budgetMax,
    this.sessionsPerWeek,
    this.notes,
    this.matchScore,
    this.isUnlocked = false,
    this.latestOrder,
    this.unlockedContact,
    this.createdAt,
    this.updatedAt,
  });

  /// Match UUID (`public.matches.id`).
  final String matchId;

  /// Requirement UUID (`public.matches.requirement_id`).
  final String requirementId;

  /// Parent UUID (`public.matches.parent_id`).
  final String parentId;

  /// Assigned teacher UUID (`public.matches.teacher_id`).
  final String teacherId;

  /// Match lifecycle status (`proposed`, `parent_interested`, `teacher_accepted`, `contact_unlocked`, etc.).
  final String status;

  /// Optional student grade when requirement is visible under RLS.
  final String? studentGrade;

  /// Optional education board.
  final String? board;

  /// Subject names attached to the tuition requirement.
  final List<String> subjects;

  /// Optional minimum budget in INR.
  final double? budgetMin;

  /// Optional maximum budget in INR.
  final double? budgetMax;

  /// Optional sessions per week.
  final int? sessionsPerWeek;

  /// Optional requirement notes.
  final String? notes;

  /// Optional match score.
  final double? matchScore;

  /// Whether `teacher_unlocks` exists for this match.
  final bool isUnlocked;

  /// Most recent payment order visible to this teacher, if any.
  final PaymentOrderSummary? latestOrder;

  /// Parent contact loaded strictly from `get_unlocked_parent_contact`.
  final UnlockedParentContact? unlockedContact;

  /// Match creation timestamp.
  final DateTime? createdAt;

  /// Match update timestamp.
  final DateTime? updatedAt;

  /// Whether backend Edge Function accepts `create-payment-order` for this status.
  bool get isStatusEligibleForUnlock =>
      status == 'parent_interested' || status == 'teacher_accepted';

  /// Returns a copy with updated fields.
  TeacherMatchSummary copyWith({
    String? status,
    bool? isUnlocked,
    PaymentOrderSummary? latestOrder,
    UnlockedParentContact? unlockedContact,
  }) {
    return TeacherMatchSummary(
      matchId: matchId,
      requirementId: requirementId,
      parentId: parentId,
      teacherId: teacherId,
      status: status ?? this.status,
      studentGrade: studentGrade,
      board: board,
      subjects: subjects,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      sessionsPerWeek: sessionsPerWeek,
      notes: notes,
      matchScore: matchScore,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      latestOrder: latestOrder ?? this.latestOrder,
      unlockedContact: unlockedContact ?? this.unlockedContact,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Snapshot of teacher approval status and visible matches for dashboard screens.
@immutable
class TeacherUnlockOverview {
  /// Creates a [TeacherUnlockOverview].
  const TeacherUnlockOverview({
    required this.verificationStatus,
    required this.matches,
  });

  /// Current teacher's `teacher_profiles.verification_status`.
  final VerificationStatus verificationStatus;

  /// Matches belonging to the current teacher.
  final List<TeacherMatchSummary> matches;

  /// Whether the teacher is verified and approved to unlock parent contacts.
  bool get isApprovedTeacher =>
      verificationStatus == VerificationStatus.approved;
}

/// Typed exception for Edge Function and payment RPC failures.
class PaymentApiException extends AppException {
  /// Creates a [PaymentApiException].
  const PaymentApiException(
    super.message, {
    required this.code,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable error code (e.g. `ORDER_EXPIRED_OR_FAILED`).
  final String code;

  /// HTTP status code if available.
  final int? statusCode;

  /// True when the prior idempotency key belongs to a failed or expired order.
  bool get isOrderExpiredOrFailed => code == 'ORDER_EXPIRED_OR_FAILED';

  /// True when backend indicates contact is already unlocked.
  bool get isAlreadyUnlocked => code == 'ALREADY_UNLOCKED';

  /// True when timeout / transient network failure happened.
  bool get isTimeoutOrGatewayError =>
      statusCode == 502 ||
      statusCode == 504 ||
      code == 'NETWORK_TIMEOUT' ||
      code == 'GATEWAY_COMMUNICATION_ERROR' ||
      code == 'GATEWAY_VERIFICATION_FAILED';
}
