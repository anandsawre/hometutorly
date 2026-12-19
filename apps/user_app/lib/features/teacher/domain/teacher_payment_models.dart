import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'teacher_unlock_models.dart';

/// Lifecycle status matching PostgreSQL `public.refund_status`.
enum RefundStatusType {
  /// No refund has been requested or recorded.
  none('none'),

  /// Refund requested; awaiting review/processing (`C-01` fail-closed).
  requested('requested'),

  /// Refund initiated with payment gateway and currently processing.
  processing('processing'),

  /// Refund completed successfully at gateway and settled in ledger.
  succeeded('succeeded'),

  /// Refund attempt failed at gateway.
  failed('failed');

  const RefundStatusType(this.wireValue);

  /// Wire/SQL enum string representation.
  final String wireValue;

  /// Parses wire value into [RefundStatusType].
  static RefundStatusType parse(String? raw) {
    return switch (raw?.trim()) {
      'requested' => RefundStatusType.requested,
      'processing' => RefundStatusType.processing,
      'succeeded' => RefundStatusType.succeeded,
      'failed' => RefundStatusType.failed,
      _ => RefundStatusType.none,
    };
  }

  /// Human-readable label shown in payment and refund status views.
  String get displayLabel {
    return switch (this) {
      RefundStatusType.none => 'No Refund',
      RefundStatusType.requested => 'Refund Requested',
      RefundStatusType.processing => 'Refund Processing',
      RefundStatusType.succeeded => 'Refund Completed',
      RefundStatusType.failed => 'Refund Failed',
    };
  }
}

/// Manual-review reconciliation flags stored on `public.payment_transactions`.
enum ReconciliationFlagType {
  /// No manual review flag attached.
  none('none'),

  /// Capture arrived after the local order was already marked failed/expired.
  lateCapture('late_capture'),

  /// A second distinct gateway payment ID succeeded on an already-captured order.
  secondCharge('second_charge'),

  /// Payment captured against a match that already had a separate captured unlock.
  duplicateMatchCharge('duplicate_match_charge');

  const ReconciliationFlagType(this.wireValue);

  /// Wire/SQL flag string representation.
  final String wireValue;

  /// Parses `payment_transactions.reconciliation_flag`.
  static ReconciliationFlagType parse(String? raw) {
    return switch (raw?.trim()) {
      'late_capture' => ReconciliationFlagType.lateCapture,
      'second_charge' => ReconciliationFlagType.secondCharge,
      'duplicate_match_charge' => ReconciliationFlagType.duplicateMatchCharge,
      _ => ReconciliationFlagType.none,
    };
  }

  /// Concise display label for manual review badges.
  String get displayLabel {
    return switch (this) {
      ReconciliationFlagType.none => 'Clear',
      ReconciliationFlagType.lateCapture => 'Manual Review (Late Capture)',
      ReconciliationFlagType.secondCharge => 'Manual Review (Extra Charge)',
      ReconciliationFlagType.duplicateMatchCharge =>
        'Manual Review (Duplicate Match)',
    };
  }
}

/// Filter categories available on the Teacher Payment History screen.
enum TeacherPaymentFilterCategory {
  /// Show all visible orders and transactions.
  all('All'),

  /// Captured and verified payments (excluding unconfirmed or failed orders).
  successful('Successful'),

  /// Created, pending, or authorized orders awaiting capture verification.
  pending('Pending'),

  /// Failed or expired payment attempts without capture.
  failed('Failed'),

  /// Records that have an associated refund status.
  refunded('Refunds'),

  /// Payments held under reconciliation manual review.
  manualReview('Manual Review');

  const TeacherPaymentFilterCategory(this.label);

  /// Chip label rendered in filters.
  final String label;
}

/// Immutable representation of one `public.refunds` row visible to the owner.
@immutable
class TeacherRefundRecord {
  /// Creates a [TeacherRefundRecord].
  const TeacherRefundRecord({
    required this.id,
    required this.transactionId,
    required this.amountMinor,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.reason,
    this.gatewayRefundId,
  });

  /// Parses a Supabase `public.refunds` row.
  factory TeacherRefundRecord.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(
          (json['created_at'] as String?) ?? '',
        )?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final updatedAt = DateTime.tryParse(
          (json['updated_at'] as String?) ?? '',
        )?.toUtc() ??
        createdAt;

