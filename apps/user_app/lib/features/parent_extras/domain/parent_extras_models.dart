import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Referral status values prepared for future approved referral backend.
enum ReferralStatus {
  /// Pending eligibility verification.
  pending('Pending'),

  /// Referral completed qualification criteria.
  successful('Successful'),

  /// Reward credited under approved program rules.
  rewarded('Rewarded');

  const ReferralStatus(this.label);

  /// Display label.
  final String label;
}

/// Read-only referral entry returned by a future approved backend.
@immutable
class ReferralEntry {
  /// Creates a [ReferralEntry].
  const ReferralEntry({
    required this.id,
    required this.inviteeLabel,
    required this.status,
    required this.createdAt,
    this.rewardLabel,
  });

  /// Record identifier.
  final String id;

  /// Privacy-safe masked display label (never raw phone numbers).
  final String inviteeLabel;

  /// Referral status.
  final ReferralStatus status;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Approved reward description, if credited.
  final String? rewardLabel;
}

/// Abstract referral repository so UI stays decoupled from pending backend.
abstract interface class ReferralRepository {
  /// Fetches authenticated user's referral history once backend is approved.
  Future<List<ReferralEntry>> fetchHistory();
}

/// Honest unconfigured implementation while referral schema & rules are pending.
class PendingReferralRepository implements ReferralRepository {
  /// Creates a [PendingReferralRepository].
  const PendingReferralRepository();

  @override
  Future<List<ReferralEntry>> fetchHistory() async => const <ReferralEntry>[];
}

/// Provider exposing the active [ReferralRepository].
final referralRepositoryProvider = Provider<ReferralRepository>(
  (ref) => const PendingReferralRepository(),
);

/// Categories supported on the App Feedback screen (distinct from tutor reviews).
enum AppFeedbackType {
  /// General app rating.
  rateApp('Rate the App'),

  /// Product suggestion.
  suggestion('Give Suggestion'),

  /// Bug or technical issue.
  issue('Report an Issue'),

  /// General experience feedback.
  experience('Share Experience');

  const AppFeedbackType(this.label);

  /// Display label.
  final String label;
}

/// Immutable draft payload for general app feedback.
@immutable
class AppFeedbackSubmission {
  /// Creates an [AppFeedbackSubmission].
  const AppFeedbackSubmission({
    required this.type,
    required this.rating,
    required this.message,
    this.name,
    this.email,
  });

  /// Feedback category.
  final AppFeedbackType type;

  /// Star rating (`1..5`).
  final int rating;

  /// Feedback message (`<= 500` chars).
  final String message;

  /// Optional display name.
  final String? name;

  /// Optional reply email.
  final String? email;
}

/// Abstract app-feedback repository (never repurposes `reviews` or `support_tickets`).
abstract interface class AppFeedbackRepository {
  /// Submits app feedback once an approved feedback endpoint exists.
  Future<void> submit(AppFeedbackSubmission submission);
}

/// Honest unavailable implementation while no `app_feedback` table exists.
class UnavailableAppFeedbackRepository implements AppFeedbackRepository {
  /// Creates an [UnavailableAppFeedbackRepository].
  const UnavailableAppFeedbackRepository();

  @override
  Future<void> submit(AppFeedbackSubmission submission) {
    throw StateError(
      'App feedback backend is not yet configured in the frozen V1.6.3 schema.',
    );
  }
}

/// Provider exposing the active [AppFeedbackRepository].
final appFeedbackRepositoryProvider = Provider<AppFeedbackRepository>(
  (ref) => const UnavailableAppFeedbackRepository(),
);

/// Typed notification preference state held in memory for the current session.
///
/// NOTE: Server-side persistence requires an approved `notification_preferences`
/// table not present in the frozen V1.6.3 30-table schema.
@immutable
class ParentNotificationPreferences {
  /// Creates [ParentNotificationPreferences].
  const ParentNotificationPreferences({
    this.masterEnabled = true,
    this.matchesEnabled = true,
    this.scheduleEnabled = true,
    this.messagesEnabled = true,
    this.paymentsEnabled = true,
    this.offersEnabled = false,
  });

  /// Global toggle for non-critical notifications.
  final bool masterEnabled;

  /// Match & tutor suggestion alerts.
  final bool matchesEnabled;

  /// Class & schedule update alerts.
  final bool scheduleEnabled;

  /// Chat message alerts.
  final bool messagesEnabled;

  /// Payment & transaction alerts.
  final bool paymentsEnabled;

  /// Offers & platform announcements.
  final bool offersEnabled;

  /// Returns a copy with updated fields.
  ParentNotificationPreferences copyWith({
    bool? masterEnabled,
    bool? matchesEnabled,
    bool? scheduleEnabled,
    bool? messagesEnabled,
    bool? paymentsEnabled,
    bool? offersEnabled,
  }) {
    return ParentNotificationPreferences(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      matchesEnabled: matchesEnabled ?? this.matchesEnabled,
      scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
      messagesEnabled: messagesEnabled ?? this.messagesEnabled,
      paymentsEnabled: paymentsEnabled ?? this.paymentsEnabled,
      offersEnabled: offersEnabled ?? this.offersEnabled,
    );
  }
}

/// Session-scoped notifier for [ParentNotificationPreferences].
class ParentNotificationPreferencesNotifier
    extends StateNotifier<ParentNotificationPreferences> {
  /// Creates a [ParentNotificationPreferencesNotifier].
  ParentNotificationPreferencesNotifier()
      : super(const ParentNotificationPreferences());

  /// Replaces the current preference snapshot.
  void save(ParentNotificationPreferences next) {
    state = next;
  }
}

/// Provider exposing session-scoped Parent notification preferences.
final parentNotificationPreferencesProvider = StateNotifierProvider<
    ParentNotificationPreferencesNotifier, ParentNotificationPreferences>(
  (ref) => ParentNotificationPreferencesNotifier(),
);

/// Supported UI language option.
enum SupportedAppLanguage {
  /// Fully supported English UI.
  english('en', 'English', 'English', true),

  /// Hindi localization planned — not yet translated across screens.
  hindi('hi', 'Hindi', 'हिन्दी', false);

  const SupportedAppLanguage(
    this.code,
    this.englishLabel,
    this.nativeLabel,
    this.isAvailable,
  );

  /// BCP-47 language code.
  final String code;

  /// English name.
  final String englishLabel;

  /// Native script label.
  final String nativeLabel;

  /// Whether full translations exist in the current build.
  final bool isAvailable;
}

/// Session-scoped active UI language (defaults to English).
final selectedAppLanguageProvider = StateProvider<SupportedAppLanguage>(
  (ref) => SupportedAppLanguage.english,
);
