import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';
import 'widgets/teacher_verification_components.dart';

/// Multi-step Teacher Onboarding Wizard covering Personal Details & Bio,
/// Service Area & Availability, Qualifications, Experience, Subjects & Classes,
/// Document Upload & Verification Status.
class TeacherOnboardingWizardScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherOnboardingWizardScreen].
  const TeacherOnboardingWizardScreen({super.key});

  @override
  ConsumerState<TeacherOnboardingWizardScreen> createState() =>
      _TeacherOnboardingWizardScreenState();
}

class _TeacherOnboardingWizardScreenState
    extends ConsumerState<TeacherOnboardingWizardScreen> {
  static const List<String> _stepTitles = <String>[
    'Personal',
    'Area & Slots',
    'Education',
    'Experience',
    'Subjects',
    'Documents',
  ];

  final _personalFormKey = GlobalKey<FormState>();
  final _areaFormKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _headlineController = TextEditingController();
  final _bioController = TextEditingController();
  final _rateMinController = TextEditingController();
  final _rateMaxController = TextEditingController();
  final _cityController = TextEditingController();
  final _radiusController = TextEditingController(text: '10');
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  // Inline quick-add controllers
  final _degreeController = TextEditingController();
  final _institutionController = TextEditingController();
  final _gradYearController = TextEditingController();
  final _orgController = TextEditingController();
  final _roleController = TextEditingController();
  final _expDescController = TextEditingController();
  final _subjectNameController = TextEditingController();
  final _gradeLevelController = TextEditingController();
  final _boardController = TextEditingController();

  int _currentStep = 0;
  bool _hydrated = false;
  bool _isSaving = false;
  bool _completed = false;
  bool _isAcceptingStudents = true;
  int _selectedDay = 1;
  String _startTime = '16:00';
  String _endTime = '18:00';
  DateTime _expStartDate = DateTime.utc(2022);
  DateTime? _expEndDate;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _headlineController.dispose();
    _bioController.dispose();
    _rateMinController.dispose();
    _rateMaxController.dispose();
    _cityController.dispose();
    _radiusController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _degreeController.dispose();
    _institutionController.dispose();
    _gradYearController.dispose();
    _orgController.dispose();
    _roleController.dispose();
    _expDescController.dispose();
    _subjectNameController.dispose();
    _gradeLevelController.dispose();
    _boardController.dispose();
    super.dispose();
  }

  void _hydrateOnce(TeacherProfileDetails details) {
    if (_hydrated) return;
    _hydrated = true;
    _fullNameController.text = details.fullName;
    _phoneController.text = details.phone ?? '';
    _headlineController.text = details.headline ?? '';
    _bioController.text = details.bio ?? '';
    _rateMinController.text = details.hourlyRateMin?.toStringAsFixed(0) ?? '';
    _rateMaxController.text = details.hourlyRateMax?.toStringAsFixed(0) ?? '';
    _cityController.text = details.baseCity ?? '';
    _radiusController.text = '${details.serviceRadiusKm}';
    _latController.text = details.baseLatitude?.toString() ?? '';
    _lngController.text = details.baseLongitude?.toString() ?? '';
    _isAcceptingStudents = details.isAcceptingStudents;
  }

  TeacherProfileUpdateInput _buildProfileInput() {
    final minRateText = _rateMinController.text.trim();
    final maxRateText = _rateMaxController.text.trim();
    final latText = _latController.text.trim();
    final lngText = _lngController.text.trim();
    final radius = int.tryParse(_radiusController.text.trim()) ?? 10;

    return TeacherProfileUpdateInput(
      fullName: _fullNameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      headline: _headlineController.text.trim(),
      bio: _bioController.text.trim(),
      baseCity: _cityController.text.trim(),
      baseLatitude: latText.isEmpty ? null : double.tryParse(latText),
      baseLongitude: lngText.isEmpty ? null : double.tryParse(lngText),
      serviceRadiusKm: radius,
      hourlyRateMin: minRateText.isEmpty ? null : double.tryParse(minRateText),
      hourlyRateMax: maxRateText.isEmpty ? null : double.tryParse(maxRateText),
      isAcceptingStudents: _isAcceptingStudents,
    );
  }

  Future<void> _saveProfileStepAndAdvance() async {
    if (_currentStep == 0 &&
        !(_personalFormKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_currentStep == 1 &&
        !(_areaFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(teacherActionsControllerProvider)
          .saveTeacherProfile(_buildProfileInput());
      if (mounted) {
        setState(() => _currentStep += 1);
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addAvailabilitySlot() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addAvailabilitySlot(
            TeacherAvailabilityInput(
              dayOfWeek: _selectedDay,
              startTime: _startTime,
              endTime: _endTime,
            ),
          );
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addQualification() async {
    final degree = _degreeController.text.trim();
    final inst = _institutionController.text.trim();
    if (degree.isEmpty || inst.isEmpty) {
      setState(() => _errorMessage = 'Degree and institution are required.');
      return;
    }
    final yearText = _gradYearController.text.trim();
    final year = yearText.isEmpty ? null : int.tryParse(yearText);
    if (yearText.isNotEmpty && (year == null || year < 1950 || year > 2100)) {
      setState(() => _errorMessage = 'Enter a valid 4-digit graduation year.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addQualification(
            TeacherQualificationInput(
              degree: degree,
              institution: inst,
              graduationYear: year,
            ),
          );
      _degreeController.clear();
      _institutionController.clear();
      _gradYearController.clear();
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addExperience() async {
    final org = _orgController.text.trim();
    final role = _roleController.text.trim();
    if (org.isEmpty || role.isEmpty) {
      setState(
        () => _errorMessage = 'Organization and role title are required.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addExperience(
            TeacherExperienceInput(
              organization: org,
              roleTitle: role,
              startDate: _expStartDate,
              endDate: _expEndDate,
              description: _expDescController.text.trim(),
            ),
          );
      _orgController.clear();
      _roleController.clear();
      _expDescController.clear();
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addSubject() async {
    final subject = _subjectNameController.text.trim();
    final grade = _gradeLevelController.text.trim();
    if (subject.isEmpty || grade.isEmpty) {
      setState(() => _errorMessage = 'Subject name and class level required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addSubject(
            TeacherSubjectInput(
              subjectName: subject,
              gradeLevel: grade,
              board: _boardController.text.trim().isEmpty
                  ? null
                  : _boardController.text.trim(),
            ),
          );
      _subjectNameController.clear();
      _gradeLevelController.clear();
      _boardController.clear();
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullAsync = ref.watch(teacherFullProfileProvider);

    return UserShellScaffold(
      title: 'Teacher Onboarding',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
      body: fullAsync.when(
        loading: () => const AppSkeletonList(),
        error: (error, _) => AppErrorState(
          title: 'Unable to Load Onboarding Profile',
          message: error is TeacherApiException
              ? error.message
              : 'Could not retrieve your Teacher onboarding details.',
          onRetry: () => ref.invalidate(teacherFullProfileProvider),
        ),
        data: (full) {
          _hydrateOnce(full.profile);
          if (_completed) {
            return _buildCompletionCard(context, full);
          }
          return _buildWizardBody(context, full);
        },
      ),
    );
  }

  Widget _buildCompletionCard(BuildContext context, TeacherFullProfile full) {
    return AppCard(
      child: Column(
        children: [
          AppSuccessState(
            title: 'Onboarding Profile Saved',
            message: full.documents.isNotEmpty
                ? 'Completed ${full.completedChecklistCount}/${TeacherFullProfile.totalChecklistCount} readiness items. Verification status (${verificationStatusLabel(full.profile.verificationStatus)}) is controlled by authorized verification reviewers.'
                : 'Your profile details are saved (${full.completedChecklistCount}/${TeacherFullProfile.totalChecklistCount} items ready). Upload ID & degree documents anytime in Verification & Documents.',
            actionLabel: 'Go to Teacher Dashboard',
            onAction: () {
              ref
                  .read(currentAppUserProvider.notifier)
                  .clearPendingOnboarding();
              context.go(UserRoutePaths.teacherHome);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppOutlinedButton(
                label: 'Verification & Documents',
                onPressed: () => context.push(UserRoutePaths.teacherDocuments),
              ),
              SecondaryButton(
                label: 'Teacher Profile',
                onPressed: () => context.go(UserRoutePaths.teacherProfile),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWizardBody(BuildContext context, TeacherFullProfile full) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title:
              'Step ${_currentStep + 1} of ${_stepTitles.length}: ${_stepTitles[_currentStep]}',
          subtitle:
              'Readiness: ${full.completedChecklistCount}/${TeacherFullProfile.totalChecklistCount} completed',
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
                      onSelected: _isSaving
                          ? null
                          : (_) => setState(() {
                                _errorMessage = null;
                                _currentStep = i;
                              }),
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
        switch (_currentStep) {
          0 => _buildPersonalStep(full.profile),
          1 => _buildAreaAvailabilityStep(full, themeExt.textSecondary),
          2 => _buildQualificationsStep(full, themeExt.textSecondary),
          3 => _buildExperienceStep(full, themeExt.textSecondary),
          4 => _buildSubjectsStep(full, themeExt.textSecondary),
          _ => _buildDocumentsReviewStep(full),
        },
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppOutlinedButton(
              label: _currentStep == 0 ? 'Cancel' : 'Back',
              onPressed: _isSaving
                  ? null
                  : () {
                      if (_currentStep == 0) {
                        ref
                            .read(currentAppUserProvider.notifier)
                            .clearPendingOnboarding();
                        context.canPop()
                            ? context.pop()
                            : context.go(UserRoutePaths.teacherHome);
                      } else {
                        setState(() {
                          _errorMessage = null;
                          _currentStep -= 1;
                        });
                      }
                    },
            ),
            if (_currentStep <= 1)
              PrimaryButton(
                label: 'Save & Continue',
                isLoading: _isSaving,
                onPressed: _saveProfileStepAndAdvance,
              )
            else if (_currentStep < _stepTitles.length - 1)
              PrimaryButton(
                label: 'Next Step',
                icon: Icons.arrow_forward_outlined,
                onPressed: _isSaving
                    ? null
                    : () => setState(() {
                          _errorMessage = null;
                          _currentStep += 1;
                        }),
              )
            else
              PrimaryButton(
                label: 'Finish Onboarding',
                icon: Icons.check_circle_outline,
                onPressed:
                    _isSaving ? null : () => setState(() => _completed = true),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildPersonalStep(TeacherProfileDetails details) {
    final needsPhone = details.email == null || details.email!.trim().isEmpty;

    return AppCard(
      title: 'Personal Details, Bio & Hourly Rate',
      subtitle: 'Step 1 of 6 · Persisted to profiles & teacher_profiles',
      child: Form(
        key: _personalFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _fullNameController,
              label: 'Full Name',
              validator: (value) =>
                  InputValidators.requiredField(value, fieldName: 'Full name'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _phoneController,
              label: needsPhone ? 'Phone Number (Required)' : 'Phone Number',
              hintText: '+919876543210',
              keyboardType: TextInputType.phone,
              validator: (value) =>
                  InputValidators.phoneE164(value, isRequired: needsPhone),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _headlineController,
              label: 'Teaching Headline',
              hintText: 'e.g. CBSE Class 9–12 Mathematics & Physics Tutor',
              validator: (value) => InputValidators.requiredField(
                value,
                fieldName: 'Teaching headline',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _bioController,
              label: 'About & Teaching Style (Bio)',
              hintText:
                  'Share teaching approach, exam prep strengths, and achievements.',
              maxLines: 3,
              validator: (value) =>
                  InputValidators.requiredField(value, fieldName: 'Bio'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _rateMinController,
              label: 'Minimum Hourly Rate (INR, optional)',
              hintText: 'e.g. 400',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _rateMaxController,
              label: 'Maximum Hourly Rate (INR, optional)',
              hintText: 'e.g. 800',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Accepting New Students'),
              subtitle: const Text(
                'Controls visibility in Parent discovery once verification is approved.',
              ),
              value: _isAcceptingStudents,
              onChanged: (value) =>
                  setState(() => _isAcceptingStudents = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAreaAvailabilityStep(
    TeacherFullProfile full,
    Color textSecondary,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title: 'Service City & Travel Radius',
          subtitle: 'Step 2 of 6 · Service area (`1–100 km`)',
          child: Form(
            key: _areaFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _cityController,
                  label: 'Base City',
                  hintText: 'e.g. Jaipur',
                  validator: (value) => InputValidators.requiredField(
                    value,
                    fieldName: 'Base city',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _radiusController,
                  label: 'Service Radius (km, 1–100)',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed < 1 || parsed > 100) {
                      return 'Service radius must be 1–100 km';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _latController,
                  label: 'Base Latitude (optional, -90 to 90)',
                  hintText: 'e.g. 26.9124',
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _lngController,
                  label: 'Base Longitude (optional, -180 to 180)',
                  hintText: 'e.g. 75.7873',
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Weekly Availability Slots (${full.availability.length})',
          subtitle: 'Add teaching days & time windows (`teacher_availability`)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (var day = 0; day < 7; day++)
                    ChoiceChip(
                      label: Text(teacherWeekdayLabel(day).substring(0, 3)),
                      selected: _selectedDay == day,
                      onSelected: (_) => setState(() => _selectedDay = day),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppDropdown<String>(
                label: 'Start Time',
                value: _startTime,
                items: const [
                  DropdownMenuItem(value: '08:00', child: Text('08:00')),
                  DropdownMenuItem(value: '14:00', child: Text('14:00')),
                  DropdownMenuItem(value: '16:00', child: Text('16:00')),
                  DropdownMenuItem(value: '18:00', child: Text('18:00')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _startTime = val);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppDropdown<String>(
                label: 'End Time',
                value: _endTime,
                items: const [
                  DropdownMenuItem(value: '10:00', child: Text('10:00')),
                  DropdownMenuItem(value: '17:00', child: Text('17:00')),
                  DropdownMenuItem(value: '18:00', child: Text('18:00')),
                  DropdownMenuItem(value: '20:00', child: Text('20:00')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _endTime = val);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: 'Add Weekly Slot',
                icon: Icons.schedule_outlined,
                isLoading: _isSaving,
                onPressed: _addAvailabilitySlot,
              ),
              if (full.availability.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final slot in full.availability)
                      InputChip(
                        label: Text(
                          '${slot.dayLabel}: ${slot.startTime}–${slot.endTime}',
                        ),
                        onDeleted: _isSaving
                            ? null
                            : () => ref
                                .read(teacherActionsControllerProvider)
                                .deleteAvailabilitySlot(slot.id),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQualificationsStep(
    TeacherFullProfile full,
    Color textSecondary,
  ) {
    return AppCard(
      title: 'Education & Qualifications (${full.qualifications.length})',
      subtitle: 'Step 3 of 6 · Persisted to `teacher_qualifications`',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _degreeController,
            label: 'Degree / Certification',
            hintText: 'e.g. B.Ed, M.Sc. Physics',
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _institutionController,
            label: 'University / Institution',
            hintText: 'e.g. Delhi University',
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _gradYearController,
            label: 'Graduation Year (optional)',
            hintText: 'e.g. 2019',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add Qualification',
            icon: Icons.add_outlined,
            isLoading: _isSaving,
            onPressed: _addQualification,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (full.qualifications.isEmpty)
            Text(
              'No qualifications added yet.',
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            )
          else
            for (final qual in full.qualifications) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(qual.degree, style: AppTypography.titleSmall),
                subtitle: Text(
                  qual.graduationYear != null
                      ? '${qual.institution} · ${qual.graduationYear}'
                      : qual.institution,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _isSaving
                      ? null
                      : () => ref
                          .read(teacherActionsControllerProvider)
                          .deleteQualification(qual.id),
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildExperienceStep(
    TeacherFullProfile full,
    Color textSecondary,
  ) {
    return AppCard(
      title: 'Teaching Experience (${full.experience.length})',
      subtitle: 'Step 4 of 6 · Persisted to `teacher_experience`',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _orgController,
            label: 'School / Institute / Organization',
            hintText: 'e.g. Kendriya Vidyalaya or Private Tutoring',
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _roleController,
            label: 'Role Title',
            hintText: 'e.g. Senior Mathematics Teacher',
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              AppOutlinedButton(
                label: 'Start: ${_expStartDate.year}',
                onPressed: () => setState(
                  () => _expStartDate = DateTime.utc(_expStartDate.year - 1),
                ),
              ),
              AppOutlinedButton(
                label: _expEndDate == null
                    ? 'Ongoing (Tap to set 2025)'
                    : 'End: ${_expEndDate!.year} (Tap clear)',
                onPressed: () => setState(
                  () => _expEndDate =
                      _expEndDate == null ? DateTime.utc(2025) : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _expDescController,
            label: 'Highlights / Classes Taught (optional)',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add Experience',
            icon: Icons.work_outline,
            isLoading: _isSaving,
            onPressed: _addExperience,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (full.experience.isEmpty)
            Text(
              'No teaching experience added yet.',
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            )
          else
            for (final exp in full.experience) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(exp.roleTitle, style: AppTypography.titleSmall),
                subtitle: Text(
                  '${exp.organization} · ${exp.startDate.year} – ${exp.endDate?.year ?? 'Present'}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _isSaving
                      ? null
                      : () => ref
                          .read(teacherActionsControllerProvider)
                          .deleteExperience(exp.id),
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildSubjectsStep(TeacherFullProfile full, Color textSecondary) {
    return AppCard(
      title: 'Subjects & Class Levels (${full.subjects.length})',
      subtitle: 'Step 5 of 6 · Used in `list_approved_teachers` matching',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _subjectNameController,
            label: 'Subject Name',
            hintText: 'e.g. Mathematics, Physics, English',
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _gradeLevelController,
            label: 'Class / Grade Level',
            hintText: 'e.g. Class 9–10, Class 11–12',
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _boardController,
            label: 'Board (optional)',
            hintText: 'e.g. CBSE, ICSE, State Board',
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add Subject & Class',
            icon: Icons.add_box_outlined,
            isLoading: _isSaving,
            onPressed: _addSubject,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (full.subjects.isEmpty)
            Text(
              'Add at least one subject & grade level.',
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            )
          else
            Wrap(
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
                    onDeleted: _isSaving
                        ? null
                        : () => ref
                            .read(teacherActionsControllerProvider)
                            .deleteSubject(subj.id),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildDocumentsReviewStep(TeacherFullProfile full) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeacherVerificationBanner(
          status: full.profile.verificationStatus,
          hasDocuments: full.documents.isNotEmpty,
          rejectionReason: full.profile.rejectionReason,
          verifiedAt: full.profile.verifiedAt,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Onboarding Readiness Summary',
          subtitle:
              '${full.completedChecklistCount} of ${TeacherFullProfile.totalChecklistCount} core steps complete',
          child: Column(
            children: [
              _ChecklistRow(
                label: 'Personal Bio & Headline',
                done: full.hasProfileBasics,
              ),
              _ChecklistRow(
                label: 'Base City & Radius',
                done: full.hasServiceArea,
              ),
              _ChecklistRow(
                label: 'Qualifications',
                done: full.hasQualifications,
              ),
              _ChecklistRow(
                label: 'Subjects & Grades',
                done: full.hasSubjects,
              ),
              _ChecklistRow(
                label: 'Weekly Availability Slots',
                done: full.hasAvailability,
              ),
              _ChecklistRow(
                label: 'Verification Documents Uploaded',
                done: full.hasDocuments,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        TeacherDocumentUploadSection(documents: full.documents),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? AppColors.secondary : AppColors.supporting,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label, style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }
}
