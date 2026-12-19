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

/// Shared profile setup screen updating `public.profiles.full_name` and
/// optional contact phone under `trg_profiles_guard`.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  /// Creates a [ProfileSetupScreen].
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _initializedFromUser = false;
  bool _isSubmitting = false;
  bool _saved = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _saved = false;
    });
    try {
      await ref.read(currentAppUserProvider.notifier).updateProfileSetup(
            fullName: _fullNameController.text.trim(),
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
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
          () => _errorMessage = 'Unable to save profile details right now.',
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
    final user = ref.watch(currentAppUserProvider);
    if (!_initializedFromUser && user != null) {
      _fullNameController.text = user.fullName;
      _phoneController.text = user.phone ?? '';
      _initializedFromUser = true;
    }

    final email = user?.email?.trim();
    final emailRequiredForPhoneClear = email == null || email.isEmpty;
    final hasParentPortal =
        user != null && user.userAppRoles.contains(UserRole.parent);
    final router = GoRouter.maybeOf(context);
    final canGoToParentOnboarding = router != null && hasParentPortal;

    return AuthCenteredCardScaffold(
      appBarTitle: 'Profile Setup',
      appBarActions: [
        IconButton(
          tooltip: 'Sign Out',
          icon: const Icon(Icons.logout_outlined),
          onPressed: _isSubmitting
              ? null
              : () => ref.read(currentAppUserProvider.notifier).signOut(),
        ),
      ],
      showBrandHeader: false,
      title: 'Basic Profile Details',
      subtitle: 'Keep your name and verified contact details up to date.',
      badgeLabel: canGoToParentOnboarding ? 'Parent Onboarding' : 'Profile',
      leadingBackAction: _isSubmitting
          ? null
          : () {
              if (router == null) return;
              if (context.canPop()) {
                context.pop();
              } else if (hasParentPortal) {
                ref
                    .read(currentAppUserProvider.notifier)
                    .clearPendingOnboarding();
                context.go(UserRoutePaths.parentHome);
              }
            },
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_saved) ...[
              const AppStatusBanner(
                variant: AppBadgeVariant.success,
                message: 'Your profile details were updated securely.',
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
            if (email != null && email.isNotEmpty) ...[
              AppStatusBanner(
                message: 'Signed-in email: $email',
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              controller: _fullNameController,
              label: 'Full Name',
              hintText: 'Enter your full name',
              enabled: !_isSubmitting,
              validator: (value) => InputValidators.requiredField(
                value,
                fieldName: 'Full name',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _phoneController,
              label: emailRequiredForPhoneClear
                  ? 'Phone Number (Required)'
                  : 'Phone Number',
              hintText: '+919876543210',
              keyboardType: TextInputType.phone,
              enabled: !_isSubmitting,
              validator: (value) => InputValidators.phoneE164(
                value,
                isRequired: emailRequiredForPhoneClear,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: 'Save Profile Details',
              isExpanded: true,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            if (canGoToParentOnboarding) ...[
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Continue to Address Setup',
                icon: Icons.location_on_outlined,
                isExpanded: true,
                onPressed: _isSubmitting
                    ? null
                    : () => context.go(UserRoutePaths.parentAddressSetup),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: _isSubmitting
                    ? null
                    : () {
                        ref
                            .read(currentAppUserProvider.notifier)
                            .clearPendingOnboarding();
                        context.go(UserRoutePaths.parentHome);
                      },
                child: const Text('Skip to Parent Dashboard'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
