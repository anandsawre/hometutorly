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

/// Shared Parent & Teacher Support Tickets list + ticket creation screen
/// (`/parent/support`, `/teacher/support`).
class SupportTicketsScreen extends ConsumerStatefulWidget {
  /// Creates a [SupportTicketsScreen].
  const SupportTicketsScreen({
    required this.role,
    super.key,
  });

  /// Active viewer role (`UserRole.parent` or `UserRole.teacher`).
  final UserRole role;

  @override
  ConsumerState<SupportTicketsScreen> createState() =>
      _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends ConsumerState<SupportTicketsScreen> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  SupportTicketPriority _priority = SupportTicketPriority.normal;
  SupportTicketStatus? _statusFilter;
  bool _showComposer = false;
  bool _isSubmitting = false;
  String? _formError;
  String? _formSuccess;

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    final subject = _subjectController.text.trim();
    final description = _descriptionController.text.trim();
    if (subject.isEmpty || description.isEmpty) {
      setState(() {
        _formError = 'Subject and description are both required.';
        _formSuccess = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _formError = null;
      _formSuccess = null;
    });

    try {
      await ref.read(supportTicketActionsProvider).createTicket(
            subject: subject,
            description: description,
            priority: _priority,
          );
      if (!mounted) return;
      _subjectController.clear();
      _descriptionController.clear();
      setState(() {
        _isSubmitting = false;
        _showComposer = false;
        _priority = SupportTicketPriority.normal;
        _formSuccess = 'Support ticket submitted cleanly.';
      });
    } on CommunicationApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _formError = error.message;
      });
    } on ConfigurationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _formError = error.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _formError = 'Unable to submit support ticket right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(supportTicketsProvider);
    final isParent = widget.role == UserRole.parent;
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Help & Support',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: isParent
          ? UserRoutePaths.parentProfile
          : UserRoutePaths.teacherProfile,
      onRefresh: () async {
        ref.invalidate(supportTicketsProvider);
        await ref.read(supportTicketsProvider.future);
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
                label: 'Back to Profile',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(
                        isParent
                            ? UserRoutePaths.parentProfile
                            : UserRoutePaths.teacherProfile,
                      ),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  PrimaryButton(
                    label: _showComposer ? 'Close Form' : 'New Ticket',
                    icon: _showComposer
                        ? Icons.close_outlined
                        : Icons.add_circle_outline,
                    onPressed: () => setState(() {
                      _showComposer = !_showComposer;
                      _formError = null;
                    }),
                  ),
                  AppOutlinedButton(
                    label: 'Refresh',
                    icon: Icons.refresh_outlined,
                    onPressed: () => ref.invalidate(supportTicketsProvider),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_formSuccess != null) ...[
            AppStatusBanner(
              message: _formSuccess!,
              variant: AppBadgeVariant.success,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_showComposer) ...[
            AppCard(
              elevated: true,
              title: 'Create Support Ticket',
              subtitle:
                  'Tickets are created as Open and reviewed by Home Tutorly Support (support.manage)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_formError != null) ...[
                    AppStatusBanner(
                      message: _formError!,
                      variant: AppBadgeVariant.error,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppTextField(
                    controller: _subjectController,
                    label: 'Subject',
                    hintText: 'Brief summary of your issue',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Priority',
                    style: AppTypography.labelMedium.copyWith(
                      color: themeExt.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final option in SupportTicketPriority.values)
                        ChoiceChip(
                          label: Text(option.displayLabel),
                          selected: _priority == option,
                          onSelected: (_) => setState(() => _priority = option),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _descriptionController,
                    label: 'Description',
                    hintText:
                        'Describe what happened (avoid sharing sensitive OTPs/passwords)',
                    maxLines: 4,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Submit Ticket',
                    icon: Icons.send_outlined,
                    isExpanded: true,
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _submitTicket,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          AppHeroBanner(
            eyebrow: 'Help Center',
            title: 'My Support Tickets',
            subtitle:
                'Filter by lifecycle status or open a new support request',
            accentColor: AppColors.secondary,
            leading: AppAvatar(
              label: 'HS',
              icon: Icons.support_agent_outlined,
              size: 46,
              backgroundColor: themeExt.infoSurface,
              foregroundColor: AppColors.secondary,
            ),
            footer: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                for (final status in SupportTicketStatus.values)
                  ChoiceChip(
                    label: Text(status.displayLabel),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ticketsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Support Service Unavailable',
                  subtitle: 'Connect Supabase to view your support tickets',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Tickets',
                message: error is CommunicationApiException
                    ? error.message
                    : 'Could not load your support tickets right now.',
                onRetry: () => ref.invalidate(supportTicketsProvider),
              );
            },
            data: (tickets) {
              final filtered = _statusFilter == null
                  ? tickets
                  : tickets
                      .where((t) => t.status == _statusFilter)
                      .toList(growable: false);

              if (filtered.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.support_agent_outlined,
                    title: tickets.isEmpty
                        ? 'No Support Tickets Yet'
                        : 'No Matching Tickets',
                    message: tickets.isEmpty
                        ? 'Need help with onboarding, matches, or a payment? Create a support ticket above.'
                        : 'No tickets currently match that status filter.',
                    actionLabel: tickets.isEmpty && !_showComposer
                        ? 'Create Support Ticket'
                        : null,
                    onAction: tickets.isEmpty && !_showComposer
                        ? () => setState(() => _showComposer = true)
                        : null,
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final ticket in filtered) ...[
                    AppCard(
                      onTap: () => context.push(
                        isParent
                            ? UserRoutePaths.parentSupportDetailPath(ticket.id)
                            : UserRoutePaths.teacherSupportDetailPath(
                                ticket.id,
                              ),
                      ),
                      title: ticket.subject,
                      subtitle:
                          'Priority: ${ticket.priority.displayLabel} · Updated ${formatCommunicationTimestamp(ticket.updatedAt)}',
                      trailing: AppBadge(
                        label: ticket.status.displayLabel,
                        variant: ticketStatusVariant(ticket.status),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            ticket.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(
                              color: themeExt.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            ticket.isAssigned
                                ? 'Assigned to Support Coordinator'
                                : 'Awaiting Support Team Assignment',
                            style: AppTypography.bodySmall.copyWith(
                              color: themeExt.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ticket != filtered.last)
                      const SizedBox(height: AppSpacing.md),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Maps [SupportTicketStatus] to semantic badge variant.
AppBadgeVariant ticketStatusVariant(SupportTicketStatus status) {
  return switch (status) {
    SupportTicketStatus.open => AppBadgeVariant.info,
    SupportTicketStatus.inProgress => AppBadgeVariant.brand,
    SupportTicketStatus.waitingOnUser => AppBadgeVariant.warning,
    SupportTicketStatus.resolved ||
    SupportTicketStatus.closed =>
      AppBadgeVariant.success,
  };
}
