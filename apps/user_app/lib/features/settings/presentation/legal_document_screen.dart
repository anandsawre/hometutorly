import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Legal document categories available inside Parent & Teacher Settings.
enum LegalDocumentType {
  /// Platform privacy & data protection policy.
  privacyPolicy,

  /// Platform terms of service & payment/moderation rules.
  termsOfService,
}

/// Renders structured, platform-accurate Privacy Policy or Terms of Service
/// screens aligned with Home Tutorly V1.6.3 security & privacy rules.
class LegalDocumentScreen extends StatelessWidget {
  /// Creates a [LegalDocumentScreen].
  const LegalDocumentScreen({
    required this.type,
    required this.role,
    super.key,
  });

  /// Which legal notice to display.
  final LegalDocumentType type;

  /// Active viewer role context.
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final isParent = role == UserRole.parent;
    final isPrivacy = type == LegalDocumentType.privacyPolicy;
    final themeExt = context.appTheme;

    final title = isPrivacy ? 'Privacy Policy' : 'Terms of Service';
    final subtitle = isPrivacy
        ? 'How Home Tutorly protects Parent, Student, and Teacher data'
        : 'Platform usage, verification, contact unlock, and review rules';

    final sections = isPrivacy ? _privacySections : _termsSections;
    final fallbackRoute = isParent
        ? UserRoutePaths.parentSettings
        : UserRoutePaths.teacherSettings;

    return UserShellScaffold(
      title: title,
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: isParent
          ? UserRoutePaths.parentProfile
          : UserRoutePaths.teacherProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Settings',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(fallbackRoute),
              ),
              AppOutlinedButton(
                label:
                    isPrivacy ? 'View Terms of Service' : 'View Privacy Policy',
                icon: Icons.swap_horiz_outlined,
                onPressed: () => context.push(
                  isPrivacy
                      ? (isParent
                          ? UserRoutePaths.parentTerms
                          : UserRoutePaths.teacherTerms)
                      : (isParent
                          ? UserRoutePaths.parentPrivacy
                          : UserRoutePaths.teacherPrivacy),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            elevated: true,
            title: title,
            subtitle: subtitle,
            trailing: const AppBadge(
              label: 'V1.6.3 Aligned',
              variant: AppBadgeVariant.info,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final section in sections) ...[
                  Text(
                    section.heading,
                    style: AppTypography.titleSmall.copyWith(
                      color: themeExt.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    section.body,
                    style: AppTypography.bodyMedium.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  if (section != sections.last)
                    const Divider(height: AppSpacing.xl),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const List<({String heading, String body})> _privacySections = [
  (
    heading: '1. Parent & Contact Information Protection',
    body:
        'Parent phone numbers, residential street details, and exact coordinates are isolated by PostgreSQL Row Level Security. Tutors browsing open requirements or assigned matches only see masked contact status until an authorized server-verified payment capture creates a teacher unlock record.',
  ),
  (
    heading: '2. Role Isolation & Least-Privilege Access',
    body:
        'Conversations, messages, support tickets, notifications, and profile records are strictly scoped to authenticated owners or explicit conversation participants. Dual-role accounts isolate Parent and Teacher views separately.',
  ),
  (
    heading: '3. Private Verification Documents & Storage',
    body:
        'Profile avatars, teacher identity documents, qualification certificates, and support attachments are stored in private buckets (`profile-avatars`, `teacher-documents`, `qualification-certificates`, `support-attachments`) accessible strictly through owner-scoped policies and authorized short-lived signed URLs.',
  ),
  (
    heading: '4. Payment & Webhook Data Safety',
    body:
        'Razorpay payment secrets remain strictly server-side inside Edge Functions. Clients never calculate authoritative prices or store secret gateway credentials.',
  ),
];

const List<({String heading, String body})> _termsSections = [
  (
    heading: '1. Account Eligibility & Verification',
    body:
        'Teachers must maintain active verification approval (`verification_status = approved`) to access contact unlocks. Admin approval is required prior to publishing verification credentials or overwriting approved documents.',
  ),
  (
    heading: '2. Match Workflows & Contact Unlock Fees (C-02)',
    body:
        'Match workflow transitions and server-authoritative unlock pricing are enforced server-side. Pending business rule decisions (`C-02`) keep unauthorized client match status mutations fail-closed until formally approved.',
  ),
  (
    heading: '3. Payments, Receipts & Refunds (C-01)',
    body:
        'Contact unlock fulfillment and official PDF receipts are issued strictly after backend Razorpay verification or webhook capture confirmation. Self-service refund initiation remains disabled fail-closed while refund eligibility policy (`C-01`) awaits approval.',
  ),
  (
    heading: '4. Pre-Moderated Reviews (C-05) & Support',
    body:
        'Each match permits at most one review (`match_id` unique). Reviews submit unpublished by default (`is_published = false`) pending moderator review (`reviews.moderate`). Support disputes and inquiries may be filed through Help & Support tickets.',
  ),
];
