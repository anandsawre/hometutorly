import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Phase 3J Help & Support hub matching Reference Image 35.
///
/// Strictly avoids inventing support phone numbers, email addresses, hours, or
/// SLA guarantees. Reuses the existing Phase 3E `SupportTicketsScreen`
/// (`/parent/support`) for authenticated ticket submission and tracking.
class ParentHelpSupportScreen extends StatelessWidget {
  /// Creates a [ParentHelpSupportScreen].
  const ParentHelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Help & Support',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Help & Support',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Get help with your requirements, matches, and account.',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Honest contact channels banner (no fake phone/email/hours).
          const AppStatusBanner(
            title: 'In-App Support Tickets Active',
            message:
                'Phone support, email addresses, and live support hours are not configured in this Development build. Please raise an authenticated support ticket for tracked assistance.',
          ),
          const SizedBox(height: AppSpacing.md),

          // Quick actions row matching Ref 35.
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => context.push(UserRoutePaths.parentSupport),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  icon:
                      const Icon(Icons.confirmation_number_outlined, size: 18),
                  label: const Text('My Support Tickets'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go(UserRoutePaths.parentMessages),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  label: const Text('Messages'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Accurate Home Tutorly FAQ (aligned with frozen V1.6.3 rules).
          const AppCard(
            title: 'Quick Help / FAQ',
            subtitle: 'Accurate answers aligned with Home Tutorly rules',
            child: Column(
              children: [
                _FaqTile(
                  question: 'Is Parent or Teacher registration free?',
                  answer:
                      'Yes. Both Parent registration and Teacher registration are completely free. Parents can also post tuition requirements without any registration fee.',
                ),
                Divider(),
                _FaqTile(
                  question: 'How does contact privacy work?',
                  answer:
                      'Private phone numbers and emails are never exposed during discovery or public profile browsing. Contact details stay protected until an authorized match contact unlock is completed.',
                ),
                Divider(),
                _FaqTile(
                  question: 'Can I attach files to support tickets?',
                  answer:
                      'Support ticket file attachments are currently deferred pending Storage bucket policy verification. Please include all relevant details in the ticket description.',
                ),
                Divider(),
                _FaqTile(
                  question: 'Why are submitted reviews marked pending?',
                  answer:
                      'All submitted reviews require moderation before becoming publicly visible under rule C-05.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
      title: Text(
        question,
        style: AppTypography.labelLarge.copyWith(
          color: AppColors.navy,
          fontWeight: FontWeight.w700,
        ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            answer,
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF475569),
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
