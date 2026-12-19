import 'package:flutter/foundation.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

/// Delivery & read state for messages inside a conversation thread.
enum MessageDeliveryState {
  /// Optimistic local message awaiting `public.messages` insert acknowledgment.
  sending,

  /// Persisted in `public.messages`.
  sent,

  /// Co-participant `conversation_participants.last_read_at` covers this message.
  read,

  /// Send failed before server persistence; eligible for retry or discard.
  failed,
}

/// Filter options on the Notification Feed screen.
enum NotificationFeedFilter {
  /// Show all visible notifications.
  all('All'),

  /// Show notifications with `read_at == null`.
  unread('Unread'),

  /// Show notifications with `read_at != null`.
  read('Read');

  const NotificationFeedFilter(this.label);

  /// Chip display label.
  final String label;
}

/// Ticket lifecycle matching PostgreSQL `public.ticket_status`.
enum SupportTicketStatus {
  /// Newly created ticket awaiting admin triage.
  open('open'),

  /// Ticket actively handled by support staff.
  inProgress('in_progress'),

  /// Waiting on additional user context.
  waitingOnUser('waiting_on_user'),

  /// Issue resolved pending closure.
  resolved('resolved'),

  /// Ticket closed.
  closed('closed');

  const SupportTicketStatus(this.wireValue);

  /// PostgreSQL enum wire string.
  final String wireValue;

  /// Parses wire value from `support_tickets.status`.
  static SupportTicketStatus parse(String? raw) {
    return switch (raw?.trim()) {
      'open' => SupportTicketStatus.open,
      'in_progress' => SupportTicketStatus.inProgress,
      'waiting_on_user' => SupportTicketStatus.waitingOnUser,
      'resolved' => SupportTicketStatus.resolved,
      'closed' => SupportTicketStatus.closed,
      _ => SupportTicketStatus.open,
    };
  }

  /// User-facing status badge text.
  String get displayLabel {
    return switch (this) {
      SupportTicketStatus.open => 'Open',
      SupportTicketStatus.inProgress => 'In Progress',
      SupportTicketStatus.waitingOnUser => 'Waiting on You',
      SupportTicketStatus.resolved => 'Resolved',
      SupportTicketStatus.closed => 'Closed',
    };
  }
}

/// Client-selectable priority values for `support_tickets.priority`.
enum SupportTicketPriority {
  /// Low urgency inquiry.
  low('low', 'Low'),

  /// Default ticket priority (`public.support_tickets` default: `'normal'`).
  normal('normal', 'Normal'),

  /// Time-sensitive support request.
  high('high', 'High'),

  /// Critical payment/safety escalation.
  urgent('urgent', 'Urgent');

  const SupportTicketPriority(this.wireValue, this.displayLabel);

  /// Stored database value.
  final String wireValue;

  /// UI chip/label text.
  final String displayLabel;

  /// Parses wire priority value cleanly.
  static SupportTicketPriority parse(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'low' => SupportTicketPriority.low,
      'high' => SupportTicketPriority.high,
      'urgent' => SupportTicketPriority.urgent,
      _ => SupportTicketPriority.normal,
    };
  }
}

/// Summary of one `public.conversations` row enriched strictly with
/// privacy-safe match context and participant read cursors.
@immutable
class ConversationSummary {
  /// Creates a [ConversationSummary].
  const ConversationSummary({
    required this.id,
    required this.participantLabel,
    required this.createdAt,
    this.matchId,
    this.matchStatus,
    this.requirementLabel,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.lastMessageSenderId,
    this.currentUserLastReadAt,
    this.otherParticipantLastReadAt,
    this.currentUserId,
  });

  /// PostgreSQL `conversations.id` UUID.
  final String id;

  /// Optional linked `matches.id` UUID.
  final String? matchId;

  /// Privacy-safe display label (never exposes unauthorized phone/email/address).
  final String participantLabel;

  /// Linked match status when `matchId != null`.
  final String? matchStatus;

  /// Non-PII tuition scope label (e.g. `Grade 10 · CBSE`).
  final String? requirementLabel;

  /// Conversation creation timestamp (UTC).
  final DateTime createdAt;

  /// Latest message timestamp (UTC), if any message exists.
  final DateTime? lastMessageAt;

  /// Latest message body preview, when visible.
  final String? lastMessagePreview;

  /// Sender UUID of the latest message.
  final String? lastMessageSenderId;

  /// Authenticated user's `conversation_participants.last_read_at`.
  final DateTime? currentUserLastReadAt;

  /// Authenticated user's profile UUID for incoming vs outgoing unread detection.
  final String? currentUserId;

  /// Co-participant's `conversation_participants.last_read_at` for read receipts.
  final DateTime? otherParticipantLastReadAt;

  /// Whether this conversation has unread incoming activity.
  bool get hasUnread {
    if (lastMessageAt == null) return false;
    if (currentUserId != null && lastMessageSenderId == currentUserId) {
      return false;
    }
    if (currentUserLastReadAt == null) return true;
    return lastMessageAt!.isAfter(currentUserLastReadAt!);
  }
}

