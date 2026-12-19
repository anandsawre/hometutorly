import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../domain/teacher_unlock_models.dart';

/// Contract for Teacher match retrieval, Razorpay payment orchestration, and
/// post-unlock Parent contact fetching.
abstract interface class TeacherUnlockRepository {
  /// Loads the current teacher's verification state and owned matches.
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview();

  /// Loads a single match summary, active/latest order, and unlock status.
  Future<TeacherMatchSummary> loadMatchSummary(String matchId);

  /// Calls `create-payment-order` sending only `match_id`,
  /// `client_idempotency_key`, and fixed `purpose = 'contact_unlock'`.
  ///
  /// Pricing is always determined authoritatively on the backend.
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  });

  /// Calls `verify-payment` to reconcile payment state authoritatively with the backend.
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  });

  /// Calls `public.is_contact_unlocked(p_match_id)` RPC.
  Future<bool> isContactUnlocked(String matchId);

  /// Calls `public.get_unlocked_parent_contact(p_match_id)` RPC.
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId);
}

/// Fail-closed repository used when Supabase has not been initialized
/// (e.g., isolated widget tests without mock overrides).
class UninitializedTeacherUnlockRepository implements TeacherUnlockRepository {
  /// Creates an [UninitializedTeacherUnlockRepository].
  const UninitializedTeacherUnlockRepository();

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<bool> isContactUnlocked(String matchId) {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) {
    throw const ConfigurationException(
      'Teacher unlock repository is unavailable before Supabase initializes.',
    );
  }
}

/// Supabase-backed implementation of [TeacherUnlockRepository].
class SupabaseTeacherUnlockRepository implements TeacherUnlockRepository {
  /// Creates a [SupabaseTeacherUnlockRepository].
  SupabaseTeacherUnlockRepository(
    this._client, {
    this.requestTimeout = const Duration(seconds: 25),
  });

  final SupabaseClient _client;

  /// Timeout applied to Edge Function invocations.
  final Duration requestTimeout;

  static VerificationStatus _parseVerificationStatus(String? raw) {
    return switch (raw?.trim()) {
      'pending' => VerificationStatus.pending,
      'approved' => VerificationStatus.approved,
      'rejected' => VerificationStatus.rejected,
      'resubmission_required' => VerificationStatus.resubmissionRequired,
      _ => VerificationStatus.unsubmitted,
    };
  }

