import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import 'widgets/auth_scaffold.dart';

/// Email and Phone OTP verification screen aligned with Supabase Auth flows.
class VerificationScreen extends ConsumerStatefulWidget {
  /// Creates a [VerificationScreen].
  const VerificationScreen({
    super.key,
    this.email,
    this.phone,
    this.requestedRole,
  });

  /// Email address awaiting confirmation link verification.
  final String? email;

  /// Optional E.164 phone number awaiting SMS OTP verification.
  final String? phone;

  /// Requested onboarding role label.
  final UserRole? requestedRole;

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  final _otpFormKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  late final TextEditingController _phoneController =
      TextEditingController(text: widget.phone ?? '');
  bool _isSubmitting = false;
  String? _statusMessage;
  String? _errorMessage;

  bool get _isPhoneMode =>
      widget.phone != null &&
      widget.phone!.trim().isNotEmpty &&
      (widget.email == null || widget.email!.trim().isEmpty);

  @override
  void dispose() {
    _otpController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _resendEmail() async {
    final targetEmail = widget.email?.trim() ?? '';
    if (targetEmail.isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref
          .read(currentAppUserProvider.notifier)
          .resendEmailVerification(email: targetEmail);
      if (mounted) {
        setState(
          () =>
              _statusMessage = 'Confirmation email sent again to $targetEmail.',
        );
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () =>
              _errorMessage = 'Unable to resend verification email right now.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _verifyPhoneOtp() async {
    if (!(_otpFormKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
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
          () =>
              _errorMessage = 'OTP verification failed. Please check the code.',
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
    final emailLabel = widget.email?.trim().isNotEmpty == true
        ? widget.email!.trim()
        : 'your email inbox';

    return AuthCenteredCardScaffold(
      title: _isPhoneMode ? 'Verify Phone OTP' : 'Verify Your Email',
      subtitle: _isPhoneMode
          ? 'Enter the 6-digit verification code sent via SMS.'
          : 'Confirm your email address before signing into your account.',
      badgeLabel: 'Verification',
      badgeVariant: AppBadgeVariant.warning,
      leadingBackAction: _isSubmitting
          ? null
          : () => context.canPop()
              ? context.pop()
              : context.go(SharedRoutePaths.signIn),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppStepIndicator(
            currentStep: 2,
            totalSteps: 2,
            title: 'Contact Verification',
          ),
          const SizedBox(height: AppSpacing.md),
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
          if (_isPhoneMode)
            Form(
              key: _otpFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _phoneController,
                    label: 'Phone Number',
                    keyboardType: TextInputType.phone,
                    enabled: !_isSubmitting,
                    validator: InputValidators.phoneE164,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _otpController,
                    label: 'OTP Code',
                    hintText: 'Enter 6-digit OTP',
                    keyboardType: TextInputType.number,
                    enabled: !_isSubmitting,
                    validator: (value) => InputValidators.minLength(
                      value,
                      minLength: 6,
                      fieldName: 'OTP',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Verify OTP & Continue',
                    isExpanded: true,
                    isLoading: _isSubmitting,
                    onPressed: _verifyPhoneOtp,
                  ),
                ],
              ),
            )
          else ...[
            AppStatusBanner(
              title: 'Confirmation Link Sent',
              message:
                  'We sent a verification link to $emailLabel. Open the link '
                  'from your email inbox, then sign in below.'
                  '${widget.requestedRole != null ? ' Your selected ${widget.requestedRole == UserRole.teacher ? 'Teacher' : 'Parent'} onboarding role will activate automatically on sign-in.' : ''}',
            ),
            const SizedBox(height: AppSpacing.md),
            const AppStatusBanner(
              variant: AppBadgeVariant.warning,
              message:
                  'Phone SMS OTP delivery in Development depends on pending SMS provider configuration (C-07).',
            ),
            if (widget.email != null && widget.email!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(
                label: 'Resend Verification Email',
                icon: Icons.mark_email_read_outlined,
                isExpanded: true,
                isLoading: _isSubmitting,
                onPressed: _resendEmail,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: 'Proceed to Sign In',
              isExpanded: true,
              onPressed: _isSubmitting
                  ? null
                  : () => context.go(SharedRoutePaths.signIn),
            ),
          ],
        ],
      ),
    );
  }
}
