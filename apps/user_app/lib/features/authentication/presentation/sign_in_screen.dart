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

enum _SignInMode { emailPassword, phoneOtp }

/// Entry sign-in screen for Parent and Teacher accounts.
///
/// Supports both Email & Password and Phone OTP authentication. Navigation
/// into protected Parent/Teacher portals is strictly governed by `GoRouter`
/// redirect guards backed by `currentAppUserProvider` and server-side roles.
class SignInScreen extends ConsumerStatefulWidget {
  /// Creates a [SignInScreen].
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  _SignInMode _mode = _SignInMode.emailPassword;
  bool _otpSent = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailPassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(currentAppUserProvider.notifier).signInWithEmailPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'Sign-in failed. Please verify your details.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _requestPhoneOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(currentAppUserProvider.notifier)
          .signInWithPhoneOtp(phone: _phoneController.text.trim());
      if (mounted) {
        setState(() => _otpSent = true);
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to request OTP right now.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _verifyPhoneOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(currentAppUserProvider.notifier).verifyPhoneOtp(
            phone: _phoneController.text.trim(),
            token: _otpController.text.trim(),
          );
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'OTP verification failed. Please try again.',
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
      title: 'Sign In',
      subtitle: 'Parent & Teacher Portal',
      badgeLabel: 'Secure Auth',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _mode == _SignInMode.emailPassword
                      ? PrimaryButton(
                          label: 'Email',
                          isExpanded: true,
                          onPressed: _isSubmitting ? null : () {},
                        )
                      : SecondaryButton(
                          label: 'Email',
                          isExpanded: true,
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() {
                                    _mode = _SignInMode.emailPassword;
                                    _errorMessage = null;
                                  }),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _mode == _SignInMode.phoneOtp
                      ? PrimaryButton(
                          label: 'Phone OTP',
                          isExpanded: true,
                          onPressed: _isSubmitting ? null : () {},
                        )
                      : SecondaryButton(
                          label: 'Phone OTP',
                          isExpanded: true,
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() {
                                    _mode = _SignInMode.phoneOtp;
                                    _errorMessage = null;
                                  }),
                        ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_errorMessage != null) ...[
              AppStatusBanner(
                variant: AppBadgeVariant.error,
                message: _errorMessage!,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_mode == _SignInMode.emailPassword) ...[
              AppTextField(
                controller: _emailController,
                label: 'Email',
                hintText: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                enabled: !_isSubmitting,
                validator: InputValidators.email,
              ),
              const SizedBox(height: AppSpacing.md),
              AppPasswordField(
                controller: _passwordController,
                enabled: !_isSubmitting,
                validator: InputValidators.minLength,
              ),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => context.push(UserRoutePaths.forgotPassword),
                  child: const Text('Forgot Password?'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Sign In with Email',
                isExpanded: true,
                isLoading: _isSubmitting,
                onPressed: _submitEmailPassword,
              ),
            ] else ...[
              AppTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hintText: '+919876543210',
                keyboardType: TextInputType.phone,
                enabled: !_isSubmitting,
                validator: InputValidators.phoneE164,
              ),
              if (_otpSent) ...[
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _otpController,
                  label: 'OTP Code',
                  hintText: '6-digit verification code',
                  keyboardType: TextInputType.number,
                  enabled: !_isSubmitting,
                  validator: (value) => InputValidators.minLength(
                    value,
                    minLength: 6,
                    fieldName: 'OTP',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: _otpSent ? 'Verify OTP' : 'Send OTP',
                isExpanded: true,
                isLoading: _isSubmitting,
                onPressed: _otpSent ? _verifyPhoneOtp : _requestPhoneOtp,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                AppOutlinedButton(
                  label: 'Register as Parent',
                  onPressed: _isSubmitting
                      ? null
                      : () => context.push(
                            UserRoutePaths.registerWithRole(UserRole.parent),
                          ),
                ),
                AppOutlinedButton(
                  label: 'Register as Teacher',
                  onPressed: _isSubmitting
                      ? null
                      : () => context.push(
                            UserRoutePaths.registerWithRole(UserRole.teacher),
                          ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => context.push(UserRoutePaths.welcome),
                  child: const Text('Welcome Tour'),
                ),
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => context.push(SharedRoutePaths.designSystem),
                  child: const Text('Design System'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
