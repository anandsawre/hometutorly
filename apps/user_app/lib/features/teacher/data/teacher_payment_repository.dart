import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

import '../domain/teacher_payment_models.dart';
import '../domain/teacher_unlock_models.dart';

/// Contract for loading Teacher-owned payment dashboards, paginated histories,
/// individual payment/refund details, and receipt records under RLS.
abstract interface class TeacherPaymentRepository {
  /// Loads real aggregated payment statistics and recent records for the
  /// authenticated Teacher (`payment_orders.user_id = auth.uid()`).
  Future<TeacherPaymentDashboardData> loadDashboard();

  /// Loads a filtered, paginated slice of Teacher payment history.
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  });

  /// Loads one owned payment record by transaction ID, order ID, or gateway
  /// payment ID. Fails closed (`403` / `404`) for unowned or missing records.
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId);
}

/// Fail-closed repository returned when Supabase is not initialized.
class UninitializedTeacherPaymentRepository
    implements TeacherPaymentRepository {
  /// Creates an [UninitializedTeacherPaymentRepository].
  const UninitializedTeacherPaymentRepository();

  @override
  Future<TeacherPaymentDashboardData> loadDashboard() {
    throw const ConfigurationException(
      'Payment dashboard is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) {
    throw const ConfigurationException(
      'Payment history is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId) {
    throw const ConfigurationException(
      'Payment details are unavailable before Supabase initializes.',
    );
  }
}

/// Supabase-backed implementation querying ONLY RLS-permitted tables owned by
/// the authenticated Teacher (`payment_orders`, `payment_transactions`,
/// `refunds`, `teacher_unlocks`, `matches`, and safe requirement headers).
class SupabaseTeacherPaymentRepository implements TeacherPaymentRepository {
  /// Creates a [SupabaseTeacherPaymentRepository].
  SupabaseTeacherPaymentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<TeacherPaymentDashboardData> loadDashboard() async {
    final records = await _loadAllOwnedRecords();
    return TeacherPaymentDashboardData.fromRecords(records);
  }

  @override
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) async {
    final records = await _loadAllOwnedRecords();
    return paginateAndFilterRecords(
      records,
      page: page,
      pageSize: pageSize,
      category: category,
      searchQuery: searchQuery,
    );
  }

  @override
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId) async {
    final userId = _requireUserId();
    final normalizedId = paymentId.trim();
    if (normalizedId.isEmpty) {
      throw const PaymentApiException(
        'A valid payment or order reference is required.',
        code: 'INVALID_PAYMENT_ID',
        statusCode: 400,
      );
    }

    final records = await _loadAllOwnedRecords();
    for (final record in records) {
      final isMatch = record.recordId == normalizedId ||
          record.transactionId == normalizedId ||
          record.orderId == normalizedId ||
          record.gatewayPaymentId == normalizedId;
      if (isMatch) {
        if (record.teacherUserId != userId) {
          throw const PaymentApiException(
            'You do not have permission to view this payment record.',
            code: 'FORBIDDEN',
            statusCode: 403,
          );
        }
        return record;
      }
    }

    throw const PaymentApiException(
      'Payment record not found or belongs to another account.',
      code: 'PAYMENT_NOT_FOUND',
      statusCode: 404,
    );
  }

  /// Pure deterministic filter + pagination helper reused across real and test layers.
  @visibleForTesting
  static TeacherPaymentHistoryPage paginateAndFilterRecords(
    List<TeacherPaymentRecord> records, {
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) {
    final filtered = records
        .where(
          (record) =>
              record.matchesCategory(category) &&
              record.matchesQuery(searchQuery),
        )
        .toList(growable: false);

    final safePage = page < 0 ? 0 : page;
    final safePageSize = pageSize < 1 ? 20 : pageSize;
    final start = safePage * safePageSize;
    if (start >= filtered.length) {
      return TeacherPaymentHistoryPage(
        items: const <TeacherPaymentRecord>[],
        totalCount: filtered.length,
        hasMore: false,
        page: safePage,
        pageSize: safePageSize,
      );
    }

    final end = (start + safePageSize).clamp(0, filtered.length);
    return TeacherPaymentHistoryPage(
      items: filtered.sublist(start, end),
      totalCount: filtered.length,
      hasMore: end < filtered.length,
      page: safePage,
      pageSize: safePageSize,
    );
  }

  Future<List<TeacherPaymentRecord>> _loadAllOwnedRecords() async {
    final userId = _requireUserId();

    try {
      final rawOrders = await _client
          .from('payment_orders')
          .select(
            'id, user_id, match_id, purpose, amount_minor, currency, gateway, '
            'gateway_order_id, status, expires_at, created_at, updated_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final orders = <Map<String, dynamic>>[];
      final orderIds = <String>[];
      final matchIds = <String>{};

      for (final raw in rawOrders) {
        final map = _asMap(raw);
        if (map == null) continue;
        final ownerId = (map['user_id'] as String?) ?? '';
        if (ownerId.isNotEmpty && ownerId != userId) {
          continue;
        }
        final id = (map['id'] as String?) ?? '';
        final matchId = (map['match_id'] as String?) ?? '';
        if (id.isNotEmpty) {
          orders.add(map);
          orderIds.add(id);
        }
        if (matchId.isNotEmpty) {
          matchIds.add(matchId);
        }
      }

      if (orders.isEmpty) {
        return const <TeacherPaymentRecord>[];
      }

      final rawTransactions = await _client
          .from('payment_transactions')
          .select(
            'id, order_id, gateway_payment_id, amount_minor, status, '
            'reconciliation_flag, reconciliation_reason, raw_metadata, created_at',
          )
          .inFilter('order_id', orderIds)
          .order('created_at', ascending: false);

      final transactionsByOrder = <String, List<Map<String, dynamic>>>{};
      final txIds = <String>[];
      for (final raw in rawTransactions) {
        final map = _asMap(raw);
        if (map == null) continue;
        final txId = (map['id'] as String?) ?? '';
        final orderId = (map['order_id'] as String?) ?? '';
        if (txId.isEmpty || orderId.isEmpty) continue;
        txIds.add(txId);
        transactionsByOrder.putIfAbsent(orderId, () => []).add(map);
      }

      final refundsByTransaction = <String, List<TeacherRefundRecord>>{};
      if (txIds.isNotEmpty) {
        final rawRefunds = await _client
            .from('refunds')
            .select(
              'id, transaction_id, amount_minor, reason, gateway_refund_id, '
              'status, created_at, updated_at',
            )
            .inFilter('transaction_id', txIds)
            .order('created_at', ascending: false);

        for (final raw in rawRefunds) {
          final map = _asMap(raw);
          if (map == null) continue;
          final refund = TeacherRefundRecord.fromJson(map);
          if (refund.id.isEmpty || refund.transactionId.isEmpty) continue;
          refundsByTransaction
              .putIfAbsent(refund.transactionId, () => [])
              .add(refund);
        }
      }

      final unlockByMatch = <String, DateTime>{};
      final rawUnlocks = await _client
          .from('teacher_unlocks')
          .select('match_id, unlocked_at')
          .eq('teacher_id', userId)
          .inFilter('match_id', matchIds.toList(growable: false));

      for (final raw in rawUnlocks) {
        final map = _asMap(raw);
        final matchId = (map?['match_id'] as String?) ?? '';
        final unlockedAt = _parseUtc(map?['unlocked_at']);
        if (matchId.isNotEmpty && unlockedAt != null) {
          unlockByMatch[matchId] = unlockedAt;
        }
      }

      final matchStatusById = <String, String>{};
      final reqIdByMatch = <String, String>{};
      final requirementIds = <String>{};

      if (matchIds.isNotEmpty) {
        final rawMatches = await _client
            .from('matches')
            .select('id, requirement_id, status')
            .eq('teacher_id', userId)
            .inFilter('id', matchIds.toList(growable: false));

        for (final raw in rawMatches) {
          final map = _asMap(raw);
          final matchId = (map?['id'] as String?) ?? '';
          if (matchId.isEmpty) continue;
          final status = map?['status'] as String?;
          final reqId = map?['requirement_id'] as String?;
          if (status != null && status.isNotEmpty) {
            matchStatusById[matchId] = status;
          }
          if (reqId != null && reqId.isNotEmpty) {
            reqIdByMatch[matchId] = reqId;
            requirementIds.add(reqId);
          }
        }
      }

      final requirementLabels = <String, String>{};
      if (requirementIds.isNotEmpty) {
        final rawRequirements = await _client
            .from('tuition_requirements')
            .select(
              'id, student_grade, board, tuition_subjects(subject_name)',
            )
            .inFilter('id', requirementIds.toList(growable: false));

        for (final raw in rawRequirements) {
          final map = _asMap(raw);
          final reqId = (map?['id'] as String?) ?? '';
          if (reqId.isEmpty) continue;
          final label = _buildRequirementLabel(map!);
          if (label != null) {
            requirementLabels[reqId] = label;
          }
        }
      }

      final records = <TeacherPaymentRecord>[];
      for (final order in orders) {
        final orderId = (order['id'] as String?) ?? '';
        final matchId = (order['match_id'] as String?) ?? '';
        final orderStatus =
            PaymentOrderStatus.parse(order['status'] as String?);
        final orderCreatedAt = _parseUtc(order['created_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
        final orderExpiresAt = _parseUtc(order['expires_at']);
        final reqId = reqIdByMatch[matchId];
        final reqLabel = reqId != null ? requirementLabels[reqId] : null;
        final unlockedAt = unlockByMatch[matchId];
        final isUnlocked = unlockedAt != null;
        final matchStatus = matchStatusById[matchId];

        final orderTransactions = transactionsByOrder[orderId];
        if (orderTransactions != null && orderTransactions.isNotEmpty) {
          for (final tx in orderTransactions) {
            final txId = (tx['id'] as String?) ?? '';
            final txCreatedAt = _parseUtc(tx['created_at']) ?? orderCreatedAt;
            final txStatus = PaymentOrderStatus.parse(tx['status'] as String?);
            final flag = ReconciliationFlagType.parse(
              tx['reconciliation_flag'] as String?,
            );
            final metadata = TeacherPaymentRecord.extractMetadata(
              tx['raw_metadata'],
              status: txStatus,
              fallbackCreatedAt: txCreatedAt,
              flag: flag,
            );

            records.add(
              TeacherPaymentRecord(
                recordId: txId,
                orderId: orderId,
                matchId: matchId,
                teacherUserId: userId,
                purpose: (order['purpose'] as String?) ?? 'contact_unlock',
                amountMinor: _parseInt(
                  tx['amount_minor'] ?? order['amount_minor'],
                ),
                currency: (order['currency'] as String?) ?? 'INR',
                gateway: (order['gateway'] as String?) ?? 'razorpay',
                status: txStatus,
                orderStatus: orderStatus,
                createdAt: txCreatedAt,
                expiresAt: orderExpiresAt,
                gatewayOrderId: order['gateway_order_id'] as String?,
                transactionId: txId,
                gatewayPaymentId: tx['gateway_payment_id'] as String?,
                paymentMethod: metadata.paymentMethod,
                verifiedAt: metadata.verifiedAt,
                reconciliationFlag: flag,
                reconciliationReason: tx['reconciliation_reason'] as String?,
                refunds:
                    refundsByTransaction[txId] ?? const <TeacherRefundRecord>[],
                isContactUnlocked: isUnlocked,
                unlockedAt: unlockedAt,
                matchStatus: matchStatus,
                requirementLabel: reqLabel,
              ),
            );
          }
        } else {
          records.add(
            TeacherPaymentRecord(
              recordId: orderId,
              orderId: orderId,
              matchId: matchId,
              teacherUserId: userId,
              purpose: (order['purpose'] as String?) ?? 'contact_unlock',
              amountMinor: _parseInt(order['amount_minor']),
              currency: (order['currency'] as String?) ?? 'INR',
              gateway: (order['gateway'] as String?) ?? 'razorpay',
              status: orderStatus,
              orderStatus: orderStatus,
              createdAt: orderCreatedAt,
              expiresAt: orderExpiresAt,
              gatewayOrderId: order['gateway_order_id'] as String?,
              isContactUnlocked: isUnlocked,
              unlockedAt: unlockedAt,
              matchStatus: matchStatus,
              requirementLabel: reqLabel,
            ),
          );
        }
      }

      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return records;
    } on PostgrestException catch (error, stackTrace) {
      final isForbidden = error.code == '42501';
      throw PaymentApiException(
        error.message,
        code: isForbidden ? 'FORBIDDEN' : (error.code ?? 'POSTGRES_ERROR'),
        statusCode: isForbidden ? 403 : null,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.trim().isEmpty) {
      throw const PaymentApiException(
        'Authenticated teacher session is required.',
        code: 'UNAUTHORIZED',
        statusCode: 401,
      );
    }
    return userId;
  }

  static String? _buildRequirementLabel(Map<String, dynamic> row) {
    final grade = (row['student_grade'] as String?)?.trim();
    final board = (row['board'] as String?)?.trim();
    final subjectsRaw = row['tuition_subjects'];
    final subjects = <String>[];
    if (subjectsRaw is List<Object?>) {
      for (final entry in subjectsRaw) {
        final subjectMap = _asMap(entry);
        final name = (subjectMap?['subject_name'] as String?)?.trim();
        if (name != null && name.isNotEmpty) {
          subjects.add(name);
        }
      }
    }

    final parts = <String>[
      if (grade != null && grade.isNotEmpty) 'Grade $grade',
      if (board != null && board.isNotEmpty) board,
      if (subjects.isNotEmpty) subjects.take(2).join(', '),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static Map<String, dynamic>? _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map<Object?, Object?>) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  static DateTime? _parseUtc(Object? raw) {
    if (raw is String) {
      return DateTime.tryParse(raw)?.toUtc();
    }
    return null;
  }

  static int _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }
}

/// Provides [TeacherPaymentRepository] wired to Supabase when initialized.
final teacherPaymentRepositoryProvider = Provider<TeacherPaymentRepository>(
  (ref) {
    if (!SupabaseInitializer.isInitialized) {
      return const UninitializedTeacherPaymentRepository();
    }
    return SupabaseTeacherPaymentRepository(ref.watch(supabaseClientProvider));
  },
);
