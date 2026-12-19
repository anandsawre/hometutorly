import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Manages Teacher experience records stored in `public.teacher_experience`.
class TeacherExperienceScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherExperienceScreen].
  const TeacherExperienceScreen({super.key});

  @override
  ConsumerState<TeacherExperienceScreen> createState() =>
      _TeacherExperienceScreenState();
}

class _TeacherExperienceScreenState
    extends ConsumerState<TeacherExperienceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orgController = TextEditingController();
  final _roleController = TextEditingController();
  final _startYearController = TextEditingController(text: '2022');
  final _endYearController = TextEditingController();
  final _descController = TextEditingController();

  bool _isBusy = false;
  String? _errorMessage;
  String? _statusMessage;

  @override
  void dispose() {
    _orgController.dispose();
    _roleController.dispose();
    _startYearController.dispose();
    _endYearController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final startYear = int.parse(_startYearController.text.trim());
    final endText = _endYearController.text.trim();
    final endYear = endText.isEmpty ? null : int.parse(endText);

    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addExperience(
            TeacherExperienceInput(
              organization: _orgController.text.trim(),
              roleTitle: _roleController.text.trim(),
              startDate: DateTime.utc(startYear),
              endDate: endYear != null ? DateTime.utc(endYear, 12, 31) : null,
              description: _descController.text.trim(),
            ),
          );
      _orgController.clear();
      _roleController.clear();
      _endYearController.clear();
      _descController.clear();
      if (mounted) setState(() => _statusMessage = 'Experience added.');
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _delete(String id) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).deleteExperience(id);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullAsync = ref.watch(teacherFullProfileProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Teaching Experience',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppOutlinedButton(
              label: 'Back to Profile',
              icon: Icons.arrow_back_outlined,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(UserRoutePaths.teacherProfile),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Experience',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not retrieve teaching experience records.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  title: 'Add Teaching Role',
                  subtitle: 'Schools, coaching centers, or private tutoring',
                  child: Form(
                    key: _formKey,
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
                        AppTextField(
                          controller: _orgController,
                          label: 'Organization / School',
                          hintText: 'e.g. Delhi Public School',
                          enabled: !_isBusy,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Organization is required'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _roleController,
                          label: 'Role Title',
                          hintText: 'e.g. TGT Mathematics Teacher',
                          enabled: !_isBusy,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Role title is required'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _startYearController,
                          label: 'Start Year',
                          keyboardType: TextInputType.number,
                          enabled: !_isBusy,
                          validator: (v) {
                            final y = int.tryParse(v?.trim() ?? '');
                            if (y == null || y < 1970 || y > 2100) {
                              return 'Enter a valid start year (1970–2100)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _endYearController,
                          label: 'End Year (Leave blank if current)',
                          keyboardType: TextInputType.number,
                          enabled: !_isBusy,
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            final endY = int.tryParse(trimmed);
                            final startY =
                                int.tryParse(_startYearController.text.trim());
                            if (endY == null || endY < 1970 || endY > 2100) {
                              return 'Enter a valid end year';
                            }
                            if (startY != null && endY < startY) {
                              return 'End year cannot precede start year';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _descController,
                          label: 'Description (optional)',
                          maxLines: 3,
                          enabled: !_isBusy,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Add Experience',
                          icon: Icons.add,
                          isLoading: _isBusy,
                          onPressed: _add,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  title: 'Experience History (${full.experience.length})',
                  child: full.experience.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.work_outline,
                          title: 'No Experience Recorded',
                          message: 'Add prior or ongoing teaching roles above.',
                        )
                      : Column(
                          children: [
                            for (final exp in full.experience) ...[
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  exp.roleTitle,
                                  style: AppTypography.titleSmall,
                                ),
                                subtitle: Text(
                                  '${exp.organization} · ${exp.startDate.year} – ${exp.endDate?.year ?? 'Present'}${exp.description?.trim().isNotEmpty == true ? '\n${exp.description!.trim()}' : ''}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: themeExt.textSecondary,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed:
                                      _isBusy ? null : () => _delete(exp.id),
                                ),
                              ),
                              if (exp != full.experience.last) const Divider(),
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
