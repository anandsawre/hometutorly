import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Manages Teacher subjects, class brackets, and curriculum boards persisted in
/// `public.teacher_subjects` (`uq_teacher_subject` deduplication enforced).
class TeacherSubjectsScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherSubjectsScreen].
  const TeacherSubjectsScreen({super.key});

  @override
  ConsumerState<TeacherSubjectsScreen> createState() =>
      _TeacherSubjectsScreenState();
}

class _TeacherSubjectsScreenState extends ConsumerState<TeacherSubjectsScreen> {
  static const List<String> _subjectPresets = <String>[
    'Mathematics',
    'Science',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'Hindi',
    'Computer Science',
    'Accounts',
    'Economics',
  ];

  static const List<String> _gradePresets = <String>[
    'Class 1–5',
    'Class 6–8',
    'Class 9–10',
    'Class 11–12',
    'Competitive',
  ];

  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _gradeController = TextEditingController();
  final _boardController = TextEditingController();

  bool _isBusy = false;
  String? _errorMessage;
  String? _statusMessage;

  @override
  void dispose() {
    _subjectController.dispose();
    _gradeController.dispose();
    _boardController.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addSubject(
            TeacherSubjectInput(
              subjectName: _subjectController.text.trim(),
              gradeLevel: _gradeController.text.trim(),
              board: _boardController.text.trim().isEmpty
                  ? null
                  : _boardController.text.trim(),
            ),
          );
      _subjectController.clear();
      _gradeController.clear();
      _boardController.clear();
      if (mounted) setState(() => _statusMessage = 'Subject added cleanly.');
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
      await ref.read(teacherActionsControllerProvider).deleteSubject(id);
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
      title: 'Subjects & Classes',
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
              title: 'Unable to Load Subjects',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not load your teaching subjects.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  title: 'Add Subject & Class Level',
                  subtitle:
                      'Used by Parents searching verified tutors via `list_approved_teachers`',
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
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final preset in _subjectPresets)
                              ActionChip(
                                label: Text(preset),
                                onPressed: () =>
                                    _subjectController.text = preset,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextField(
                          controller: _subjectController,
                          label: 'Subject Name',
                          hintText: 'e.g. Mathematics',
                          enabled: !_isBusy,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Subject name is required'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final grade in _gradePresets)
                              ActionChip(
                                label: Text(grade),
                                onPressed: () => _gradeController.text = grade,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextField(
                          controller: _gradeController,
                          label: 'Class / Grade Level',
                          hintText: 'e.g. Class 9–10',
                          enabled: !_isBusy,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Class / grade level is required'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _boardController,
                          label: 'Board (optional)',
                          hintText: 'e.g. CBSE, ICSE, IB',
                          enabled: !_isBusy,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Add Subject',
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
                  title: 'My Subjects (${full.subjects.length})',
                  child: full.subjects.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.menu_book_outlined,
                          title: 'No Subjects Added Yet',
                          message:
                              'Add subjects and class brackets above so matching Parents can discover you.',
                        )
                      : Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final subj in full.subjects)
                              InputChip(
                                label: Text(
                                  subj.board != null && subj.board!.isNotEmpty
                                      ? '${subj.subjectName} · ${subj.gradeLevel} (${subj.board})'
                                      : '${subj.subjectName} · ${subj.gradeLevel}',
                                ),
                                onDeleted:
                                    _isBusy ? null : () => _delete(subj.id),
                              ),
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
