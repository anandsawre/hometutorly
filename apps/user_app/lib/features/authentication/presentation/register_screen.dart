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

/// Phase 2 redesigned Registration screen matching Reference Image 06.
///
/// Supports both Parent and Teacher free registration tracks backed by
/// [currentAppUserProvider] while strictly preserving email verification and
/// server-side role provisioning. Google OAuth is intentionally omitted because
/// it is not configured in `hometutorly_auth`.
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

  String? _normalizedPhone() {
    final raw = _phoneController.text.trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('+')) return raw;
    return '+91$raw';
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
            phone: _normalizedPhone(),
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
    final headingAccent =
        isTeacher ? AppColors.teacherAccent : AppColors.primary;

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
                            // Split editorial hero header matching Ref 06.
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.xs,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            style: AppTypography.displayMedium
                                                .copyWith(
                                              fontSize: 27,
                                              fontWeight: FontWeight.w800,
                                              height: 1.09,
                                              letterSpacing: -0.6,
                                              color: AppColors.navy,
                                            ),
                                            children: [
                                              const TextSpan(text: 'Create\n'),
                                              TextSpan(
                                                text: isTeacher
                                                    ? 'Teacher Account'
                                                    : 'Parent Account',
                                                style: TextStyle(
                                                  color: headingAccent,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          isTeacher
                                              ? 'Create your free tutor profile and connect with parents.'
                                              : 'Post tuition requirements and find the right tutor for your child.',
                                          style:
                                              AppTypography.bodySmall.copyWith(
                                            color: const Color(0xFF475569),
                                            fontSize: 12.2,
                                            height: 1.32,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        const HomeTutorlySwooshUnderline(
                                          width: 82,
                                          height: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  flex: 9,
                                  child: Image.asset(
                                    isTeacher
                                        ? 'assets/images/female_teacher_books.png'
                                        : 'assets/images/onboarding_1_hero.png',
                                    height: 124,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.bottomRight,
                                    semanticLabel: isTeacher
                                        ? 'Smiling female teacher holding books'
                                        : 'Mother and child studying together',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            // Elevated rounded form card matching Ref 06.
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
                                    // Preserve test & screen title cue cleanly.
                                    Text(
                                      isTeacher
                                          ? 'Teacher Registration'
                                          : 'Parent Registration',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: headingAccent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    // Free role toggle pills.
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
                                            child: _RolePillTab(
                                              label: 'Parent',
                                              selected: !isTeacher,
                                              accent: AppColors.primary,
                                              onTap: _isSubmitting
                                                  ? null
                                                  : () => setState(
                                                        () => _selectedRole =
                                                            UserRole.parent,
                                                      ),
                                            ),
                                          ),
                                          Expanded(
                                            child: _RolePillTab(
                                              label: 'Teacher',
                                              selected: isTeacher,
                                              accent: AppColors.teacherAccent,
                                              onTap: _isSubmitting
                                                  ? null
                                                  : () => setState(
                                                        () => _selectedRole =
                                                            UserRole.teacher,
                                                      ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    const AppStatusBanner(
                                      message:
                                          'Free registration. Email verification is required before portal access, and roles are provisioned server-side.',
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    if (_errorMessage != null) ...[
                                      AppStatusBanner(
                                        variant: AppBadgeVariant.error,
                                        message: _errorMessage!,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                    ],
                                    Phase2InputField(
                                      controller: _fullNameController,
                                      label: 'Full Name',
                                      hintText: 'Enter your full legal name',
                                      leadingIcon: Icons.person_outline_rounded,
                                      enabled: !_isSubmitting,
                                      validator: (value) =>
                                          InputValidators.requiredField(
                                        value,
                                        fieldName: 'Full name',
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Phase2InputField(
                                      controller: _emailController,
                                      label: 'Email Address',
                                      hintText: 'you@example.com',
                                      leadingIcon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      enabled: !_isSubmitting,
                                      validator: InputValidators.email,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Phase2InputField(
                                      controller: _phoneController,
                                      label: 'Mobile Number (Optional)',
                                      hintText: '9876543210',
                                      prefixText: '+91 ',
                                      leadingIcon: Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                      enabled: !_isSubmitting,
                                      validator: (value) {
                                        final raw = value?.trim() ?? '';
                                        if (raw.isEmpty) return null;
                                        final normalized = raw.startsWith('+')
                                            ? raw
                                            : '+91$raw';
                                        return InputValidators.phoneE164(
                                          normalized,
                                          isRequired: false,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Phase2InputField(
                                      controller: _passwordController,
                                      label: 'Create Password',
                                      hintText: 'Minimum 8 characters',
                                      leadingIcon: Icons.lock_outline_rounded,
                                      isPassword: true,
                                      enabled: !_isSubmitting,
                                      validator: InputValidators.minLength,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Phase2InputField(
                                      controller: _confirmPasswordController,
                                      label: 'Confirm Password',
                                      hintText: 'Re-enter your password',
                                      leadingIcon: Icons.lock_reset_rounded,
                                      isPassword: true,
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
                                    const SizedBox(height: AppSpacing.lg),
                                    EntryPillButton(
                                      label: _isSubmitting
                                          ? 'Creating Account...'
                                          : isTeacher
                                              ? 'Create Teacher Account'
                                              : 'Create Parent Account',
                                      onPressed: _isSubmitting ? null : _submit,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    TextButton(
                                      onPressed: _isSubmitting
                                          ? null
                                          : () => context.go(
                                                SharedRoutePaths.signIn,
                                              ),
                                      child: RichText(
                                        text: TextSpan(
                                          style:
                                              AppTypography.bodySmall.copyWith(
                                            color: const Color(0xFF5B697D),
                                            fontWeight: FontWeight.w500,
                                          ),
                                          children: const [
                                            TextSpan(
                                              text: 'Already have an account? ',
                                            ),
                                            TextSpan(
                                              text: 'Login',
                                              style: TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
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

class _RolePillTab extends StatelessWidget {
  const _RolePillTab({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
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
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: selected ? accent : const Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
