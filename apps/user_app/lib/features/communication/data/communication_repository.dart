import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../domain/communication_models.dart';

/// Contract for Conversations, Messages, Notifications, Support Tickets,
/// and Reviews under Home Tutorly V1.6.3 RLS & privacy boundaries.
abstract interface class CommunicationRepository {
  /// Loads active user's conversations without exposing unauthorized PII.
  Future<List<ConversationSummary>> listConversations({required UserRole role});

  /// Loads conversation metadata and ordered chat history for [conversationId].
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  });

  /// Inserts a non-empty message into `public.messages` for [conversationId].
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  });

  /// Updates ONLY `conversation_participants.last_read_at` for `auth.uid()`.
  Future<void> markConversationRead(String conversationId);

  /// Optional live message stream for [conversationId].
  Stream<List<ChatMessage>> watchMessages(String conversationId);

  /// Loads all notifications belonging to the signed-in user.
  Future<List<PlatformNotificationItem>> loadNotifications();

  /// Updates ONLY `notifications.read_at` (`trg_notifications_guard`).
  Future<void> setNotificationReadState({
    required String notificationId,
    required bool markRead,
  });

  /// Marks all currently unread owned notifications as read.
  Future<void> markAllNotificationsRead();

  /// Deletes an owned notification (`notifications_delete_policy`).
  Future<void> deleteNotification(String notificationId);

  /// Lists `public.support_tickets` owned by the authenticated user.
  Future<List<SupportTicket>> listSupportTickets();

  /// Loads one owned support ticket by [ticketId].
  Future<SupportTicket> loadSupportTicketDetail(String ticketId);

  /// Creates a new support ticket (`status` server-defaulted to `'open'`).
  Future<SupportTicket> createSupportTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  });

  /// Loads published reviews (`is_published = true`), user-submitted reviews,
  /// and eligible owned matches lacking a review (`reviews.match_id UNIQUE`).
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role});

  /// Inserts a pre-moderated review (`is_published: false`, `C-05`).
  Future<ReviewRecord> submitReview({
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  });
}

/// Fail-closed repository returned before Supabase is initialized.
class UninitializedCommunicationRepository implements CommunicationRepository {
  /// Creates an [UninitializedCommunicationRepository].
  const UninitializedCommunicationRepository();

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) =>
      throw const ConfigurationException(
        'Messaging is unavailable before Supabase initializes.',
      );

  @override
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  }) =>
      throw const ConfigurationException(
        'Conversation details are unavailable before Supabase initializes.',
      );

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  }) =>
      throw const ConfigurationException(
        'Sending messages is unavailable before Supabase initializes.',
      );

  @override
  Future<void> markConversationRead(String conversationId) =>
      throw const ConfigurationException(
        'Conversation updates are unavailable before Supabase initializes.',
      );

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      const Stream<List<ChatMessage>>.empty();

  @override
  Future<List<PlatformNotificationItem>> loadNotifications() =>
      throw const ConfigurationException(
        'Notifications are unavailable before Supabase initializes.',
      );

  @override
  Future<void> setNotificationReadState({
    required String notificationId,
    required bool markRead,
  }) =>
      throw const ConfigurationException(
        'Notification updates are unavailable before Supabase initializes.',
      );

  @override
  Future<void> markAllNotificationsRead() => throw const ConfigurationException(
        'Notification updates are unavailable before Supabase initializes.',
      );

  @override
  Future<void> deleteNotification(String notificationId) =>
      throw const ConfigurationException(
        'Notification deletion is unavailable before Supabase initializes.',
      );

  @override
  Future<List<SupportTicket>> listSupportTickets() =>
      throw const ConfigurationException(
        'Support tickets are unavailable before Supabase initializes.',
      );

  @override
  Future<SupportTicket> loadSupportTicketDetail(String ticketId) =>
      throw const ConfigurationException(
        'Support ticket details are unavailable before Supabase initializes.',
      );

  @override
  Future<SupportTicket> createSupportTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  }) =>
      throw const ConfigurationException(
        'Creating support tickets is unavailable before Supabase initializes.',
      );

  @override
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role}) =>
      throw const ConfigurationException(
        'Reviews are unavailable before Supabase initializes.',
      );

  @override
  Future<ReviewRecord> submitReview({
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  }) =>
      throw const ConfigurationException(
        'Submitting reviews is unavailable before Supabase initializes.',
      );
}

