import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';
import 'support_tickets_screen.dart';

/// Detailed view of a single user-owned `public.support_tickets` row.
class SupportTicketDetailScreen extends ConsumerWidget {
  /// Creates a [SupportTicketDetailScreen].
  const SupportTicketDetailScreen({
    required this.ticketId,
    required this.role,
    super.key,
  });

  /// Target `support_tickets.id` UUID.
  final String ticketId;

  /// Active viewer role.
  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketAsync = ref.watch(supportTicketDetailProvider(ticketId));
    final isParent = role == UserRole.parent;
    final listRoute =
        isParent ? UserRoutePaths.parentSupport : UserRoutePaths.teacherSupport;

    return UserShellScaffold(
      title: 'Support Ticket',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: isParent
          ? UserRoutePaths.parentProfile
          : UserRoutePaths.teacherProfile,
      onRefresh: () async {
        ref.invalidate(supportTicketDetailProvider(ticketId));
        await ref.read(supportTicketDetailProvider(ticketId).future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'All Tickets',
                icon: Icons.arrow_back_outlined,
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go(listRoute),
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: () =>
                    ref.invalidate(supportTicketDetailProvider(ticketId)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ticketAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: AppLoader(message: 'Loading support ticket...'),
            ),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Support Unavailable',
                  subtitle: 'Connect Supabase to view ticket details',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Ticket Not Available',
                message: error is CommunicationApiException
                    ? error.message
                    : 'Unable to load this support ticket right now.',
                retryLabel: 'Back to Support',
                onRetry: () => context.go(listRoute),
              );
            },
            data: (ticket) => _TicketDetailBody(ticket: ticket),
          ),
        ],
      ),
    );
  }
}

class _TicketDetailBody extends StatelessWidget {
  const _TicketDetailBody({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          elevated: true,
          title: ticket.subject,
          subtitle: 'Ticket ID: ${ticket.id}',
          trailing: AppBadge(
            label: ticket.status.displayLabel,
            variant: ticketStatusVariant(ticket.status),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppBadge(label: 'Priority: ${ticket.priority.displayLabel}'),
                  AppBadge(
                    label: ticket.isAssigned
                        ? 'Support Coordinator Assigned'
                        : 'Awaiting Assignment',
                    variant: ticket.isAssigned
                        ? AppBadgeVariant.success
                        : AppBadgeVariant.info,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Description',
                style: AppTypography.labelMedium.copyWith(
                  color: themeExt.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                ticket.description,
                style: AppTypography.bodyMedium.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
              const Divider(height: AppSpacing.xl),
              _TicketMetaRow(
                label: 'Created At',
                value: formatCommunicationTimestamp(ticket.createdAt),
              ),
              _TicketMetaRow(
                label: 'Last Updated',
                value: formatCommunicationTimestamp(ticket.updatedAt),
              ),
              const SizedBox(height: AppSpacing.md),
              const AppStatusBanner(
                title: 'Support Workflow Status',
                message:
                    'Ticket status transitions and resolution are handled exclusively by Home Tutorly Support coordinators (`support.manage`).',
                icon: Icons.admin_panel_settings_outlined,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TicketMetaRow extends StatelessWidget {
  const _TicketMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
