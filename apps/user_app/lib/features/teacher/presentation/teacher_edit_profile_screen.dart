import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Complete Teacher profile editor (`profiles` + `teacher_profiles`), strictly
/// preserving server-side verification guards (`trg_teacher_profiles_guard`).
class TeacherEditProfileScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherEditProfileScreen].
  const TeacherEditProfileScreen({super.key});

  @override
  ConsumerState<TeacherEditProfileScreen> createState() =>
      _TeacherEditProfileScreenState();
}

class _TeacherEditProfileScreenState
    extends ConsumerState<TeacherEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _headlineController = TextEditingController();
  final _bioController = TextEditingController();
  final _cityController = TextEditingController();
  final _radiusController = TextEditingController();
  final _rateMinController = TextEditingController();
  final _rateMaxController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  bool _hydrated = false;
  bool _isSaving = false;
  bool _saved = false;
  bool _isAcceptingStudents = true;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _headlineController.dispose();
    _bioController.dispose();
    _cityController.dispose();
    _radiusController.dispose();
    _rateMinController.dispose();
    _rateMaxController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _hydrateOnce(TeacherProfileDetails details) {
    if (_hydrated) return;
    _hydrated = true;
    _fullNameController.text = details.fullName;
    _phoneController.text = details.phone ?? '';
    _headlineController.text = details.headline ?? '';
    _bioController.text = details.bio ?? '';
    _cityController.text = details.baseCity ?? '';
    _radiusController.text = '${details.serviceRadiusKm}';
    _rateMinController.text = details.hourlyRateMin?.toStringAsFixed(0) ?? '';
    _rateMaxController.text = details.hourlyRateMax?.toStringAsFixed(0) ?? '';
    _latController.text = details.baseLatitude?.toString() ?? '';
    _lngController.text = details.baseLongitude?.toString() ?? '';
    _isAcceptingStudents = details.isAcceptingStudents;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final minText = _rateMinController.text.trim();
    final maxText = _rateMaxController.text.trim();
    final minVal = minText.isEmpty ? null : double.tryParse(minText);
    final maxVal = maxText.isEmpty ? null : double.tryParse(maxText);
    final latText = _latController.text.trim();
    final lngText = _lngController.text.trim();

    setState(() {
      _isSaving = true;
      _saved = false;
      _errorMessage = null;
    });

    try {
      await ref.read(teacherActionsControllerProvider).saveTeacherProfile(
            TeacherProfileUpdateInput(
              fullName: _fullNameController.text.trim(),
              phone: _phoneController.text.trim().isEmpty
                  ? null
                  : _phoneController.text.trim(),
              headline: _headlineController.text.trim(),
              bio: _bioController.text.trim(),
              baseCity: _cityController.text.trim(),
              baseLatitude: latText.isEmpty ? null : double.tryParse(latText),
              baseLongitude: lngText.isEmpty ? null : double.tryParse(lngText),
              serviceRadiusKm: int.parse(_radiusController.text.trim()),
              hourlyRateMin: minVal,
              hourlyRateMax: maxVal,
              isAcceptingStudents: _isAcceptingStudents,
            ),
          );
      if (mounted) setState(() => _saved = true);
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
      title: 'Edit Teacher Profile',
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
              onPressed: _isSaving
                  ? null
                  : () => context.canPop()
                      ? context.pop()
                      : context.go(UserRoutePaths.teacherProfile),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Teacher Profile',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not retrieve your Teacher profile details.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) {
              _hydrateOnce(full.profile);
              final needsPhone = full.profile.email == null ||
                  full.profile.email!.trim().isEmpty;

              return AppCard(
                title: 'Edit Public & Service Profile',
                subtitle:
                    'Verification status remains admin-controlled (`teachers.verify`).',
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_saved) ...[
                        const AppStatusBanner(
                          variant: AppBadgeVariant.success,
                          message: 'Teacher profile updated successfully.',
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
                        controller: _fullNameController,
                        label: 'Full Name',
                        enabled: !_isSaving,
                        validator: (v) => InputValidators.requiredField(
                          v,
                          fieldName: 'Full name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _phoneController,
                        label: needsPhone
                            ? 'Phone Number (Required)'
                            : 'Phone Number',
                        keyboardType: TextInputType.phone,
                        enabled: !_isSaving,
                        validator: (v) => InputValidators.phoneE164(
                          v,
                          isRequired: needsPhone,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _headlineController,
                        label: 'Headline',
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _bioController,
                        label: 'Bio & Teaching Approach',
                        maxLines: 3,
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _cityController,
                        label: 'Base City',
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _radiusController,
                        label: 'Service Radius (km, 1–100)',
                        keyboardType: TextInputType.number,
                        enabled: !_isSaving,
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
                        controller: _rateMinController,
                        label: 'Minimum Hourly Rate (INR)',
                        keyboardType: TextInputType.number,
                        enabled: !_isSaving,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final v = double.tryParse(trimmed);
                          if (v == null || v < 0) {
                            return 'Minimum rate must be >= 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _rateMaxController,
                        label: 'Maximum Hourly Rate (INR)',
                        keyboardType: TextInputType.number,
                        enabled: !_isSaving,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final v = double.tryParse(trimmed);
                          if (v == null || v < 0) {
                            return 'Maximum rate must be >= 0';
                          }
                          final minVal =
                              double.tryParse(_rateMinController.text.trim());
                          if (minVal != null && v < minVal) {
                            return 'Maximum rate must be >= minimum rate';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _latController,
                        label: 'Latitude (Optional, -90..90)',
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        enabled: !_isSaving,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final v = double.tryParse(trimmed);
                          if (v == null || v < -90 || v > 90) {
                            return 'Latitude must be between -90 and 90';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _lngController,
                        label: 'Longitude (Optional, -180..180)',
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        enabled: !_isSaving,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final v = double.tryParse(trimmed);
                          if (v == null || v < -180 || v > 180) {
                            return 'Longitude must be between -180 and 180';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Accepting New Students'),
                        value: _isAcceptingStudents,
                        onChanged: _isSaving
                            ? null
                            : (v) => setState(() => _isAcceptingStudents = v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: 'Save Profile',
                        isExpanded: true,
                        isLoading: _isSaving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