  static Map<String, dynamic>? _asStringKeyMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map<Object?, Object?>) {
      return value.map(
        (key, val) => MapEntry(key?.toString() ?? '', val),
      );
    }
    if (value is String && value.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Parses an Edge Function [FunctionException] into a typed [PaymentApiException].
  @visibleForTesting
  static PaymentApiException mapFunctionException(FunctionException error) {
    final detailsMap = _asStringKeyMap(error.details);
    final errorObject = _asStringKeyMap(detailsMap?['error']);
    final code = (errorObject?['code'] as String?) ??
        (detailsMap?['code'] as String?) ??
        'HTTP_${error.status}';
    final message = (errorObject?['message'] as String?) ??
        (detailsMap?['message'] as String?) ??
        error.reasonPhrase ??
        'Payment service request failed (HTTP ${error.status}).';

    return PaymentApiException(
      message,
      code: code,
      statusCode: error.status,
      cause: error,
    );
  }

  /// Parses the JSON payload returned by `create-payment-order`.
  @visibleForTesting
  static PaymentOrderSummary parseCreateOrderResponse(Object? data) {
    final envelope = _asStringKeyMap(data);
    if (envelope == null || envelope['ok'] != true) {
      final errorObj = _asStringKeyMap(envelope?['error']);
      throw PaymentApiException(
        (errorObj?['message'] as String?) ??
            'Unexpected payment order response format.',
        code: (errorObj?['code'] as String?) ?? 'INVALID_RESPONSE',
      );
    }

    final orderMap = _asStringKeyMap(envelope['order']);
    if (orderMap == null) {
      throw const PaymentApiException(
        'Payment order response missed authoritative order payload.',
        code: 'INVALID_RESPONSE',
      );
    }

    return PaymentOrderSummary.fromJson(
      orderMap,
      reused: envelope['reused'] == true,
    );
  }

  /// Parses the JSON payload returned by `verify-payment`.
  @visibleForTesting
  static PaymentVerificationResult parseVerifyPaymentResponse(Object? data) {
    final envelope = _asStringKeyMap(data);
    if (envelope == null || envelope['ok'] != true) {
      final errorObj = _asStringKeyMap(envelope?['error']);
      throw PaymentApiException(
        (errorObj?['message'] as String?) ??
            'Unexpected payment verification response format.',
        code: (errorObj?['code'] as String?) ?? 'INVALID_RESPONSE',
      );
    }

    return PaymentVerificationResult.fromJson(envelope);
  }

  TeacherMatchSummary _buildMatchSummary(
    Map<String, dynamic> row, {
    Map<String, dynamic>? requirement,
    bool isUnlocked = false,
    PaymentOrderSummary? latestOrder,
    UnlockedParentContact? unlockedContact,
  }) {
    final subjectsRaw = requirement?['tuition_subjects'];
    final subjects = <String>[];
    if (subjectsRaw is List<Object?>) {
      for (final entry in subjectsRaw) {
        final subjectMap = _asStringKeyMap(entry);
        final subjectName = subjectMap?['subject_name'] as String?;
        if (subjectName != null && subjectName.trim().isNotEmpty) {
          subjects.add(subjectName.trim());
        }
      }
    }

    final createdAtRaw = row['created_at'] as String?;
    final updatedAtRaw = row['updated_at'] as String?;

    return TeacherMatchSummary(
      matchId: (row['id'] as String?) ?? '',
      requirementId: (row['requirement_id'] as String?) ?? '',
      parentId: (row['parent_id'] as String?) ?? '',
      teacherId: (row['teacher_id'] as String?) ?? '',
      status: (row['status'] as String?) ?? 'proposed',
      studentGrade: requirement?['student_grade'] as String?,
      board: requirement?['board'] as String?,
      subjects: subjects,
      budgetMin: _asDouble(requirement?['budget_min']),
      budgetMax: _asDouble(requirement?['budget_max']),
      sessionsPerWeek: _asInt(requirement?['sessions_per_week']),
      notes: requirement?['notes'] as String?,
      matchScore: _asDouble(row['match_score']),
      isUnlocked: isUnlocked,
      latestOrder: latestOrder,
      unlockedContact: unlockedContact,
      createdAt: createdAtRaw != null
          ? DateTime.tryParse(createdAtRaw)?.toUtc()
          : null,
      updatedAt: updatedAtRaw != null
          ? DateTime.tryParse(updatedAtRaw)?.toUtc()
          : null,
    );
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

  Future<Map<String, Map<String, dynamic>>> _loadRequirementsMap(
    List<String> requirementIds,
  ) async {
    if (requirementIds.isEmpty) {
      return const <String, Map<String, dynamic>>{};
    }

    final rawRows = await _client
        .from('tuition_requirements')
        .select(
          'id, student_grade, board, budget_min, budget_max, sessions_per_week, notes, tuition_subjects(subject_name)',
        )
        .inFilter('id', requirementIds);

    final result = <String, Map<String, dynamic>>{};
    for (final raw in rawRows) {
      final map = _asStringKeyMap(raw);
      final id = map?['id'] as String?;
      if (map != null && id != null && id.isNotEmpty) {
        result[id] = map;
      }
    }
    return result;
  }

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async {
    final userId = _requireUserId();

    try {
      final profileRow = await _client
          .from('teacher_profiles')
          .select('verification_status')
          .eq('user_id', userId)
          .maybeSingle();

      final verificationStatus = _parseVerificationStatus(
        profileRow?['verification_status'] as String?,
      );

      final matchRows = await _client
          .from('matches')
          .select(
            'id, requirement_id, parent_id, teacher_id, status, match_score, created_at, updated_at',
          )
          .eq('teacher_id', userId)
          .order('created_at', ascending: false);

      final parsedMatches = <Map<String, dynamic>>[];
      final requirementIds = <String>{};
      for (final raw in matchRows) {
        final map = _asStringKeyMap(raw);
        if (map != null) {
          parsedMatches.add(map);
          final reqId = map['requirement_id'] as String?;
          if (reqId != null && reqId.isNotEmpty) {
            requirementIds.add(reqId);
          }
        }
      }

      final requirementsMap =
          await _loadRequirementsMap(requirementIds.toList());

      final orderRows = await _client
          .from('payment_orders')
          .select(
            'id, match_id, purpose, gateway, gateway_order_id, amount_minor, currency, status, expires_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final latestOrderByMatch = <String, PaymentOrderSummary>{};
      for (final raw in orderRows) {
        final map = _asStringKeyMap(raw);
        if (map == null) continue;
        final order = PaymentOrderSummary.fromJson(map);
        latestOrderByMatch.putIfAbsent(order.matchId, () => order);
      }

      final unlockRows = await _client
          .from('teacher_unlocks')
          .select('match_id')
          .eq('teacher_id', userId);

      final unlockedMatchIds = <String>{};
      for (final raw in unlockRows) {
        final map = _asStringKeyMap(raw);
        final id = map?['match_id'] as String?;
        if (id != null && id.isNotEmpty) {
          unlockedMatchIds.add(id);
        }
      }

      final summaries = parsedMatches.map((row) {
        final matchId = (row['id'] as String?) ?? '';
        final reqId = (row['requirement_id'] as String?) ?? '';
        return _buildMatchSummary(
          row,
          requirement: requirementsMap[reqId],
          isUnlocked: unlockedMatchIds.contains(matchId),
          latestOrder: latestOrderByMatch[matchId],
        );
      }).toList();

      return TeacherUnlockOverview(
        verificationStatus: verificationStatus,
        matches: summaries,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw PaymentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async {
    final userId = _requireUserId();

    try {
      final row = await _client
          .from('matches')
          .select(
            'id, requirement_id, parent_id, teacher_id, status, match_score, created_at, updated_at',
          )
          .eq('id', matchId)
          .eq('teacher_id', userId)
          .maybeSingle();

      if (row == null) {
        throw const PaymentApiException(
          'Match not found or you are not the assigned teacher.',
          code: 'MATCH_NOT_FOUND',
          statusCode: 404,
        );
      }

      final reqId = (row['requirement_id'] as String?) ?? '';
      final requirementsMap = reqId.isNotEmpty
          ? await _loadRequirementsMap([reqId])
          : const <String, Map<String, dynamic>>{};

      final orderRow = await _client
          .from('payment_orders')
          .select(
            'id, match_id, purpose, gateway, gateway_order_id, amount_minor, currency, status, expires_at',
          )
          .eq('match_id', matchId)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      final latestOrder =
          orderRow != null ? PaymentOrderSummary.fromJson(orderRow) : null;
      final unlocked = await isContactUnlocked(matchId);

      UnlockedParentContact? contact;
      if (unlocked) {
        try {
          contact = await getUnlockedParentContact(matchId);
        } on PaymentApiException {
          contact = null;
        }
      }

      return _buildMatchSummary(
        row,
        requirement: requirementsMap[reqId],
        isUnlocked: unlocked,
        latestOrder: latestOrder,
        unlockedContact: contact,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw PaymentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) async {
    _requireUserId();

    try {
      final response = await _client.functions.invoke(
        'create-payment-order',
        body: <String, dynamic>{
          'match_id': matchId,
          'client_idempotency_key': clientIdempotencyKey,
          'purpose': 'contact_unlock',
        },
      ).timeout(requestTimeout);

      return parseCreateOrderResponse(response.data);
    } on TimeoutException catch (error, stackTrace) {
      throw PaymentApiException(
        'Creating the payment order timed out. Retrying will safely check for an existing order.',
        code: 'NETWORK_TIMEOUT',
        statusCode: 504,
        cause: error,
        stackTrace: stackTrace,
      );
    } on FunctionException catch (error) {
      throw mapFunctionException(error);
    }
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) async {
    _requireUserId();

    final body = <String, dynamic>{'order_id': orderId};
    if (gatewayOrderId != null &&
        gatewayPaymentId != null &&
        gatewaySignature != null) {
      body['gateway_order_id'] = gatewayOrderId;
      body['gateway_payment_id'] = gatewayPaymentId;
      body['gateway_signature'] = gatewaySignature;
    }

    try {
      final response = await _client.functions
          .invoke('verify-payment', body: body)
          .timeout(requestTimeout);

      return parseVerifyPaymentResponse(response.data);
    } on TimeoutException catch (error, stackTrace) {
      throw PaymentApiException(
        'Verification timed out. Tap Check Payment Status to reconcile with the server.',
        code: 'NETWORK_TIMEOUT',
        statusCode: 504,
        cause: error,
        stackTrace: stackTrace,
      );
    } on FunctionException catch (error) {
      throw mapFunctionException(error);
    }
  }

  @override
  Future<bool> isContactUnlocked(String matchId) async {
    _requireUserId();

    try {
      final result = await _client.rpc<Object?>(
        'is_contact_unlocked',
        params: <String, dynamic>{'p_match_id': matchId},
      );
      return result == true;
    } on PostgrestException catch (error, stackTrace) {
      throw PaymentApiException(
        error.message,
        code: error.code ?? 'RPC_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) async {
    _requireUserId();

    try {
      final result = await _client.rpc<Object?>(
        'get_unlocked_parent_contact',
        params: <String, dynamic>{'p_match_id': matchId},
      );

      if (result is List<Object?> && result.isNotEmpty) {
        final first = _asStringKeyMap(result.first);
        if (first != null) {
          return UnlockedParentContact.fromJson(first);
        }
      }

      final singleMap = _asStringKeyMap(result);
      if (singleMap != null && singleMap.isNotEmpty) {
        return UnlockedParentContact.fromJson(singleMap);
      }

      throw const PaymentApiException(
        'Parent contact is locked until verified payment unlocks this match.',
        code: 'CONTACT_LOCKED',
        statusCode: 403,
      );
    } on PostgrestException catch (error, stackTrace) {
      final isForbidden = error.code == '42501';
      throw PaymentApiException(
        error.message,
        code: isForbidden ? 'FORBIDDEN' : (error.code ?? 'RPC_ERROR'),
        statusCode: isForbidden ? 403 : null,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// Provides [TeacherUnlockRepository] backed by Supabase when initialized.
final teacherUnlockRepositoryProvider = Provider<TeacherUnlockRepository>(
  (ref) {
    if (!SupabaseInitializer.isInitialized) {
      return const UninitializedTeacherUnlockRepository();
    }
    return SupabaseTeacherUnlockRepository(ref.watch(supabaseClientProvider));
  },
);