/// Immutable chat message aligned with `public.messages` plus local optimistic
/// send states (`sending`, `failed`).
@immutable
class ChatMessage {
  /// Creates a [ChatMessage].
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.deliveryState = MessageDeliveryState.sent,
    this.errorMessage,
  });

  /// Parses a row from `public.messages`.
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] as String?) ?? '',
      conversationId: (json['conversation_id'] as String?) ?? '',
      senderId: (json['sender_id'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      createdAt: _parseUtc(json['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// PostgreSQL `messages.id` or temporary local client key during send.
  final String id;

  /// Parent `conversations.id` UUID.
  final String conversationId;

  /// Sender `profiles.id` UUID.
  final String senderId;

  /// Non-empty trimmed message body.
  final String body;

  /// Message timestamp (UTC).
  final DateTime createdAt;

  /// Local delivery state (`sending` / `sent` / `read` / `failed`).
  final MessageDeliveryState deliveryState;

  /// Optional failure description when [deliveryState] is `failed`.
  final String? errorMessage;

  /// Computes authoritative UI delivery state combining local optimistic state
  /// and co-participant `last_read_at` cursor.
  MessageDeliveryState resolveDisplayState({
    required String currentUserId,
    DateTime? otherParticipantLastReadAt,
  }) {
    if (deliveryState == MessageDeliveryState.sending ||
        deliveryState == MessageDeliveryState.failed) {
      return deliveryState;
    }
    if (senderId == currentUserId &&
        otherParticipantLastReadAt != null &&
        !otherParticipantLastReadAt.isBefore(createdAt)) {
      return MessageDeliveryState.read;
    }
    return MessageDeliveryState.sent;
  }
}

/// Complete hydrated conversation detail bundle.
@immutable
class ConversationDetail {
  /// Creates a [ConversationDetail].
  const ConversationDetail({
    required this.summary,
    required this.currentUserId,
    required this.messages,
  });

  /// Summary header and participant read cursors.
  final ConversationSummary summary;

  /// Authenticated viewer UUID.
  final String currentUserId;

  /// Chronological chat history (oldest to newest).
  final List<ChatMessage> messages;
}

/// Notification entry aligned with `public.notifications`.
@immutable
class PlatformNotificationItem {
  /// Creates a [PlatformNotificationItem].
  const PlatformNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.data = const <String, dynamic>{},
    this.readAt,
    this.createdAt,
  });

  /// Parses a PostgreSQL `public.notifications` row.
  factory PlatformNotificationItem.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final parsedData = rawData is Map<String, dynamic>
        ? rawData
        : rawData is Map<Object?, Object?>
            ? rawData.map((k, v) => MapEntry(k.toString(), v))
            : const <String, dynamic>{};

    return PlatformNotificationItem(
      id: (json['id'] as String?) ?? '',
      type: (json['type'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      data: parsedData,
      readAt: _parseUtc(json['read_at']),
      createdAt: _parseUtc(json['created_at']),
    );
  }

  /// Notification UUID.
  final String id;

  /// Notification event category.
  final String type;

  /// Notification headline.
  final String title;

  /// Notification message body.
  final String body;

  /// Structured JSON payload (`notifications.data`).
  final Map<String, dynamic> data;

  /// Timestamp when marked read (`null` when unread).
  final DateTime? readAt;

  /// Notification creation timestamp (UTC).
  final DateTime? createdAt;

  /// Whether notification has not yet been marked read.
  bool get isUnread => readAt == null;

  /// Returns an updated copy with modified `readAt`.
  PlatformNotificationItem copyWith({
    DateTime? readAt,
    bool clearReadAt = false,
  }) {
    return PlatformNotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      data: data,
      readAt: clearReadAt ? null : (readAt ?? this.readAt),
      createdAt: createdAt,
    );
  }
}

/// Support ticket aligned with `public.support_tickets`.
@immutable
class SupportTicket {
  /// Creates a [SupportTicket].
  const SupportTicket({
    required this.id,
    required this.userId,
    required this.subject,
    required this.description,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.updatedAt,
    this.assignedAdminId,
  });

  /// Parses a PostgreSQL `public.support_tickets` row.
  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    final createdAt = _parseUtc(json['created_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return SupportTicket(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      assignedAdminId: json['assigned_admin_id'] as String?,
      subject: (json['subject'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      status: SupportTicketStatus.parse(json['status'] as String?),
      priority: SupportTicketPriority.parse(json['priority'] as String?),
      createdAt: createdAt,
      updatedAt: _parseUtc(json['updated_at']) ?? createdAt,
    );
  }

  /// Ticket UUID.
  final String id;

  /// Owning user UUID (`support_tickets.user_id`).
  final String userId;

  /// Optional support admin UUID (never joins private admin PII on client).
  final String? assignedAdminId;

  /// Ticket summary subject.
  final String subject;

  /// Full issue details.
  final String description;

  /// Authoritative server-managed ticket lifecycle status.
  final SupportTicketStatus status;

  /// Reported priority (`low`, `normal`, `high`, `urgent`).
  final SupportTicketPriority priority;

  /// Creation timestamp (UTC).
  final DateTime createdAt;

  /// Last modification timestamp (UTC).
  final DateTime updatedAt;

  /// Whether a support coordinator has been assigned.
  bool get isAssigned =>
      assignedAdminId != null && assignedAdminId!.trim().isNotEmpty;
}

/// Review entry aligned with `public.reviews` and `C-05` pre-moderation rules.
@immutable
class ReviewRecord {
  /// Creates a [ReviewRecord].
  const ReviewRecord({
    required this.id,
    required this.matchId,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.isPublished,
    required this.createdAt,
    this.comment,
    this.matchContextLabel,
    this.isSubmittedByCurrentUser = false,
  });

  /// Parses a PostgreSQL `public.reviews` row.
  factory ReviewRecord.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
    String? matchContextLabel,
  }) {
    final reviewerId = (json['reviewer_id'] as String?) ?? '';
    final rawRating = json['rating'];
    final rating = rawRating is int
        ? rawRating
        : rawRating is num
            ? rawRating.toInt()
            : int.tryParse(rawRating?.toString() ?? '') ?? 5;

    return ReviewRecord(
      id: (json['id'] as String?) ?? '',
      matchId: (json['match_id'] as String?) ?? '',
      reviewerId: reviewerId,
      revieweeId: (json['reviewee_id'] as String?) ?? '',
      rating: rating.clamp(1, 5),
      comment: json['comment'] as String?,
      isPublished: json['is_published'] == true,
      createdAt: _parseUtc(json['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      matchContextLabel: matchContextLabel,
      isSubmittedByCurrentUser:
          currentUserId != null && reviewerId == currentUserId,
    );
  }

  /// Review UUID.
  final String id;

  /// Unique linked `matches.id` UUID.
  final String matchId;

  /// Reviewer `profiles.id` UUID.
  final String reviewerId;

  /// Reviewee `profiles.id` UUID.
  final String revieweeId;

  /// Integer star rating (`1..5`).
  final int rating;

  /// Optional review narrative.
  final String? comment;

  /// Moderation state (`false` fail-closed default until `reviews.moderate`).
  final bool isPublished;

  /// Creation timestamp (UTC).
  final DateTime createdAt;

  /// Safe tuition context label if associated match is visible under RLS.
  final String? matchContextLabel;

  /// True when the signed-in user authored this review.
  final bool isSubmittedByCurrentUser;
}

/// Owned match eligible to receive a single review (`reviews.match_id UNIQUE`).
@immutable
class EligibleReviewMatch {
  /// Creates an [EligibleReviewMatch].
  const EligibleReviewMatch({
    required this.matchId,
    required this.revieweeId,
    required this.revieweeLabel,
    required this.matchStatus,
    this.requirementLabel,
  });

  /// Target `matches.id` UUID.
  final String matchId;

  /// Counterparty `profiles.id` UUID (`parent_id` or `teacher_id`).
  final String revieweeId;

  /// Privacy-safe counterparty display label.
  final String revieweeLabel;

  /// Current `matches.status` string.
  final String matchStatus;

  /// Non-PII grade/board context when visible under RLS.
  final String? requirementLabel;
}

/// Aggregated Reviews & Moderation-State snapshot respecting RLS `reviews_select_policy`.
@immutable
class ReviewsOverview {
  /// Creates a [ReviewsOverview].
  const ReviewsOverview({
    required this.publishedReviews,
    required this.mySubmittedReviews,
    required this.eligibleMatches,
  });

  /// Moderator-published reviews visible to the signed-in user (`is_published = true`).
  final List<ReviewRecord> publishedReviews;

  /// Reviews authored by `auth.uid()` (including `is_published = false` pending moderation).
  final List<ReviewRecord> mySubmittedReviews;

  /// Owned matches without a review row yet.
  final List<EligibleReviewMatch> eligibleMatches;

  /// Average rating across [publishedReviews], or `null` when none exist.
  double? get averagePublishedRating {
    if (publishedReviews.isEmpty) return null;
    final total = publishedReviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / publishedReviews.length;
  }
}

/// Typed exception for Communication, Notifications, Support & Reviews errors.
class CommunicationApiException extends AppException {
  /// Creates a [CommunicationApiException].
  const CommunicationApiException(
    super.message, {
    required this.code,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable error code.
  final String code;

  /// Optional HTTP status code.
  final int? statusCode;
}

DateTime? _parseUtc(Object? raw) {
  if (raw is String) {
    return DateTime.tryParse(raw)?.toUtc();
  }
  return null;
}

/// Concise human timestamp formatter shared across Milestone 3E views.
String formatCommunicationTimestamp(DateTime timestamp) {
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
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}, $hour:$minute';
}