    return TeacherRefundRecord(
      id: (json['id'] as String?) ?? '',
      transactionId: (json['transaction_id'] as String?) ?? '',
      amountMinor: _parseMinorInt(json['amount_minor']),
      status: RefundStatusType.parse(json['status'] as String?),
      reason: _trimOrNull(json['reason']),
      gatewayRefundId: _trimOrNull(json['gateway_refund_id']),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// PostgreSQL `refunds.id` UUID.
  final String id;

  /// Parent `payment_transactions.id` UUID.
  final String transactionId;

  /// Refund amount in minor currency units (paise).
  final int amountMinor;

  /// Authoritative refund lifecycle status.
  final RefundStatusType status;

  /// Server-recorded refund reason, if present.
  final String? reason;

  /// Razorpay refund identifier (`rfnd_...`), when present.
  final String? gatewayRefundId;

  /// Refund creation timestamp (UTC).
  final DateTime createdAt;

  /// Last update timestamp (UTC).
  final DateTime updatedAt;

  /// Formatted INR rupee string.
  String get formattedAmount => formatInrFromMinorUnits(amountMinor);
}

/// Unified Teacher-owned payment record combining `public.payment_orders`,
/// `public.payment_transactions`, `public.refunds`, `public.teacher_unlocks`,
/// and safe non-PII match context.
@immutable
class TeacherPaymentRecord {
  /// Creates a [TeacherPaymentRecord].
  const TeacherPaymentRecord({
    required this.recordId,
    required this.orderId,
    required this.matchId,
    required this.teacherUserId,
    required this.purpose,
    required this.amountMinor,
    required this.currency,
    required this.gateway,
    required this.status,
    required this.orderStatus,
    required this.createdAt,
    this.expiresAt,
    this.gatewayOrderId,
    this.transactionId,
    this.gatewayPaymentId,
    this.paymentMethod,
    this.verifiedAt,
    this.reconciliationFlag = ReconciliationFlagType.none,
    this.reconciliationReason,
    this.refunds = const <TeacherRefundRecord>[],
    this.isContactUnlocked = false,
    this.unlockedAt,
    this.matchStatus,
    this.requirementLabel,
  });

  /// Canonical unique route identifier (`transactionId` when a transaction row
  /// exists; otherwise `orderId` for pre-capture or failed orders).
  final String recordId;

  /// Local PostgreSQL `payment_orders.id` UUID.
  final String orderId;

  /// Associated `matches.id` UUID.
  final String matchId;

  /// Owning `payment_orders.user_id` UUID (must match authenticated Teacher).
  final String teacherUserId;

  /// Authoritative purpose (`contact_unlock`).
  final String purpose;

  /// Server-authoritative payable/captured amount in minor units (paise).
  final int amountMinor;

  /// ISO currency code (`INR`).
  final String currency;

  /// Payment gateway (`razorpay`).
  final String gateway;

  /// Authoritative effective payment status.
  final PaymentOrderStatus status;

  /// Parent `payment_orders.status`.
  final PaymentOrderStatus orderStatus;

  /// Timestamp when transaction or order was created (UTC).
  final DateTime createdAt;

  /// Order expiration timestamp (UTC), when available.
  final DateTime? expiresAt;

  /// Gateway order reference (`order_...`), when created.
  final String? gatewayOrderId;

  /// Local `payment_transactions.id` UUID when a gateway transaction row exists.
  final String? transactionId;

  /// Gateway payment reference (`pay_...`), when recorded.
  final String? gatewayPaymentId;

  /// Payment method (`upi`, `card`, `netbanking`, etc.) shown ONLY when present in
  /// `raw_metadata`; never fabricated.
  final String? paymentMethod;

  /// Backend verification/capture timestamp (UTC), shown ONLY when available.
  final DateTime? verifiedAt;

  /// Manual-review flag attached by backend capture/webhook reconciliation.
  final ReconciliationFlagType reconciliationFlag;

  /// Audit reason for [reconciliationFlag], if any.
  final String? reconciliationReason;

  /// Refunds attached to this transaction (newest first).
  final List<TeacherRefundRecord> refunds;

  /// Whether `teacher_unlocks` exists for [matchId].
  final bool isContactUnlocked;

  /// Unlock creation timestamp from `teacher_unlocks`, when unlocked.
  final DateTime? unlockedAt;

  /// Match lifecycle status (`contact_unlocked`, `teacher_accepted`, etc.).
  final String? matchStatus;

