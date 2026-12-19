import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import 'widgets/auth_scaffold.dart';

/// Registration screen shared for Parent and Teacher onboarding tracks.
class RegisterScreen extends ConsumerStatefulWidget {
  /// Creates a [RegisterScreen] defaulting to [initialRole].
  const RegisterScreen({
    super.key,
    this.initialRole = UserRole.parent,
  });

  /// Selected onboarding role (`parent` or `teacher`).
  final UserRole initialRole;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late UserRole _selectedRole = widget.initialRole == UserRole.teacher
      ? UserRole.teacher
      : UserRole.parent;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
      final result = await ref
          .read(currentAppUserProvider.notifier)
          .signUpWithEmailPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            fullName: _fullNameController.text.trim(),
            requestedRole: _selectedRole,
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
          );
      if (!mounted) return;
      if (result.needsVerification) {
        context.go(
          UserRoutePaths.verifyContactPath(
            email: result.email ?? _emailController.text.trim(),
            role: _selectedRole,
          ),
        );
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'Registration failed. Please try again later.',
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
    final isTeacher = _selectedRole == UserRole.teacher;

    return AuthCenteredCardScaffold(
      title: isTeacher ? 'Teacher Registration' : 'Parent Registration',
      subtitle: isTeacher
          ? 'Create your tutor account (free registration).'
          : 'Create your parent account (free registration).',
      badgeLabel: isTeacher ? 'Teacher' : 'Parent',
      badgeVariant: isTeacher ? AppBadgeVariant.info : AppBadgeVariant.brand,
      leadingBackAction: _isSubmitting
          ? null
          : () => context.canPop()
              ? context.pop()
              : context.go(SharedRoutePaths.signIn),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppStepIndicator(
              currentStep: 1,
              totalSteps: 2,
              title: isTeacher ? 'Teacher Account' : 'Parent Account',
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: !isTeacher
                      ? PrimaryButton(
                          label: 'Parent',
                          isExpanded: true,
                          onPressed: _isSubmitting ? null : () {},
                        )
                      : AppOutlinedButton(
                          label: 'Parent',
                          isExpanded: true,
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(
                                    () => _selectedRole = UserRole.parent,
                                  ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: isTeacher
                      ? PrimaryButton(
                          label: 'Teacher',
                          isExpanded: true,
                          onPressed: _isSubmitting ? null : () {},
                        )
                      : AppOutlinedButton(
                          label: 'Teacher',
                          isExpanded: true,
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(
                                    () => _selectedRole = UserRole.teacher,
                                  ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppStatusBanner(
              message:
                  'Email verification is required first. Account roles are strictly enforced and provisioned server-side after signup.',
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
              controller: _fullNameController,
              label: 'Full Name',
              hintText: 'Enter your full legal name',
              enabled: !_isSubmitting,
              validator: (value) => InputValidators.requiredField(
                value,
                fieldName: 'Full name',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _emailController,
              label: 'Email Address',
              hintText: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              enabled: !_isSubmitting,
              validator: InputValidators.email,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _phoneController,
              label: 'Phone Number (Optional)',
              hintText: '+919876543210',
              keyboardType: TextInputType.phone,
              enabled: !_isSubmitting,
              validator: (value) =>
                  InputValidators.phoneE164(value, isRequired: false),
            ),
            const SizedBox(height: AppSpacing.md),
            AppPasswordField(
              controller: _passwordController,
              hintText: 'Minimum 8 characters',
              enabled: !_isSubmitting,
              validator: InputValidators.minLength,
            ),
            const SizedBox(height: AppSpacing.md),
            AppPasswordField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              hintText: 'Re-enter your password',
              enabled: !_isSubmitting,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your password';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: isTeacher
                  ? 'Create Teacher Account'
                  : 'Create Parent Account',
              isExpanded: true,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () => context.go(SharedRoutePaths.signIn),
              child: const Text('Already have an account? Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}
