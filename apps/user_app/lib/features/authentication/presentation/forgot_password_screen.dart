import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import 'widgets/auth_scaffold.dart';

/// Password recovery screen dispatching Supabase `resetPasswordForEmail`.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// Creates a [ForgotPasswordScreen].
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isSubmitting = false;
  bool _sent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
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
      await ref
          .read(currentAppUserProvider.notifier)
          .sendPasswordResetEmail(email: _emailController.text.trim());
      if (mounted) {
        setState(() => _sent = true);
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage = 'Unable to send reset email right now.',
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
      title: 'Reset Password',
      subtitle: 'Recover access to your Home Tutorly account.',
      badgeLabel: 'Recovery',
      leadingBackAction: _isSubmitting
          ? null
          : () => context.canPop()
              ? context.pop()
              : context.go(SharedRoutePaths.signIn),
      child: _sent
          ? AppSuccessState(
              title: 'Reset Instructions Sent',
              message:
                  'If ${_emailController.text.trim()} is registered, a password reset link has been sent to that inbox.',
              actionLabel: 'Back to Sign In',
              onAction: () => context.go(SharedRoutePaths.signIn),
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    AppStatusBanner(
                      variant: AppBadgeVariant.error,
                      message: _errorMessage!,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppTextField(
                    controller: _emailController,
                    label: 'Registered Email',
                    hintText: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    enabled: !_isSubmitting,
                    validator: InputValidators.email,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: 'Send Reset Link',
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
