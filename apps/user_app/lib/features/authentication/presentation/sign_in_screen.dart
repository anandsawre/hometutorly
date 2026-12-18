import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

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

  String? _validatePhone(String? value) {
    final requiredError = InputValidators.requiredField(
      value,
      fieldName: 'Phone number',
    );
    if (requiredError != null) {
      return requiredError;
    }
    final trimmed = value!.trim();
    if (!trimmed.startsWith('+') || trimmed.length < 10) {
      return 'Enter phone number in E.164 format (e.g. +919876543210)';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveContainer(
              maxWidth: AppDimensions.maxFormWidth,
              child: AppCard(
                title: 'Home Tutorly',
                subtitle: 'Parent & Teacher Portal',
                trailing: const AppBadge(label: 'Authenticated'),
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
                        Text(
                          _errorMessage!,
                          style: AppTypography.bodySmall.copyWith(
                            color: scheme.error,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (_mode == _SignInMode.emailPassword) ...[
                        AppTextField(
                          controller: _emailController,
                          label: 'Email',
                          hintText: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: InputValidators.email,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _passwordController,
                          label: 'Password',
                          hintText: 'Enter your password',
                          obscureText: true,
                          validator: InputValidators.minLength,
                        ),
                        const SizedBox(height: AppSpacing.xl),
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
                          validator: _validatePhone,
                        ),
                        if (_otpSent) ...[
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _otpController,
                            label: 'OTP Code',
                            hintText: '6-digit verification code',
                            keyboardType: TextInputType.number,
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
                          onPressed:
                              _otpSent ? _verifyPhoneOtp : _requestPhoneOtp,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => context.push(SharedRoutePaths.designSystem),
                        child: const Text('Open Design System Playground'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
