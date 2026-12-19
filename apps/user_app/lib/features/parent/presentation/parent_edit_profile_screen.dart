import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Edits `profiles`, `parent_profiles`, and optional `parent_preferences`
/// (`C-04` nullable fields respected cleanly).
class ParentEditProfileScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentEditProfileScreen].
  const ParentEditProfileScreen({super.key});

  @override
  ConsumerState<ParentEditProfileScreen> createState() =>
      _ParentEditProfileScreenState();
}

class _ParentEditProfileScreenState
    extends ConsumerState<ParentEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _guardianRelationController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _languageController = TextEditingController();
  final _maxDistanceController = TextEditingController();

  String? _preferredMode;
  String? _preferredTutorGender;
  bool _hydrated = false;
  bool _isSaving = false;
  bool _saved = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _guardianRelationController.dispose();
    _emergencyPhoneController.dispose();
    _languageController.dispose();
    _maxDistanceController.dispose();
    super.dispose();
  }

  void _populateOnce(ParentProfileBundle bundle) {
    if (_hydrated) return;
    _fullNameController.text = bundle.fullName;
    _phoneController.text = bundle.phone ?? '';
    _guardianRelationController.text = bundle.guardianRelation ?? '';
    _emergencyPhoneController.text = bundle.emergencyContactPhone ?? '';
    _languageController.text = bundle.preferredLanguage ?? '';
    _maxDistanceController.text =
        bundle.maxDistanceKm != null ? '${bundle.maxDistanceKm}' : '';
    final mode = bundle.preferredMode;
    _preferredMode =
        (mode == 'home' || mode == 'online' || mode == 'both') ? mode : null;
    final gender = bundle.preferredTutorGender;
    _preferredTutorGender =
        (gender == 'any' || gender == 'female' || gender == 'male')
            ? gender
            : null;
    _hydrated = true;
  }

  Future<void> _save(ParentProfileBundle current) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSaving = true;
      _saved = false;
      _errorMessage = null;
    });
    try {
      final rawDist = _maxDistanceController.text.trim();
      final maxDist = rawDist.isEmpty ? null : int.tryParse(rawDist);

      await ref.read(parentActionsControllerProvider).updateProfileBundle(
            fullName: _fullNameController.text.trim(),
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            guardianRelation: _guardianRelationController.text.trim(),
            emergencyContactPhone: _emergencyPhoneController.text.trim(),
            preferredMode: _preferredMode,
            preferredTutorGender: _preferredTutorGender,
            preferredLanguage: _languageController.text.trim(),
            maxDistanceKm: maxDist,
          );
      if (mounted) {
        setState(() => _saved = true);
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'Unable to save parent profile right now.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(parentProfileBundleProvider);

    return UserShellScaffold(
      title: 'Edit Parent Profile',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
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
                      : context.go(UserRoutePaths.parentProfile),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          profileAsync.when(
            loading: () => const AppSkeletonList(itemCount: 2),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Profile',
              message: error is AppException
                  ? error.message
                  : 'Could not load Parent profile data.',
              onRetry: () => ref.invalidate(parentProfileBundleProvider),
            ),
            data: (bundle) {
              _populateOnce(bundle);
              final needsPhone =
                  bundle.email == null || bundle.email!.trim().isEmpty;

              return AppCard(
                title: 'Edit Profile & Preferences',
                subtitle: 'Preference fields are optional (C-04)',
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_saved) ...[
                        const AppStatusBanner(
                          variant: AppBadgeVariant.success,
                          message:
                              'Parent profile and preferences updated cleanly.',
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
                        validator: (value) => InputValidators.requiredField(
                          value,
                          fieldName: 'Full name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _phoneController,
                        label: needsPhone
                            ? 'Phone Number (Required)'
                            : 'Phone Number',
                        hintText: '+919876543210',
                        keyboardType: TextInputType.phone,
                        enabled: !_isSaving,
                        validator: (value) => InputValidators.phoneE164(
                          value,
                          isRequired: needsPhone,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _guardianRelationController,
                        label: 'Guardian Relation (Optional)',
                        hintText: 'Mother, Father, Legal Guardian',
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _emergencyPhoneController,
                        label: 'Emergency Contact Phone (Optional)',
                        hintText: '+919876543211',
                        keyboardType: TextInputType.phone,
                        enabled: !_isSaving,
                        validator: (value) => InputValidators.phoneE164(
                          value,
                          isRequired: false,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdown<String?>(
                        label: 'Preferred Tuition Mode (Optional)',
                        value: _preferredMode,
                        items: const [
                          DropdownMenuItem<String?>(
                            child: Text('No preference'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'home',
                            child: Text('Home Tuition'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'online',
                            child: Text('Online'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'both',
                            child: Text('Home or Online'),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (val) => setState(() => _preferredMode = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdown<String?>(
                        label: 'Preferred Tutor Gender (Optional)',
                        value: _preferredTutorGender,
                        items: const [
                          DropdownMenuItem<String?>(
                            child: Text('Not specified'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'any',
                            child: Text('Any'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'female',
                            child: Text('Female'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'male',
                            child: Text('Male'),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (val) =>
                                setState(() => _preferredTutorGender = val),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _languageController,
                        label: 'Preferred Language (Optional)',
                        hintText: 'English, Hindi',
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _maxDistanceController,
                        label: 'Max Distance in km (Optional)',
                        hintText: '10',
                        keyboardType: TextInputType.number,
                        enabled: !_isSaving,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final parsed = int.tryParse(trimmed);
                          if (parsed == null || parsed <= 0) {
                            return 'Distance must be a positive whole number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: 'Save Changes',
                        isExpanded: true,
                        isLoading: _isSaving,
                        onPressed: () => _save(bundle),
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