/// Live Supabase-backed [CommunicationRepository] enforcing V1.6.3 schema,
/// trigger guards, and privacy boundaries.
class SupabaseCommunicationRepository implements CommunicationRepository {
  /// Creates a [SupabaseCommunicationRepository].
  SupabaseCommunicationRepository(this._client);

  final SupabaseClient _client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.trim().isEmpty) {
      throw const CommunicationApiException(
        'An authenticated session is required.',
        code: 'UNAUTHORIZED',
        statusCode: 401,
      );
    }
    return userId;
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map<Object?, Object?>) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  static List<Map<String, dynamic>> _asMapList(Object? value) {
    if (value is! List<Object?>) return const <Map<String, dynamic>>[];
    return value.map(_asMap).whereType<Map<String, dynamic>>().toList();
  }

  static CommunicationApiException _mapPostgrest(
    PostgrestException error,
    StackTrace stackTrace,
  ) {
    final isForbidden = error.code == '42501';
    return CommunicationApiException(
      error.message,
      code: isForbidden ? 'FORBIDDEN' : (error.code ?? 'POSTGRES_ERROR'),
      statusCode: isForbidden ? 403 : null,
      cause: error,
      stackTrace: stackTrace,
    );
  }

  Future<Map<String, String>> _loadApprovedTeacherNames() async {
    try {
      final raw = await _client.rpc<Object?>(
        'list_approved_teachers',
        params: <String, dynamic>{
          'p_city': null,
          'p_subject': null,
          'p_limit': 100,
          'p_offset': 0,
        },
      );
      final map = <String, String>{};
      for (final row in _asMapList(raw)) {
        final id = (row['teacher_id'] as String?) ?? '';
        final name = (row['full_name'] as String?)?.trim() ?? '';
        if (id.isNotEmpty && name.isNotEmpty) {
          map[id] = name;
        }
      }
      return map;
    } on PostgrestException {
      return const <String, String>{};
    }
  }

  Future<Map<String, String>> _loadUnlockedParentNames(
    String teacherId,
    Iterable<String> matchIds,
  ) async {
    final ids = matchIds.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const <String, String>{};

    final names = <String, String>{};
    try {
      final unlockRows = await _client
          .from('teacher_unlocks')
          .select('match_id')
          .eq('teacher_id', teacherId)
          .inFilter('match_id', ids);

      for (final row in _asMapList(unlockRows)) {
        final matchId = (row['match_id'] as String?) ?? '';
        if (matchId.isEmpty) continue;
        try {
          final rpcRes = await _client.rpc<Object?>(
            'get_unlocked_parent_contact',
            params: <String, dynamic>{'p_match_id': matchId},
          );
          final contactRows = _asMapList(rpcRes);
          final first =
              contactRows.isNotEmpty ? contactRows.first : _asMap(rpcRes);
          final fullName =
              (first?['parent_full_name'] as String?)?.trim() ?? '';
          if (fullName.isNotEmpty) {
            names[matchId] = fullName;
          }
        } on PostgrestException {
          // Keep privacy fallback label when contact RPC fails or is locked.
        }
      }
    } on PostgrestException {
      return const <String, String>{};
    }
    return names;
  }

  Future<Map<String, String>> _loadRequirementLabels(
    Iterable<String> requirementIds,
  ) async {
    final ids = requirementIds.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const <String, String>{};

    try {
      final rows = await _client
          .from('tuition_requirements')
          .select('id, student_grade, board')
          .inFilter('id', ids);
      final labels = <String, String>{};
      for (final row in _asMapList(rows)) {
        final id = (row['id'] as String?) ?? '';
        final grade = (row['student_grade'] as String?)?.trim();
        final board = (row['board'] as String?)?.trim();
        final parts = <String>[
          if (grade != null && grade.isNotEmpty) 'Grade $grade',
          if (board != null && board.isNotEmpty) board,
        ];
        if (id.isNotEmpty && parts.isNotEmpty) {
          labels[id] = parts.join(' · ');
        }
      }
      return labels;
    } on PostgrestException {
      return const <String, String>{};
    }
  }

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) async {
    final userId = _requireUserId();
    try {
      final rawConvs = await _client
          .from('conversations')
          .select('id, match_id, created_at, last_message_at')
          .order('last_message_at', ascending: false);
      final convRows = _asMapList(rawConvs);
      if (convRows.isEmpty) return const <ConversationSummary>[];

      final convIds = convRows
          .map((c) => (c['id'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toList(growable: false);
      final matchIds = convRows
          .map((c) => (c['match_id'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList(growable: false);

      final rawParticipants = await _client
          .from('conversation_participants')
          .select('conversation_id, user_id, last_read_at')
          .inFilter('conversation_id', convIds);

      final myReadByConv = <String, DateTime?>{};
      final otherReadByConv = <String, DateTime?>{};
      for (final p in _asMapList(rawParticipants)) {
        final cid = (p['conversation_id'] as String?) ?? '';
        final pid = (p['user_id'] as String?) ?? '';
        final readAt = p['last_read_at'] is String
            ? DateTime.tryParse(p['last_read_at'] as String)?.toUtc()
            : null;
        if (cid.isEmpty) continue;
        if (pid == userId) {
          myReadByConv[cid] = readAt;
        } else {
          final existing = otherReadByConv[cid];
          if (readAt != null &&
              (existing == null || readAt.isAfter(existing))) {
            otherReadByConv[cid] = readAt;
          }
        }
      }

      final matchById = <String, Map<String, dynamic>>{};
      final reqIds = <String>{};
      if (matchIds.isNotEmpty) {
        final rawMatches = await _client
            .from('matches')
            .select('id, requirement_id, parent_id, teacher_id, status')
            .inFilter('id', matchIds);
        for (final m in _asMapList(rawMatches)) {
          final id = (m['id'] as String?) ?? '';
          final reqId = (m['requirement_id'] as String?) ?? '';
          if (id.isNotEmpty) {
            matchById[id] = m;
          }
          if (reqId.isNotEmpty) {
            reqIds.add(reqId);
          }
        }
      }

      final reqLabels = await _loadRequirementLabels(reqIds);
      final teacherNames = role == UserRole.parent
          ? await _loadApprovedTeacherNames()
          : const <String, String>{};
      final unlockedParentNames = role == UserRole.teacher
          ? await _loadUnlockedParentNames(userId, matchIds)
          : const <String, String>{};

      final rawRecentMessages = await _client
          .from('messages')
          .select('conversation_id, sender_id, body, created_at')
          .inFilter('conversation_id', convIds)
          .order('created_at', ascending: false);

      final latestMsgByConv = <String, Map<String, dynamic>>{};
      for (final msg in _asMapList(rawRecentMessages)) {
        final cid = (msg['conversation_id'] as String?) ?? '';
        if (cid.isNotEmpty) {
          latestMsgByConv.putIfAbsent(cid, () => msg);
        }
      }

      final summaries = <ConversationSummary>[];
      for (final row in convRows) {
        final id = (row['id'] as String?) ?? '';
        if (id.isEmpty) continue;
        final matchId = row['match_id'] as String?;
        final match = matchId != null ? matchById[matchId] : null;
        final reqId = match?['requirement_id'] as String?;
        final reqLabel = reqId != null ? reqLabels[reqId] : null;
        final matchStatus = match?['status'] as String?;

        final participantLabel = _resolveParticipantLabel(
          role: role,
          matchId: matchId,
          match: match,
          teacherNames: teacherNames,
          unlockedParentNames: unlockedParentNames,
        );

        final createdAt = _parseIsoUtc(row['created_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
        final latestMsg = latestMsgByConv[id];
        final lastMessageAt = _parseIsoUtc(row['last_message_at']) ??
            _parseIsoUtc(latestMsg?['created_at']);

        summaries.add(
          ConversationSummary(
            id: id,
            matchId: matchId,
            participantLabel: participantLabel,
            matchStatus: matchStatus,
            requirementLabel: reqLabel,
            createdAt: createdAt,
            lastMessageAt: lastMessageAt,
            lastMessagePreview: latestMsg?['body'] as String?,
            lastMessageSenderId: latestMsg?['sender_id'] as String?,
            currentUserLastReadAt: myReadByConv[id],
            otherParticipantLastReadAt: otherReadByConv[id],
            currentUserId: userId,
          ),
        );
      }

      summaries.sort((a, b) {
        final left = a.lastMessageAt ?? a.createdAt;
        final right = b.lastMessageAt ?? b.createdAt;
        return right.compareTo(left);
      });
      return summaries;
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  String _resolveParticipantLabel({
    required UserRole role,
    required String? matchId,
    required Map<String, dynamic>? match,
    required Map<String, String> teacherNames,
    required Map<String, String> unlockedParentNames,
  }) {
    if (matchId == null || matchId.isEmpty) {
      return 'Platform Support Conversation';
    }
    if (role == UserRole.parent) {
      final teacherId = match?['teacher_id'] as String?;
      final name = teacherId != null ? teacherNames[teacherId] : null;
      return name ?? 'Matched Tutor';
    }
    final unlockedName = unlockedParentNames[matchId];
    return unlockedName ?? 'Matched Parent';
  }

  @override
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  }) async {
    final userId = _requireUserId();
    final trimmedId = conversationId.trim();
    if (trimmedId.isEmpty) {
      throw const CommunicationApiException(
        'A valid conversation ID is required.',
        code: 'INVALID_CONVERSATION_ID',
        statusCode: 400,
      );
    }

    try {
      final convs = await listConversations(role: role);
      ConversationSummary? matched;
      for (final c in convs) {
        if (c.id == trimmedId) {
          matched = c;
          break;
        }
      }
      if (matched == null) {
        throw const CommunicationApiException(
          'Conversation not found or you are not a participant.',
          code: 'CONVERSATION_NOT_FOUND',
          statusCode: 404,
        );
      }

      final rawMessages = await _client
          .from('messages')
          .select('id, conversation_id, sender_id, body, created_at')
          .eq('conversation_id', trimmedId)
          .order('created_at', ascending: true);

      final messages = _asMapList(rawMessages)
          .map(ChatMessage.fromJson)
          .toList(growable: false);

      return ConversationDetail(
        summary: matched,
        currentUserId: userId,
        messages: messages,
      );
    } on CommunicationApiException {
      rethrow;
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  }) async {
    final userId = _requireUserId();
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw const CommunicationApiException(
        'Message body cannot be blank.',
        code: 'EMPTY_MESSAGE',
        statusCode: 400,
      );
    }

    try {
      final inserted = await _client
          .from('messages')
          .insert(<String, dynamic>{
            'conversation_id': conversationId,
            'sender_id': userId,
            'body': trimmed,
          })
          .select('id, conversation_id, sender_id, body, created_at')
          .single();

      return ChatMessage.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    final userId = _requireUserId();
    try {
      // Strictly send ONLY `last_read_at` to satisfy trg_conversation_participants_guard.
      await _client
          .from('conversation_participants')
          .update(<String, dynamic>{
            'last_read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('conversation_id', conversationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    try {
      return _client
          .from('messages')
          .stream(primaryKey: const <String>['id'])
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true)
          .map((rows) => rows.map(ChatMessage.fromJson).toList());
    } on Object {
      return const Stream<List<ChatMessage>>.empty();
    }
  }

  @override
  Future<List<PlatformNotificationItem>> loadNotifications() async {
    final userId = _requireUserId();
    try {
      final raw = await _client
          .from('notifications')
          .select('id, type, title, body, data, read_at, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return _asMapList(raw)
          .map(PlatformNotificationItem.fromJson)
          .toList(growable: false);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<void> setNotificationReadState({
    required String notificationId,
    required bool markRead,
  }) async {
    final userId = _requireUserId();
    try {
      // Strictly send ONLY `read_at` to satisfy trg_notifications_guard.
      await _client
          .from('notifications')
          .update(<String, dynamic>{
            'read_at':
                markRead ? DateTime.now().toUtc().toIso8601String() : null,
          })
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final userId = _requireUserId();
    try {
      await _client
          .from('notifications')
          .update(<String, dynamic>{
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', userId)
          .isFilter('read_at', null);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('notifications')
          .delete()
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<List<SupportTicket>> listSupportTickets() async {
    final userId = _requireUserId();
    try {
      final raw = await _client
          .from('support_tickets')
          .select(
            'id, user_id, assigned_admin_id, subject, description, status, '
            'priority, created_at, updated_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return _asMapList(raw)
          .map(SupportTicket.fromJson)
          .toList(growable: false);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<SupportTicket> loadSupportTicketDetail(String ticketId) async {
    final userId = _requireUserId();
    final trimmed = ticketId.trim();
    if (trimmed.isEmpty) {
      throw const CommunicationApiException(
        'A valid support ticket ID is required.',
        code: 'INVALID_TICKET_ID',
        statusCode: 400,
      );
    }

    try {
      final row = await _client
          .from('support_tickets')
          .select(
            'id, user_id, assigned_admin_id, subject, description, status, '
            'priority, created_at, updated_at',
          )
          .eq('id', trimmed)
          .eq('user_id', userId)
          .maybeSingle();

      if (row == null) {
        throw const CommunicationApiException(
          'Support ticket not found or belongs to another account.',
          code: 'TICKET_NOT_FOUND',
          statusCode: 404,
        );
      }

      return SupportTicket.fromJson(row);
    } on CommunicationApiException {
      rethrow;
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<SupportTicket> createSupportTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  }) async {
    final userId = _requireUserId();
    final cleanSubject = subject.trim();
    final cleanDescription = description.trim();
    if (cleanSubject.isEmpty || cleanDescription.isEmpty) {
      throw const CommunicationApiException(
        'Subject and description are both required.',
        code: 'INVALID_TICKET_INPUT',
        statusCode: 400,
      );
    }

    try {
      final inserted = await _client
          .from('support_tickets')
          .insert(<String, dynamic>{
            'user_id': userId,
            'subject': cleanSubject,
            'description': cleanDescription,
            'priority': priority.wireValue,
          })
          .select(
            'id, user_id, assigned_admin_id, subject, description, status, '
            'priority, created_at, updated_at',
          )
          .single();

      return SupportTicket.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role}) async {
    final userId = _requireUserId();
    try {
      final publishedFuture = role == UserRole.teacher
          ? _client
              .from('reviews')
              .select(
                'id, match_id, reviewer_id, reviewee_id, rating, comment, is_published, created_at',
              )
              .eq('reviewee_id', userId)
              .eq('is_published', true)
              .order('created_at', ascending: false)
          : _client
              .from('reviews')
              .select(
                'id, match_id, reviewer_id, reviewee_id, rating, comment, is_published, created_at',
              )
              .eq('is_published', true)
              .order('created_at', ascending: false);

      final mySubmittedFuture = _client
          .from('reviews')
          .select(
            'id, match_id, reviewer_id, reviewee_id, rating, comment, is_published, created_at',
          )
          .eq('reviewer_id', userId)
          .order('created_at', ascending: false);

      final matchesFuture = role == UserRole.teacher
          ? _client
              .from('matches')
              .select('id, requirement_id, parent_id, teacher_id, status')
              .eq('teacher_id', userId)
          : _client
              .from('matches')
              .select('id, requirement_id, parent_id, teacher_id, status')
              .eq('parent_id', userId);

      final results = await Future.wait<Object?>([
        publishedFuture,
        mySubmittedFuture,
        matchesFuture,
      ]);

      final matchRows = _asMapList(results[2]);
      final reqIds = matchRows
          .map((m) => (m['requirement_id'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      final reqLabels = await _loadRequirementLabels(reqIds);
      final matchLabelById = <String, String>{};
      for (final m in matchRows) {
        final id = (m['id'] as String?) ?? '';
        final reqId = (m['requirement_id'] as String?) ?? '';
        final label = reqLabels[reqId];
        if (id.isNotEmpty && label != null) {
          matchLabelById[id] = label;
        }
      }

      final published = _asMapList(results[0])
          .map(
            (r) => ReviewRecord.fromJson(
              r,
              currentUserId: userId,
              matchContextLabel: matchLabelById[r['match_id'] as String? ?? ''],
            ),
          )
          .toList(growable: false);

      final mySubmitted = _asMapList(results[1])
          .map(
            (r) => ReviewRecord.fromJson(
              r,
              currentUserId: userId,
              matchContextLabel: matchLabelById[r['match_id'] as String? ?? ''],
            ),
          )
          .toList(growable: false);

      final submittedMatchIds = mySubmitted
          .map((r) => r.matchId)
          .where((id) => id.isNotEmpty)
          .toSet();

      final teacherNames = role == UserRole.parent
          ? await _loadApprovedTeacherNames()
          : const <String, String>{};
      final unlockedParentNames = role == UserRole.teacher
          ? await _loadUnlockedParentNames(
              userId,
              matchRows.map((m) => (m['id'] as String?) ?? ''),
            )
          : const <String, String>{};

      final eligible = <EligibleReviewMatch>[];
      for (final m in matchRows) {
        final matchId = (m['id'] as String?) ?? '';
        if (matchId.isEmpty || submittedMatchIds.contains(matchId)) continue;
        final parentId = (m['parent_id'] as String?) ?? '';
        final teacherId = (m['teacher_id'] as String?) ?? '';
        final revieweeId = role == UserRole.parent ? teacherId : parentId;
        if (revieweeId.isEmpty || revieweeId == userId) continue;

        final revieweeLabel = role == UserRole.parent
            ? (teacherNames[teacherId] ?? 'Matched Tutor')
            : (unlockedParentNames[matchId] ?? 'Matched Parent');

        eligible.add(
          EligibleReviewMatch(
            matchId: matchId,
            revieweeId: revieweeId,
            revieweeLabel: revieweeLabel,
            matchStatus: (m['status'] as String?) ?? '',
            requirementLabel: matchLabelById[matchId],
          ),
        );
      }

      return ReviewsOverview(
        publishedReviews: published,
        mySubmittedReviews: mySubmitted,
        eligibleMatches: eligible,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrest(error, stackTrace);
    }
  }

  @override
  Future<ReviewRecord> submitReview({
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  }) async {
    final userId = _requireUserId();
    if (rating < 1 || rating > 5) {
      throw const CommunicationApiException(
        'Rating must be between 1 and 5.',
        code: 'INVALID_RATING',
        statusCode: 400,
      );
    }
    if (revieweeId == userId) {
      throw const CommunicationApiException(
        'You cannot submit a review for your own account.',
        code: 'SELF_REVIEW_DENIED',
        statusCode: 403,
      );
    }

    final trimmedComment = comment?.trim();
    try {
      // C-05 fail-closed pre-moderated default: is_published MUST be false.
      final inserted = await _client
          .from('reviews')
          .insert(<String, dynamic>{
            'match_id': matchId,
            'reviewer_id': userId,
            'reviewee_id': revieweeId,
            'rating': rating,
            'comment':
                trimmedComment?.isNotEmpty == true ? trimmedComment : null,
            'is_published': false,
          })
          .select(
            'id, match_id, reviewer_id, reviewee_id, rating, comment, is_published, created_at',
          )
          .single();

      return ReviewRecord.fromJson(inserted, currentUserId: userId);
    } on PostgrestException catch (error, stackTrace) {
      if (error.code == '23505') {
        throw const CommunicationApiException(
          'A review has already been submitted for this match.',
          code: 'DUPLICATE_MATCH_REVIEW',
          statusCode: 409,
        );
      }
      throw _mapPostgrest(error, stackTrace);
    }
  }

  static DateTime? _parseIsoUtc(Object? raw) {
    if (raw is String) {
      return DateTime.tryParse(raw)?.toUtc();
    }
    return null;
  }
}

/// Provides [CommunicationRepository] wired to Supabase when initialized.
final communicationRepositoryProvider =
    Provider<CommunicationRepository>((ref) {
  if (!SupabaseInitializer.isInitialized) {
    return const UninitializedCommunicationRepository();
  }
  return SupabaseCommunicationRepository(ref.watch(supabaseClientProvider));
});