  /// Safe non-PII requirement summary (e.g. `Grade 10 · CBSE · Math`).
  final String? requirementLabel;

  /// Formatted INR rupee string for UI display.
  String get formattedAmount => formatInrFromMinorUnits(amountMinor);

  /// Formatted INR string using ASCII `INR` for plain-text PDF streams.
  String get asciiAmount => 'INR ${(amountMinor / 100).toStringAsFixed(2)}';

  /// Human-readable payment purpose label.
  String get purposeLabel {
    return switch (purpose.trim()) {
      'contact_unlock' => 'Parent Contact Unlock',
      '' => 'Platform Payment',
      final other => other
          .split('_')
          .where((segment) => segment.isNotEmpty)
          .map(
            (segment) =>
                '${segment[0].toUpperCase()}${segment.substring(1).toLowerCase()}',
          )
          .join(' '),
    };
  }

  /// Display reference for transaction lists (gateway payment ID, local TX UUID,
  /// or order fallback when pre-capture).
  String get primaryReferenceLabel {
    if (gatewayPaymentId != null && gatewayPaymentId!.isNotEmpty) {
      return gatewayPaymentId!;
    }
    if (transactionId != null && transactionId!.isNotEmpty) {
      return transactionId!;
    }
    return orderId;
  }

  /// Formatted payment method label when actually recorded by backend metadata.
  String? get formattedPaymentMethod {
    final raw = paymentMethod?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return switch (raw.toLowerCase()) {
      'upi' => 'UPI',
      'card' => 'Card',
      'netbanking' => 'NetBanking',
      'wallet' => 'Wallet',
      'emi' => 'EMI',
      final other =>
        '${other[0].toUpperCase()}${other.substring(1).toLowerCase()}',
    };
  }

  /// Whether manual review flag is active on this payment record.
  bool get requiresManualReview =>
      reconciliationFlag != ReconciliationFlagType.none;

  /// Most recent refund row attached to this transaction, if any.
  TeacherRefundRecord? get latestRefund =>
      refunds.isEmpty ? null : refunds.first;

  /// Whether this record has any associated refund record.
  bool get hasRefundRecord => refunds.isNotEmpty;

  /// Whether this payment is authoritatively confirmed successful.
  ///
  /// Late captures on failed orders remain fail-closed (`requiresManualReview`).
  bool get isConfirmedSuccessful =>
      status.isCapturedOrBeyond &&
      reconciliationFlag != ReconciliationFlagType.lateCapture &&
      orderStatus != PaymentOrderStatus.failed;

  /// Whether payment is awaiting checkout completion or backend capture confirmation.
  bool get isPending =>
      status == PaymentOrderStatus.created ||
      status == PaymentOrderStatus.pending ||
      status == PaymentOrderStatus.authorized;

  /// Whether payment failed without a confirmed capture.
  bool get isFailed =>
      status == PaymentOrderStatus.failed && !isConfirmedSuccessful;

  /// Strictly fail-closed receipt eligibility: only backend-confirmed captured
  /// or refunded payments may render, share, print, or export a receipt.
  bool get isReceiptEligible =>
      isConfirmedSuccessful &&
      (transactionId != null || gatewayPaymentId != null || isContactUnlocked);

  /// Deterministic receipt reference code tied to DB transaction/order UUID.
  String get receiptReference {
    final source = (transactionId ?? orderId)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toUpperCase();
    final shortCode = source.substring(0, math.min(10, source.length));
    return 'HT-RCPT-$shortCode';
  }

  /// Returns whether this record matches a UI filter category.
  bool matchesCategory(TeacherPaymentFilterCategory category) {
    return switch (category) {
      TeacherPaymentFilterCategory.all => true,
      TeacherPaymentFilterCategory.successful => isConfirmedSuccessful,
      TeacherPaymentFilterCategory.pending => isPending,
      TeacherPaymentFilterCategory.failed => isFailed,
      TeacherPaymentFilterCategory.refunded => hasRefundRecord ||
          status == PaymentOrderStatus.refunded ||
          status == PaymentOrderStatus.partiallyRefunded,
      TeacherPaymentFilterCategory.manualReview => requiresManualReview,
    };
  }

  /// Returns whether this record matches a free-text search query.
  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }

