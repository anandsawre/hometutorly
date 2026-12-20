import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Manages Teacher weekly teaching windows (`public.teacher_availability`) and
/// displays the configured base city and travel radius.
class TeacherAvailabilityScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherAvailabilityScreen].
  const TeacherAvailabilityScreen({super.key});

  @override
  ConsumerState<TeacherAvailabilityScreen> createState() =>
      _TeacherAvailabilityScreenState();
}

class _TeacherAvailabilityScreenState
    extends ConsumerState<TeacherAvailabilityScreen> {
  static const List<String> _timeChoices = <String>[
    '06:00',
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '12:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
  ];

  int _dayOfWeek = 1;
  String _startTime = '16:00';
  String _endTime = '19:00';
  bool _isBusy = false;
  String? _errorMessage;
  String? _statusMessage;

  Future<void> _addSlot() async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addAvailabilitySlot(
            TeacherAvailabilityInput(
              dayOfWeek: _dayOfWeek,
              startTime: _startTime,
              endTime: _endTime,
            ),
          );
      if (mounted) {
        setState(() => _statusMessage = 'Weekly availability slot added.');
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _deleteSlot(String id) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref
          .read(teacherActionsControllerProvider)
          .deleteAvailabilitySlot(id);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullAsync = ref.watch(teacherFullProfileProvider);

    return UserShellScaffold(
      title: 'Service Area & Availability',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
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
                    : context.go(UserRoutePaths.teacherProfile),
              ),
              SecondaryButton(
                label: 'Edit City & Radius',
                icon: Icons.location_on_outlined,
                onPressed: () =>
                    context.push(UserRoutePaths.teacherProfileEdit),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Availability',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not load your schedule slots.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppHeroBanner(
                  eyebrow: 'Teaching Schedule',
                  title: 'Service Area Summary',
                  subtitle:
                      'Base city and travel radius configured in your Teacher Profile.',
                  leading: const AppAvatar(
                    label: 'Service Area',
                    size: 52,
                    icon: Icons.location_on_rounded,
                  ),
                  footer: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      AppBadge(
                        label:
                            'Base City: ${full.profile.baseCity?.trim().isNotEmpty == true ? full.profile.baseCity : 'Not set'}',
                        variant: AppBadgeVariant.info,
                      ),
                      AppBadge(
                        label: 'Radius: ${full.profile.serviceRadiusKm} km',
                        variant: AppBadgeVariant.success,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  title: 'Add Weekly Teaching Window',
                  subtitle: 'End time must be strictly after start time',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_statusMessage != null) ...[
                        AppStatusBanner(
                          variant: AppBadgeVariant.success,
                          message: _statusMessage!,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (_errorMessage != null) ...[
                        AppStatusBanner(
                          variant: AppBadgeVariant.error,
                          message: _errorMessage!,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (var d = 0; d < 7; d++)
                            ChoiceChip(
                              label:
                                  Text(teacherWeekdayLabel(d).substring(0, 3)),
                              selected: _dayOfWeek == d,
                              onSelected: _isBusy
                                  ? null
                                  : (_) => setState(() => _dayOfWeek = d),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdown<String>(
                        label: 'Start Time',
                        value: _startTime,
                        items: [
                          for (final t in _timeChoices)
                            DropdownMenuItem(value: t, child: Text(t)),
                        ],
                        onChanged: _isBusy
                            ? null
                            : (v) {
                                if (v != null) setState(() => _startTime = v);
                              },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdown<String>(
                        label: 'End Time',
                        value: _endTime,
                        items: [
                          for (final t in _timeChoices)
                            DropdownMenuItem(value: t, child: Text(t)),
                        ],
                        onChanged: _isBusy
                            ? null
                            : (v) {
                                if (v != null) setState(() => _endTime = v);
                              },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: 'Add Time Slot',
                        icon: Icons.schedule_outlined,
                        isLoading: _isBusy,
                        onPressed: _addSlot,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  title: 'Weekly Slots (${full.availability.length})',
                  child: full.availability.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.calendar_today_outlined,
                          title: 'No Availability Slots',
                          message:
                              'Add preferred weekly teaching time windows above.',
                        )
                      : Column(
                          children: [
                            for (final slot in full.availability) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerLowest,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: context.appTheme.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF0F5),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.schedule_rounded,
                                        color: AppColors.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            slot.dayLabel,
                                            style: AppTypography.titleSmall
                                                .copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${slot.startTime} – ${slot.endTime}',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                              color: context
                                                  .appTheme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove slot',
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: _isBusy
                                          ? null
                                          : () => _deleteSlot(slot.id),
                                    ),
                                  ],
                                ),
                              ),
                              if (slot != full.availability.last)
                                const SizedBox(height: AppSpacing.sm),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
