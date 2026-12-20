import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:hometutorly_utils/hometutorly_utils.dart';

import '../../../app/router/user_router.dart';
import 'widgets/home_tutorly_entry_components.dart';
import 'widgets/phase_2_auth_payment_components.dart';

enum _SignInMode { emailPassword, phoneOtp }

/// Phase 2 redesigned Sign In screen matching Reference Image 05.
///
/// Preserves both Email & Password and Phone OTP authentication backed by
/// [currentAppUserProvider] and strict `GoRouter` role guards. Google OAuth is
/// intentionally omitted because it is not configured in `hometutorly_auth`.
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const EntryTopWaveBackdrop(),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: EntryBottomCornerWave(height: 82),
          ),
          SafeArea(
            child: Column(
              children: [
                Phase2BrandAppBar(
                  onBack: _isSubmitting
                      ? null
                      : () => context.canPop()
                          ? context.pop()
                          : context.go(UserRoutePaths.welcome),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Expressive split hero header matching Ref 05.
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            style: AppTypography.displayMedium
                                                .copyWith(
                                              fontSize: 30,
                                              fontWeight: FontWeight.w800,
                                              height: 1.08,
                                              letterSpacing: -0.6,
                                              color: AppColors.navy,
                                            ),
                                            children: const [
                                              TextSpan(text: 'Welcome\n'),
                                              TextSpan(
                                                text: 'Back!',
                                                style: TextStyle(
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          "Login to your parent account and manage your child's tuition.",
                                          style:
                                              AppTypography.bodySmall.copyWith(
                                            color: const Color(0xFF475569),
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        const HomeTutorlySwooshUnderline(
                                          width: 84,
                                          height: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  flex: 10,
                                  child: Image.asset(
                                    'assets/images/onboarding_1_hero.png',
                                    height: 132,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.bottomRight,
                                    semanticLabel:
                                        'Mother and child studying together',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            // Elevated rounded form card matching Ref 05.
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFFEDE8F0),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x12102747),
                                    blurRadius: 24,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Segmented Email / Phone OTP toggle.
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.softGrey,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.full,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: _ModeTabButton(
                                              label: 'Email',
                                              selected: _mode ==
                                                  _SignInMode.emailPassword,
                                              onTap: _isSubmitting
                                                  ? null
                                                  : () => setState(() {
                                                        _mode = _SignInMode
                                                            .emailPassword;
                                                        _errorMessage = null;
                                                      }),
                                            ),
                                          ),
                                          Expanded(
                                            child: _ModeTabButton(
                                              label: 'Phone OTP',
                                              selected:
                                                  _mode == _SignInMode.phoneOtp,
                                              onTap: _isSubmitting
                                                  ? null
                                                  : () => setState(() {
                                                        _mode = _SignInMode
                                                            .phoneOtp;
                                                        _errorMessage = null;
                                                      }),
                                            ),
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
                                    if (_mode == _SignInMode.emailPassword) ...[
                                      Phase2InputField(
                                        controller: _emailController,
                                        label: 'Email Address',
                                        hintText: 'you@example.com',
                                        leadingIcon:
                                            Icons.person_outline_rounded,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        enabled: !_isSubmitting,
                                        validator: InputValidators.email,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Phase2InputField(
                                        controller: _passwordController,
                                        label: 'Password',
                                        hintText: 'Enter your password',
                                        leadingIcon: Icons.lock_outline_rounded,
                                        isPassword: true,
                                        enabled: !_isSubmitting,
                                        validator: InputValidators.minLength,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => context.push(
                                                    UserRoutePaths
                                                        .forgotPassword,
                                                  ),
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.primary,
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          child: Text(
                                            'Forgot Password?',
                                            style: AppTypography.labelMedium
                                                .copyWith(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      EntryPillButton(
                                        label: _isSubmitting
                                            ? 'Signing In...'
                                            : 'Sign In with Email',
                                        onPressed: _isSubmitting
                                            ? null
                                            : _submitEmailPassword,
                                      ),
                                    ] else ...[
                                      Phase2InputField(
                                        controller: _phoneController,
                                        label: 'Mobile Number',
                                        hintText: '+919876543210',
                                        leadingIcon: Icons.phone_outlined,
                                        keyboardType: TextInputType.phone,
                                        enabled: !_isSubmitting,
                                        validator: InputValidators.phoneE164,
                                      ),
                                      if (_otpSent) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Phase2InputField(
                                          controller: _otpController,
                                          label: 'OTP Code',
                                          hintText: '6-digit verification code',
                                          leadingIcon: Icons.pin_outlined,
                                          keyboardType: TextInputType.number,
                                          enabled: !_isSubmitting,
                                          validator: (value) =>
                                              InputValidators.minLength(
                                            value,
                                            minLength: 6,
                                            fieldName: 'OTP',
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.lg),
                                      EntryPillButton(
                                        label: _isSubmitting
                                            ? 'Please Wait...'
                                            : _otpSent
                                                ? 'Verify OTP'
                                                : 'Send OTP',
                                        onPressed: _isSubmitting
                                            ? null
                                            : _otpSent
                                                ? _verifyPhoneOtp
                                                : _requestPhoneOtp,
                                      ),
                                    ],
                                    const SizedBox(height: AppSpacing.lg),
                                    const Divider(color: Color(0xFFEDF0F5)),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      'Create a free account',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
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
                                                    UserRoutePaths
                                                        .registerWithRole(
                                                      UserRole.parent,
                                                    ),
                                                  ),
                                        ),
                                        AppOutlinedButton(
                                          label: 'Register as Teacher',
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => context.push(
                                                    UserRoutePaths
                                                        .registerWithRole(
                                                      UserRole.teacher,
                                                    ),
                                                  ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: AppSpacing.xs,
                                      children: [
                                        TextButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => context.push(
                                                    UserRoutePaths.welcome,
                                                  ),
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          child: const Text('Welcome Tour'),
                                        ),
                                        TextButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => context.push(
                                                    SharedRoutePaths
                                                        .designSystem,
                                                  ),
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          child: const Text('Design System'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x14102747),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : const <BoxShadow>[],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.full),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: selected ? AppColors.primary : const Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