    final haystack = <String>[
      recordId,
      orderId,
      matchId,
      purpose,
      purposeLabel,
      status.wireValue,
      if (gatewayOrderId != null) gatewayOrderId!,
      if (transactionId != null) transactionId!,
      if (gatewayPaymentId != null) gatewayPaymentId!,
      if (requirementLabel != null) requirementLabel!,
      if (formattedPaymentMethod != null) formattedPaymentMethod!,
      if (latestRefund?.gatewayRefundId != null) latestRefund!.gatewayRefundId!,
      if (latestRefund?.status.displayLabel != null)
        latestRefund!.status.displayLabel,
    ].join(' ').toLowerCase();

    return haystack.contains(query);
  }

  /// Parses optional gateway method and verified timestamp safely from
  /// `payment_transactions.raw_metadata` JSONB without inventing missing values.
  static ({String? paymentMethod, DateTime? verifiedAt}) extractMetadata(
    Object? rawMetadata, {
    required PaymentOrderStatus status,
    required DateTime fallbackCreatedAt,
    required ReconciliationFlagType flag,
  }) {
    final map = _asMap(rawMetadata);
    String? method;
    DateTime? verifiedAt;

    if (map != null) {
      final gatewayPayment = _asMap(map['gateway_payment']);
      final payload = _asMap(map['payload']);
      final paymentPayload = _asMap(payload?['payment']);
      final paymentEntity = _asMap(paymentPayload?['entity']);

      method = _trimOrNull(gatewayPayment?['method']) ??
          _trimOrNull(paymentEntity?['method']) ??
          _trimOrNull(map['method']);

      verifiedAt = _parseDateTime(map['reconciled_at']) ??
          _parseDateTime(map['verified_at']) ??
          _parseDateTime(map['captured_at']) ??
          _parseDateTime(gatewayPayment?['captured_at']) ??
          _parseDateTime(paymentEntity?['captured_at']);
    }

    if (verifiedAt == null &&
        status.isCapturedOrBeyond &&
        flag != ReconciliationFlagType.lateCapture) {
      verifiedAt = fallbackCreatedAt.toUtc();
    }

    return (paymentMethod: method, verifiedAt: verifiedAt);
  }
}

/// Real aggregated Teacher payment metrics computed solely from DB rows.
@immutable
class TeacherPaymentSummaryStats {
  /// Creates [TeacherPaymentSummaryStats].
  const TeacherPaymentSummaryStats({
    required this.totalPaymentsCount,
    required this.successfulPaymentsCount,
    required this.pendingTransactionsCount,
    required this.failedTransactionsCount,
    required this.manualReviewCount,
    required this.refundedCount,
    required this.totalPaidMinor,
  });

  /// Computes authentic metrics directly from [records].
  factory TeacherPaymentSummaryStats.fromRecords(
    List<TeacherPaymentRecord> records,
  ) {
    var successful = 0;
    var pending = 0;
    var failed = 0;
    var manualReview = 0;
    var refunded = 0;
    var totalPaidMinor = 0;

    for (final record in records) {
      if (record.isConfirmedSuccessful) {
        successful++;
        totalPaidMinor += record.amountMinor;
      } else if (record.isPending) {
        pending++;
      } else if (record.isFailed) {
        failed++;
      }
      if (record.requiresManualReview) {
        manualReview++;
      }
      if (record.hasRefundRecord ||
          record.status == PaymentOrderStatus.refunded ||
          record.status == PaymentOrderStatus.partiallyRefunded) {
        refunded++;
      }
    }

    return TeacherPaymentSummaryStats(
      totalPaymentsCount: records.length,
      successfulPaymentsCount: successful,
      pendingTransactionsCount: pending,
      failedTransactionsCount: failed,
      manualReviewCount: manualReview,
      refundedCount: refunded,
      totalPaidMinor: totalPaidMinor,
    );
  }

  /// Total recorded payment orders/transactions visible to this Teacher.
  final int totalPaymentsCount;

  /// Count of confirmed successful payments.
  final int successfulPaymentsCount;

  /// Count of pending/created/authorized payment orders awaiting confirmation.
  final int pendingTransactionsCount;

  /// Count of failed payment records without capture.
  final int failedTransactionsCount;

  /// Count of records flagged for manual reconciliation review.
  final int manualReviewCount;

  /// Count of records carrying refund statuses or refunded states.
  final int refundedCount;

  /// Total captured value in minor currency units across confirmed successful payments.
  final int totalPaidMinor;

