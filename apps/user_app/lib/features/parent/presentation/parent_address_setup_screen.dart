import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/auth_scaffold.dart';

/// Location and address setup screen for authenticated Parent onboarding,
/// persisting directly to `public.parent_profiles` and `public.parent_addresses`.
class ParentAddressSetupScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentAddressSetupScreen].
  const ParentAddressSetupScreen({super.key});

  @override
  ConsumerState<ParentAddressSetupScreen> createState() =>
      _ParentAddressSetupScreenState();
}

class _ParentAddressSetupScreenState
    extends ConsumerState<ParentAddressSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _labelController = TextEditingController(text: 'Home');
  final _line1Controller = TextEditingController();
  final _line2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  bool _isPrimary = true;
  bool _isSubmitting = false;
  bool _saved = false;
  String? _errorMessage;

  @override
  void dispose() {
    _labelController.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  String? _validateCoordinate(
    String? raw, {
    required String label,
    required double min,
    required double max,
  }) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$label is required';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < min || parsed > max) {
      return '$label must be between ${min.toStringAsFixed(0)} and ${max.toStringAsFixed(0)}';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(currentAppUserProvider.notifier).saveInitialParentAddress(
            ParentAddressInput(
              label: _labelController.text.trim(),
              addressLine1: _line1Controller.text.trim(),
              addressLine2: _line2Controller.text.trim().isEmpty
                  ? null
                  : _line2Controller.text.trim(),
              city: _cityController.text.trim(),
              state: _stateController.text.trim(),
              postalCode: _postalCodeController.text.trim(),
              latitude: double.parse(_latController.text.trim()),
              longitude: double.parse(_lngController.text.trim()),
              isPrimary: _isPrimary,
            ),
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
          () => _errorMessage = 'Unable to save parent address right now.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthCenteredCardScaffold(
      appBarTitle: 'Location & Address Setup',
      showBrandHeader: false,
      maxWidth: 600,
      title: 'Parent Service Address',
      subtitle: 'Required to match nearby verified tutors in your city.',
      badgeLabel: 'Parent Only',
      leadingBackAction: _isSubmitting
          ? null
          : () {
              final router = GoRouter.maybeOf(context);
              if (router == null) return;
              if (context.canPop()) {
                context.pop();
              } else {
                ref
                    .read(currentAppUserProvider.notifier)
                    .clearPendingOnboarding();
                context.go(UserRoutePaths.parentHome);
              }
            },
      child: _saved
          ? AppSuccessState(
              title: 'Address Saved',
              message:
                  'Your address has been stored safely under RLS protection and stays private until contact unlock.',
              actionLabel: GoRouter.maybeOf(context)?.canPop() == true
                  ? 'Back'
                  : 'Continue to Parent Dashboard',
              onAction: () {
                final router = GoRouter.maybeOf(context);
                if (router == null) return;
                if (context.canPop()) {
                  context.pop();
                } else {
                  ref
                      .read(currentAppUserProvider.notifier)
                      .clearPendingOnboarding();
                  context.go(UserRoutePaths.parentHome);
                }
              },
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppStatusBanner(
                    message:
                        'Your full street address and coordinates remain hidden from teachers even after contact unlock (V1.6.3 privacy policy).',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_errorMessage != null) ...[
                    AppStatusBanner(
                      variant: AppBadgeVariant.error,
                      message: _errorMessage!,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppTextField(
                    controller: _labelController,
                    label: 'Address Label',
                    hintText: 'Home',
                    enabled: !_isSubmitting,
                    validator: (value) => InputValidators.requiredField(
                      value,
                      fieldName: 'Address label',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _line1Controller,
                    label: 'Address Line 1',
                    hintText: 'House / Flat / Street',
                    enabled: !_isSubmitting,
                    validator: (value) => InputValidators.requiredField(
                      value,
                      fieldName: 'Address line 1',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _line2Controller,
                    label: 'Address Line 2 (Optional)',
                    hintText: 'Landmark or locality',
                    enabled: !_isSubmitting,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _cityController,
                          label: 'City',
                          hintText: 'Bengaluru',
                          enabled: !_isSubmitting,
                          validator: (value) => InputValidators.requiredField(
                            value,
                            fieldName: 'City',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          controller: _stateController,
                          label: 'State',
                          hintText: 'Karnataka',
                          enabled: !_isSubmitting,
                          validator: (value) => InputValidators.requiredField(
                            value,
                            fieldName: 'State',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _postalCodeController,
                    label: 'Postal Code',
                    hintText: '560001',
                    keyboardType: TextInputType.number,
                    enabled: !_isSubmitting,
                    validator: (value) => InputValidators.requiredField(
                      value,
                      fieldName: 'Postal code',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _latController,
                          label: 'Latitude',
                          hintText: '12.9716',
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                          enabled: !_isSubmitting,
                          validator: (value) => _validateCoordinate(
                            value,
                            label: 'Latitude',
                            min: -90,
                            max: 90,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          controller: _lngController,
                          label: 'Longitude',
                          hintText: '77.5946',
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                          enabled: !_isSubmitting,
                          validator: (value) => _validateCoordinate(
                            value,
                            label: 'Longitude',
                            min: -180,
                            max: 180,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Set as Primary Address'),
                    value: _isPrimary,
                    onChanged: _isSubmitting
                        ? null
                        : (val) => setState(() => _isPrimary = val),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Save Address',
                    isExpanded: true,
                    isLoading: _isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
    );
  }
}
