import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

/// Multi-step wizard for creating or editing a Parent tuition requirement
/// (`tuition_requirements`, `tuition_subjects`, `tuition_preferences`).
class ParentRequirementWizardScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentRequirementWizardScreen].
  const ParentRequirementWizardScreen({
    super.key,
    this.requirementId,
  });

  /// Non-null when editing an existing requirement.
  final String? requirementId;

  @override
  ConsumerState<ParentRequirementWizardScreen> createState() =>
      _ParentRequirementWizardScreenState();
}

class _ParentRequirementWizardScreenState
    extends ConsumerState<ParentRequirementWizardScreen> {
  static const List<String> _stepTitles = <String>[
    'Grade',
    'Subjects',
    'Schedule',
    'Location',
    'Budget',
    'Review',
  ];

  static const List<String> _gradePresets = <String>[
    'Nursery / KG',
    'Class 1–5',
    'Class 6–8',
    'Class 9–10',
    'Class 11–12',
    'Competitive / College',
  ];

  static const List<String> _boardPresets = <String>[
    'CBSE',
    'ICSE',
    'State Board',
    'IB',
    'IGCSE',
  ];

  static const List<String> _subjectPresets = <String>[
    'Mathematics',
    'Science',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'Hindi',
    'Social Studies',
    'Computer Science',
    'Accounts',
    'Economics',
  ];

  final _gradeController = TextEditingController();
  final _boardController = TextEditingController();
  final _customSubjectController = TextEditingController();
  final _sessionsController = TextEditingController(text: '3');
  final _timeSlotController = TextEditingController();
  final _languageController = TextEditingController();
  final _budgetMinController = TextEditingController();
  final _budgetMaxController = TextEditingController();
  final _notesController = TextEditingController();

  int _currentStep = 0;
  bool _hydrated = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String _mode = 'home';
  String _preferredGender = 'any';
  final Set<int> _preferredDays = <int>{1, 3, 5};
  final List<String> _selectedSubjects = <String>[];
  String? _selectedAddressId;
  int _previewRadiusKm = 5;
  RequirementStatus _existingStatus = RequirementStatus.open;
  TuitionRequirement? _submittedResult;

  bool get _isEditing => widget.requirementId != null;

  @override
  void dispose() {
    _gradeController.dispose();
    _boardController.dispose();
    _customSubjectController.dispose();
    _sessionsController.dispose();
    _timeSlotController.dispose();
    _languageController.dispose();
    _budgetMinController.dispose();
    _budgetMaxController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _hydrateExisting(TuitionRequirement existing) {
    if (_hydrated) return;
    _hydrated = true;
    _gradeController.text = existing.studentGrade;
    _boardController.text = existing.board ?? '';
    _selectedSubjects
      ..clear()
      ..addAll(existing.subjects);
    _selectedAddressId = existing.addressId;
    _existingStatus = existing.status;
    _sessionsController.text = existing.sessionsPerWeek?.toString() ?? '';
    _budgetMinController.text = existing.budgetMin?.toStringAsFixed(0) ?? '';
    _budgetMaxController.text = existing.budgetMax?.toStringAsFixed(0) ?? '';
    _notesController.text = existing.notes ?? '';

    final prefs = existing.preferences;
    if (prefs != null) {
      _mode = prefs.mode ?? 'home';
      _preferredGender = prefs.preferredGender ?? 'any';
      _timeSlotController.text = prefs.preferredTimeSlot ?? '';
      _languageController.text = prefs.preferredLanguage ?? '';
      _preferredDays
        ..clear()
        ..addAll(prefs.preferredDays);
    }
  }

  void _toggleSubject(String subject) {
    final trimmed = subject.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _errorMessage = null;
      final existingIndex = _selectedSubjects.indexWhere(
        (item) => item.toLowerCase() == trimmed.toLowerCase(),
      );
      if (existingIndex >= 0) {
        _selectedSubjects.removeAt(existingIndex);
      } else {
        _selectedSubjects.add(trimmed);
      }
    });
  }

  void _addCustomSubject() {
    final candidate = _customSubjectController.text.trim();
    if (candidate.isEmpty) {
      setState(() => _errorMessage = 'Enter a subject name before adding.');
      return;
    }
    final duplicate = _selectedSubjects.any(
      (item) => item.toLowerCase() == candidate.toLowerCase(),
    );
    if (duplicate) {
      setState(() => _errorMessage = '"$candidate" is already added.');
      return;
    }
    setState(() {
      _errorMessage = null;
      _selectedSubjects.add(candidate);
      _customSubjectController.clear();
    });
  }

  String? _validateStep(int step) {
    switch (step) {
      case 0:
        if (_gradeController.text.trim().isEmpty) {
          return 'Select or enter the student class / grade.';
        }
        return null;
      case 1:
        if (_selectedSubjects.isEmpty) {
          return 'Select at least one subject.';
        }
        return null;
      case 2:
        final sessionsText = _sessionsController.text.trim();
        if (sessionsText.isNotEmpty) {
          final sessions = int.tryParse(sessionsText);
          if (sessions == null || sessions < 1 || sessions > 14) {
            return 'Sessions per week must be a whole number between 1 and 14.';
          }
        }
        return null;
      case 3:
        if (_selectedAddressId == null || _selectedAddressId!.trim().isEmpty) {
          return 'Select a saved Parent address to continue.';
        }
        return null;
      case 4:
        final minText = _budgetMinController.text.trim();
        final maxText = _budgetMaxController.text.trim();
        double? minVal;
        double? maxVal;
        if (minText.isNotEmpty) {
          minVal = double.tryParse(minText);
          if (minVal == null || minVal < 0) {
            return 'Minimum budget must be a non-negative number.';
          }
        }
        if (maxText.isNotEmpty) {
          maxVal = double.tryParse(maxText);
          if (maxVal == null || maxVal < 0) {
            return 'Maximum budget must be a non-negative number.';
          }
        }
        if (minVal != null && maxVal != null && maxVal < minVal) {
          return 'Maximum budget must be greater than or equal to minimum budget.';
        }
        return null;
      default:
        return null;
    }
  }

  void _nextStep() {
    final validationError = _validateStep(_currentStep);
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }
    setState(() {
      _errorMessage = null;
      if (_currentStep < _stepTitles.length - 1) {
        _currentStep += 1;
      }
    });
  }

  Future<void> _submit(RequirementStatus targetStatus) async {
    for (var step = 0; step < _stepTitles.length - 1; step++) {
      final err = _validateStep(step);
      if (err != null) {
        setState(() {
          _currentStep = step;
          _errorMessage = err;
        });
        return;
      }
    }

    final sessionsText = _sessionsController.text.trim();
    final minText = _budgetMinController.text.trim();
    final maxText = _budgetMaxController.text.trim();

    final input = TuitionRequirementInput(
      addressId: _selectedAddressId!,
      studentGrade: _gradeController.text.trim(),
      subjects: List<String>.unmodifiable(_selectedSubjects),
      status: targetStatus,
      board: _boardController.text.trim().isEmpty
          ? null
          : _boardController.text.trim(),
      budgetMin: minText.isEmpty ? null : double.parse(minText),
      budgetMax: maxText.isEmpty ? null : double.parse(maxText),
      sessionsPerWeek: sessionsText.isEmpty ? null : int.parse(sessionsText),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      preferences: TuitionPreferences(
        preferredGender: _preferredGender,
        preferredDays: _preferredDays.toList()..sort(),
        preferredTimeSlot: _timeSlotController.text.trim().isEmpty
            ? null
            : _timeSlotController.text.trim(),
        mode: _mode,
        preferredLanguage: _languageController.text.trim().isEmpty
            ? null
            : _languageController.text.trim(),
      ),
    );

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final controller = ref.read(parentActionsControllerProvider);
      final saved = _isEditing
          ? await controller.updateRequirement(widget.requirementId!, input)
          : await controller.createRequirement(input);
      if (mounted) {
        setState(() => _submittedResult = saved);
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressesAsync = ref.watch(parentAddressesProvider);
    final existingAsync = _isEditing
        ? ref.watch(parentRequirementDetailProvider(widget.requirementId!))
        : null;

    if (existingAsync != null) {
      existingAsync.whenData(_hydrateExisting);
    }

    addressesAsync.whenData((addresses) {
      if (_selectedAddressId == null && addresses.isNotEmpty) {
        final primary = addresses.firstWhere(
          (addr) => addr.isPrimary,
          orElse: () => addresses.first,
        );
        _selectedAddressId = primary.id;
      }
    });

    final title = _isEditing ? 'Edit Requirement' : 'New Requirement';

    return UserShellScaffold(
      title: title,
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: existingAsync != null && existingAsync.isLoading && !_hydrated
          ? const AppSkeletonList()
          : existingAsync != null && existingAsync.hasError && !_hydrated
              ? AppErrorState(
                  title: 'Unable to Load Requirement',
                  message:
                      'Could not retrieve the requirement details for editing.',
                  onRetry: () => ref.invalidate(
                    parentRequirementDetailProvider(widget.requirementId!),
                  ),
                )
              : _submittedResult != null
                  ? _buildSuccessView(context, _submittedResult!)
                  : _buildWizard(context, addressesAsync),
    );
  }

  Widget _buildSuccessView(BuildContext context, TuitionRequirement saved) {
    final isDraft = saved.status == RequirementStatus.draft;
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSuccessState(
            title: _isEditing
                ? 'Requirement Updated'
                : isDraft
                    ? 'Draft Saved'
                    : 'Requirement Published',
            message: isDraft
                ? 'Your requirement draft for ${saved.studentGrade} has been saved. You can review and publish it anytime.'
                : 'Your tuition requirement for ${saved.studentGrade} (${saved.subjects.join(', ')}) is now ${saved.status.displayLabel}.',
            actionLabel: 'View Requirement Details',
            onAction: () => context.go(
              UserRoutePaths.parentRequirementDetailPath(saved.id),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppOutlinedButton(
                label: 'My Requirements',
                onPressed: () => context.go(UserRoutePaths.parentRequirements),
              ),
              SecondaryButton(
                label: 'Find Teachers',
                onPressed: () => context.go(UserRoutePaths.parentFindTeachers),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWizard(
    BuildContext context,
    AsyncValue<List<ParentAddress>> addressesAsync,
  ) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title:
              'Step ${_currentStep + 1} of ${_stepTitles.length}: ${_stepTitles[_currentStep]}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (_currentStep + 1) / _stepTitles.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (var i = 0; i < _stepTitles.length; i++)
                    ChoiceChip(
                      label: Text('${i + 1}. ${_stepTitles[i]}'),
                      selected: _currentStep == i,
                      onSelected: (i <= _currentStep || _isEditing)
                          ? (_) => setState(() {
                                _errorMessage = null;
                                _currentStep = i;
                              })
                          : null,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_errorMessage != null) ...[
          AppStatusBanner(
            variant: AppBadgeVariant.error,
            message: _errorMessage!,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppCard(
          child: switch (_currentStep) {
            0 => _buildGradeStep(themeExt.textSecondary),
            1 => _buildSubjectsStep(themeExt.textSecondary),
            2 => _buildScheduleStep(themeExt.textSecondary),
            3 => _buildLocationStep(addressesAsync),
            4 => _buildBudgetStep(themeExt.textSecondary),
            _ => _buildReviewStep(addressesAsync),
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppOutlinedButton(
              label: _currentStep == 0 ? 'Cancel' : 'Back',
              onPressed: _isSubmitting
                  ? null
                  : () {
                      if (_currentStep == 0) {
                        context.canPop()
                            ? context.pop()
                            : context.go(UserRoutePaths.parentRequirements);
                      } else {
                        setState(() {
                          _errorMessage = null;
                          _currentStep -= 1;
                        });
                      }
                    },
            ),
            if (_currentStep < _stepTitles.length - 1)
              PrimaryButton(
                label: 'Next Step',
                icon: Icons.arrow_forward_outlined,
                onPressed: _nextStep,
              )
            else
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (!_isEditing || _existingStatus == RequirementStatus.draft)
                    AppOutlinedButton(
                      label: 'Save as Draft',
                      onPressed: _isSubmitting
                          ? null
                          : () => _submit(RequirementStatus.draft),
                    ),
                  PrimaryButton(
                    label:
                        _isEditing && _existingStatus != RequirementStatus.draft
                            ? 'Save Changes'
                            : 'Publish Requirement',
                    isLoading: _isSubmitting,
                    onPressed: () => _submit(
                      _isEditing && _existingStatus != RequirementStatus.draft
                          ? _existingStatus
                          : RequirementStatus.open,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildGradeStep(Color textSecondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select Class / Grade & Board',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Choose a class bracket or type an exact grade level and curriculum board.',
          style: AppTypography.bodySmall.copyWith(color: textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in _gradePresets)
              ChoiceChip(
                label: Text(preset),
                selected: _gradeController.text.trim() == preset,
                onSelected: (_) => setState(() {
                  _gradeController.text = preset;
                  _errorMessage = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _gradeController,
          label: 'Student Class / Grade',
          hintText: 'e.g. Class 10 or Class 1–5',
          prefixIcon: const Icon(Icons.school_outlined),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Education Board (optional)',
          style: AppTypography.labelLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final board in _boardPresets)
              ChoiceChip(
                label: Text(board),
                selected: _boardController.text.trim() == board,
                onSelected: (_) => setState(() {
                  _boardController.text =
                      _boardController.text.trim() == board ? '' : board;
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _boardController,
          label: 'Custom / Selected Board',
          hintText: 'e.g. CBSE, ICSE, IB, State Board',
        ),
      ],
    );
  }

  Widget _buildSubjectsStep(Color textSecondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Select Subjects', style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Select one or more subjects, or add a custom subject name.',
          style: AppTypography.bodySmall.copyWith(color: textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final subject in _subjectPresets)
              FilterChip(
                label: Text(subject),
                selected: _selectedSubjects.any(
                  (item) => item.toLowerCase() == subject.toLowerCase(),
                ),
                onSelected: (_) => _toggleSubject(subject),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          controller: _customSubjectController,
          label: 'Add Another Subject',
          hintText: 'e.g. Sanskrit, French, Statistics',
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: SecondaryButton(
            label: 'Add Subject',
            icon: Icons.add,
            onPressed: _addCustomSubject,
          ),
        ),
        if (_selectedSubjects.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Selected (${_selectedSubjects.length})',
            style: AppTypography.labelLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final selected in _selectedSubjects)
                InputChip(
                  label: Text(selected),
                  onDeleted: () => _toggleSubject(selected),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildScheduleStep(Color textSecondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Tuition Mode & Schedule', style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Specify home vs online format, weekly frequency, and tutor preferences.',
          style: AppTypography.bodySmall.copyWith(color: textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text('Tuition Mode', style: AppTypography.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final option in const <(String, String)>[
              ('home', 'Home Tuition'),
              ('online', 'Online'),
              ('both', 'Home or Online'),
            ])
              ChoiceChip(
                label: Text(option.$2),
                selected: _mode == option.$1,
                onSelected: (_) => setState(() => _mode = option.$1),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _sessionsController,
          label: 'Sessions Per Week (1–14)',
          hintText: 'e.g. 5',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.md),
        const Text('Preferred Days', style: AppTypography.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (var day = 0; day < 7; day++)
              FilterChip(
                label: Text(weekdayLabel(day).substring(0, 3)),
                selected: _preferredDays.contains(day),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _preferredDays.add(day);
                  } else {
                    _preferredDays.remove(day);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Preferred Time Slot (quick pick)',
          style: AppTypography.labelLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final slot in const <(String, String)>[
              ('Morning (6 AM – 12 PM)', 'Morning'),
              ('Afternoon (12 PM – 5 PM)', 'Afternoon'),
              ('Evening (5 PM – 9 PM)', 'Evening'),
            ])
              ChoiceChip(
                label: Text(slot.$2),
                selected: _timeSlotController.text.trim() == slot.$1,
                selectedColor: AppColors.surface,
                onSelected: (_) => setState(() {
                  _timeSlotController.text = slot.$1;
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _timeSlotController,
          label: 'Preferred Time Slot (optional)',
          hintText: 'e.g. 5:00 PM – 6:30 PM',
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Preferred Tutor Gender (optional)',
          style: AppTypography.labelLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final option in const <(String, String)>[
              ('any', 'No Preference'),
              ('female', 'Female Tutor'),
              ('male', 'Male Tutor'),
            ])
              ChoiceChip(
                label: Text(option.$2),
                selected: _preferredGender == option.$1,
                onSelected: (_) => setState(() => _preferredGender = option.$1),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _languageController,
          label: 'Preferred Language (optional)',
          hintText: 'e.g. English, Hindi',
        ),
      ],
    );
  }

  Widget _buildLocationStep(AsyncValue<List<ParentAddress>> addressesAsync) {
    return addressesAsync.when(
      loading: () => const AppSkeletonList(itemCount: 2),
      error: (error, _) => AppErrorState(
        title: 'Unable to Load Addresses',
        message: 'Could not retrieve your saved Parent addresses.',
        onRetry: () => ref.invalidate(parentAddressesProvider),
      ),
      data: (addresses) {
        if (addresses.isEmpty) {
          return AppEmptyState(
            icon: Icons.location_off_outlined,
            title: 'Address Required',
            message:
                'Every tuition requirement must be linked to a saved Parent service address.',
            actionLabel: 'Add Service Address',
            onAction: () async {
              await context.push(UserRoutePaths.parentAddressSetup);
              ref.invalidate(parentAddressesProvider);
            },
          );
        }

        final selectedAddress = addresses.cast<ParentAddress?>().firstWhere(
              (a) => a?.id == _selectedAddressId,
              orElse: () => addresses.first,
            );
        final mapLabel = selectedAddress != null
            ? '${selectedAddress.city}${selectedAddress.state.isNotEmpty ? ', ${selectedAddress.state}' : ''}'
            : 'Selected Locality';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Tuition Location & Area',
              style: AppTypography.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Phase3LocationMapPreview(
              label: mapLabel,
              radiusKm: _previewRadiusKm,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Preview Search Radius (visual only)',
              style: AppTypography.labelSmall.copyWith(
                color: context.appTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final km in const <int>[2, 5, 10, 15])
                  ChoiceChip(
                    label: Text('$km km'),
                    selected: _previewRadiusKm == km,
                    selectedColor: AppColors.surface,
                    onSelected: (_) => setState(() => _previewRadiusKm = km),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final address in addresses) ...[
              AppCard(
                onTap: () => setState(() {
                  _selectedAddressId = address.id;
                  _errorMessage = null;
                }),
                child: Row(
                  children: [
                    Icon(
                      _selectedAddressId == address.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _selectedAddressId == address.id
                          ? AppColors.primary
                          : context.appTheme.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address.isPrimary
                                ? '${address.label} (Primary)'
                                : address.label,
                            style: AppTypography.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            '${address.addressLine1}, ${address.city}, ${address.state} ${address.postalCode}',
                            style: AppTypography.bodySmall.copyWith(
                              color: context.appTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: AppOutlinedButton(
                label: 'Add Another Address',
                icon: Icons.add_location_alt_outlined,
                onPressed: () async {
                  await context.push(UserRoutePaths.parentAddressSetup);
                  ref.invalidate(parentAddressesProvider);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBudgetStep(Color textSecondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Budget & Additional Notes',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Optional INR budget range and learning goals. Contact details stay hidden until verified unlock.',
          style: AppTypography.bodySmall.copyWith(color: textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _budgetMinController,
          label: 'Minimum Budget (INR, optional)',
          hintText: 'e.g. 3000',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _budgetMaxController,
          label: 'Maximum Budget (INR, optional)',
          hintText: 'e.g. 5000',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _notesController,
          label: 'Learning Notes & Expectations (optional)',
          hintText:
              'e.g. Needs concept clarity for upcoming board exams; avoid including phone numbers.',
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildReviewStep(AsyncValue<List<ParentAddress>> addressesAsync) {
    final addresses = addressesAsync.valueOrNull ?? const <ParentAddress>[];
    final selectedAddress = addresses.where((a) => a.id == _selectedAddressId);
    final addressText = selectedAddress.isEmpty
        ? 'Not selected'
        : selectedAddress.first.shortSummary;

    final sortedDays = _preferredDays.toList()..sort();
    final dayNames = sortedDays.map(weekdayLabel).join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Review Tuition Requirement',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: Color(0xFF15803D),
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Free to Post — ₹0 Registration Fee',
                      style: AppTypography.labelLarge.copyWith(
                        color: const Color(0xFF15803D),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Parent registration and posting tuition requirements are completely free on Home Tutorly.',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ReviewItem(
          label: 'Class / Grade',
          value: _gradeController.text.trim(),
          onEdit: () => setState(() => _currentStep = 0),
        ),
        _ReviewItem(
          label: 'Board',
          value: _boardController.text.trim().isEmpty
              ? 'Any'
              : _boardController.text.trim(),
          onEdit: () => setState(() => _currentStep = 0),
        ),
        _ReviewItem(
          label: 'Subjects',
          value: _selectedSubjects.join(', '),
          onEdit: () => setState(() => _currentStep = 1),
        ),
        _ReviewItem(
          label: 'Mode & Sessions',
          value:
              '$_mode · ${_sessionsController.text.trim().isEmpty ? 'Flexible' : '${_sessionsController.text.trim()} sessions/week'}',
          onEdit: () => setState(() => _currentStep = 2),
        ),
        _ReviewItem(
          label: 'Preferred Days',
          value: dayNames.isEmpty ? 'Flexible' : dayNames,
          onEdit: () => setState(() => _currentStep = 2),
        ),
        _ReviewItem(
          label: 'Address',
          value: addressText,
          onEdit: () => setState(() => _currentStep = 3),
        ),
        _ReviewItem(
          label: 'Budget (INR)',
          value: _budgetMinController.text.trim().isEmpty &&
                  _budgetMaxController.text.trim().isEmpty
              ? 'Flexible'
              : '₹${_budgetMinController.text.trim().isEmpty ? '0' : _budgetMinController.text.trim()} – ₹${_budgetMaxController.text.trim().isEmpty ? 'Open' : _budgetMaxController.text.trim()}',
          onEdit: () => setState(() => _currentStep = 4),
        ),
      ],
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({
    required this.label,
    required this.value,
    required this.onEdit,
  });

  final String label;
  final String value;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          Expanded(child: Text(value, style: AppTypography.bodyMedium)),
          TextButton(onPressed: onEdit, child: const Text('Edit')),
        ],
      ),
    );
  }
}