  /// Formatted total captured spend in INR.
  String get formattedTotalPaid => formatInrFromMinorUnits(totalPaidMinor);
}

/// Complete dashboard state returned by [TeacherPaymentRepository.loadDashboard].
@immutable
class TeacherPaymentDashboardData {
  /// Creates a [TeacherPaymentDashboardData].
  const TeacherPaymentDashboardData({
    required this.stats,
    required this.recentPayments,
  });

  /// Builds dashboard metrics and top-5 recent items from [records].
  factory TeacherPaymentDashboardData.fromRecords(
    List<TeacherPaymentRecord> records,
  ) {
    return TeacherPaymentDashboardData(
      stats: TeacherPaymentSummaryStats.fromRecords(records),
      recentPayments: records.take(5).toList(growable: false),
    );
  }

  /// Authoritative aggregate metrics.
  final TeacherPaymentSummaryStats stats;

  /// Recent transaction/order records (up to 5).
  final List<TeacherPaymentRecord> recentPayments;
}

/// Paginated slice of Teacher payment history records.
@immutable
class TeacherPaymentHistoryPage {
  /// Creates a [TeacherPaymentHistoryPage].
  const TeacherPaymentHistoryPage({
    required this.items,
    required this.totalCount,
    required this.hasMore,
    required this.page,
    required this.pageSize,
  });

  /// Items in this accumulated view.
  final List<TeacherPaymentRecord> items;

  /// Total filtered rows available on backend for the active query.
  final int totalCount;

  /// True when additional pages remain.
  final bool hasMore;

  /// Current zero-based page index loaded so far.
  final int page;

  /// Number of items requested per page.
  final int pageSize;
}

/// Result of a receipt action (Share, Print, Save PDF).
@immutable
class ReceiptActionOutcome {
  /// Creates a [ReceiptActionOutcome].
  const ReceiptActionOutcome({
    required this.message,
    this.savedPathOrUri,
    this.cancelled = false,
  });

  /// Human-readable status feedback.
  final String message;

  /// Optional saved file path or platform URI returned by file picker.
  final String? savedPathOrUri;

  /// True when the user canceled the native save dialog.
  final bool cancelled;
}

/// Builds deterministic plain-text summaries and valid `%PDF-1.4` bytes
/// strictly for backend-confirmed payment receipts.
abstract final class ReceiptDocumentBuilder {
  /// Formats a human-readable UTC/local receipt timestamp cleanly.
  static String formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')} $month ${local.year}, $hour:$minute';
  }

  /// Ensures [record] is strictly confirmed before exporting/sharing receipt text.
  static void assertReceiptEligible(TeacherPaymentRecord record) {
    if (!record.isReceiptEligible) {
      throw const PaymentApiException(
        'Receipts are only available for payments confirmed by the backend.',
        code: 'RECEIPT_NOT_CONFIRMED',
        statusCode: 403,
      );
    }
  }

  /// Builds share/print plain-text receipt summary for verified payments.
  static String buildPlainTextReceipt(TeacherPaymentRecord record) {
    assertReceiptEligible(record);
    final lines = <String>[
      'HOME TUTORLY — VERIFIED PAYMENT RECEIPT',
      '========================================',
      'Receipt Reference : ${record.receiptReference}',
      'Status            : Verified (${record.status.wireValue})',
      'Purpose           : ${record.purposeLabel}',
      'Amount Paid       : ${record.formattedAmount} (${record.currency})',
      'Payment Date      : ${formatTimestamp(record.verifiedAt ?? record.createdAt)}',
      'Transaction ID    : ${record.transactionId ?? 'Recorded via unlock'}',
      if (record.gatewayPaymentId != null)
        'Gateway Payment   : ${record.gatewayPaymentId}',
      'Order ID          : ${record.orderId}',
      if (record.gatewayOrderId != null)
        'Razorpay Order ID : ${record.gatewayOrderId}',
      if (record.formattedPaymentMethod != null)
        'Payment Method    : ${record.formattedPaymentMethod}',
      if (record.verifiedAt != null)
        'Verified At       : ${formatTimestamp(record.verifiedAt!)}',
      'Match Reference   : ${record.matchId}',
      if (record.requirementLabel != null)
        'Requirement       : ${record.requirementLabel}',
      if (record.latestRefund != null)
        'Refund Status     : ${record.latestRefund!.status.displayLabel} (${record.latestRefund!.formattedAmount})',
      '----------------------------------------',
      'Note: Issued against authoritative backend payment confirmation.',
    ];
    return lines.join('\n');
  }

  /// Builds valid single-page `%PDF-1.4` bytes without extra dependencies.
  static Uint8List buildPdfBytes(TeacherPaymentRecord record) {
    assertReceiptEligible(record);

    final lines = <(String text, bool bold)>[
      ('HOME TUTORLY', true),
      ('Verified Payment Receipt', true),
      (
        '----------------------------------------------------------------',
        false
      ),
      ('Receipt Reference: ${record.receiptReference}', false),
      ('Payment Status: Verified (${record.status.wireValue})', false),
      ('Payment Purpose: ${record.purposeLabel}', false),
      ('Amount Paid: ${record.asciiAmount}', true),
      (
        'Payment Date: ${formatTimestamp(record.verifiedAt ?? record.createdAt)}',
        false,
      ),
      ('Transaction ID: ${record.transactionId ?? 'Unlock verified'}', false),
      if (record.gatewayPaymentId != null)
        ('Gateway Payment ID: ${record.gatewayPaymentId}', false),
      ('Order ID: ${record.orderId}', false),
      if (record.gatewayOrderId != null)
        ('Razorpay Order ID: ${record.gatewayOrderId}', false),
      if (record.formattedPaymentMethod != null)
        ('Payment Method: ${record.formattedPaymentMethod}', false),
      if (record.verifiedAt != null)
        ('Verified Timestamp: ${formatTimestamp(record.verifiedAt!)}', false),
      ('Match Reference: ${record.matchId}', false),
      if (record.requirementLabel != null)
        ('Requirement: ${record.requirementLabel}', false),
      if (record.latestRefund != null)
        (
          'Refund Status: ${record.latestRefund!.status.displayLabel} (INR ${(record.latestRefund!.amountMinor / 100).toStringAsFixed(2)})',
          false,
        ),
      (
        '----------------------------------------------------------------',
        false
      ),
      ('Issued strictly against backend payment verification.', false),
    ];

    final streamBuffer = StringBuffer('BT\n');
    var y = 760;
    for (var i = 0; i < lines.length; i++) {
      final (rawText, isBold) = lines[i];
      final fontKey = isBold ? '/F2' : '/F1';
      final fontSize = i == 0
          ? 18
          : i == 1
              ? 13
              : 10;
      final safe = _escapePdfLiteral(rawText);
      streamBuffer.writeln('$fontKey $fontSize Tf');
      streamBuffer.writeln('1 0 0 1 54 $y Tm');
      streamBuffer.writeln('($safe) Tj');
      y -= i <= 1 ? 24 : 18;
    }
    streamBuffer.writeln('ET');

    final streamContent = streamBuffer.toString();
    final streamLength = utf8.encode(streamContent).length;

    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
          '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
      '6 0 obj\n<< /Length $streamLength >>\nstream\n$streamContent\nendstream\nendobj\n',
    ];

    final pdf = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final object in objects) {
      offsets.add(utf8.encode(pdf.toString()).length);
      pdf.write(object);
    }

    final xrefOffset = utf8.encode(pdf.toString()).length;
    pdf.writeln('xref');
    pdf.writeln('0 ${objects.length + 1}');
    pdf.writeln('0000000000 65535 f ');
    for (var i = 1; i < offsets.length; i++) {
      pdf.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    pdf.writeln('trailer');
    pdf.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    pdf.writeln('startxref');
    pdf.writeln('$xrefOffset');
    pdf.writeln('%%EOF');

    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }

  static String _escapePdfLiteral(String input) {
    final ascii = input.replaceAll(RegExp(r'[^\x20-\x7E]'), '-');
    return ascii
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }
}

String? _trimOrNull(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map<Object?, Object?>) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return null;
}

int _parseMinorInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw) ?? 0;
  return 0;
}

DateTime? _parseDateTime(Object? raw) {
  if (raw is String) {
    return DateTime.tryParse(raw)?.toUtc();
  }
  if (raw is int) {
    return DateTime.fromMillisecondsSinceEpoch(raw * 1000, isUtc: true);
  }
  if (raw is num) {
    return DateTime.fromMillisecondsSinceEpoch(raw.toInt() * 1000, isUtc: true);
  }
  return null;
}
