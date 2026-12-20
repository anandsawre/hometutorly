import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../domain/parent_extras_models.dart';

/// Current app package version from `apps/user_app/pubspec.yaml`.
const String _installedAppVersion = '0.1.0';
const String _installedBuildNumber = '1';

/// Screen 3 — About Home Tutorly (`/parent/about`).
///
/// Genuine platform details only — zero fabricated awards, team members,
/// certifications, or usage statistics.
class ParentAboutScreen extends StatelessWidget {
  /// Creates a [ParentAboutScreen].
  const ParentAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'About Home Tutorly',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeroBanner(
            eyebrow: 'About Us',
            title: 'Home Tutorly',
            subtitle:
                'Connecting parents with verified tutors for safe, structured home tuition.',
            leading: AppAvatar(
              label: 'HT',
              icon: Icons.school_rounded,
              size: 48,
            ),
            trailing: AppBadge(
              label: 'v$_installedAppVersion+$_installedBuildNumber',
              variant: AppBadgeVariant.info,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'Mission & Vision',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Our mission is to help families discover qualified home tutors transparently while protecting student, parent, and educator privacy.',
                ),
                SizedBox(height: AppSpacing.sm),
                Text(
                  'Parent and Teacher registration remain completely free on Home Tutorly.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'Why Choose Home Tutorly',
            child: Column(
              children: [
                _BenefitRow(
                  icon: Icons.verified_user_outlined,
                  title: 'Verified Tutor Profiles',
                  subtitle:
                      'Tutor documents are reviewed privately by platform administrators.',
                ),
                Divider(),
                _BenefitRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'Contact Privacy First',
                  subtitle:
                      'Phone numbers and emails stay hidden until authorized contact unlock.',
                ),
                Divider(),
                _BenefitRow(
                  icon: Icons.assignment_outlined,
                  title: 'Free Requirement Posting',
                  subtitle:
                      'Parents can post tuition requirements with zero registration fee.',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Legal & Policies',
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms & Conditions'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentTerms),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.parentPrivacy),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Text(
              'Installed Version $_installedAppVersion (Build $_installedBuildNumber)',
              style: AppTypography.bodySmall.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF475569),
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

/// Screen 4 — App Feedback (`/parent/feedback`).
///
/// Distinct from match-bound tutor reviews (`public.reviews`) and support
/// tickets (`public.support_tickets`). Submission remains honestly disabled /
/// fail-closed until an approved `app_feedback` backend exists.
class ParentAppFeedbackScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentAppFeedbackScreen].
  const ParentAppFeedbackScreen({super.key});

  @override
  ConsumerState<ParentAppFeedbackScreen> createState() =>
      _ParentAppFeedbackScreenState();
}

class _ParentAppFeedbackScreenState
    extends ConsumerState<ParentAppFeedbackScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();

  AppFeedbackType _type = AppFeedbackType.rateApp;
  int _rating = 0;
  String? _validationError;
  String? _statusError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final msg = _messageController.text.trim();
    if (_rating == 0) {
      setState(() {
        _validationError = 'Select a star rating before submitting.';
        _statusError = null;
      });
      return;
    }
    if (msg.isEmpty) {
      setState(() {
        _validationError = 'Please enter your feedback message.';
        _statusError = null;
      });
      return;
    }

    setState(() {
      _validationError = null;
      _statusError = null;
    });

    try {
      await ref.read(appFeedbackRepositoryProvider).submit(
            AppFeedbackSubmission(
              type: _type,
              rating: _rating,
              message: msg,
              name: _nameController.text.trim().isEmpty
                  ? null
                  : _nameController.text.trim(),
              email: _emailController.text.trim().isEmpty
                  ? null
                  : _emailController.text.trim(),
            ),
          );
    } on StateError catch (err) {
      if (mounted) {
        setState(() => _statusError = err.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'App Feedback',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'App Feedback',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Help us improve the Home Tutorly app experience.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Feedback Backend Not Yet Configured',
            message:
                'Dedicated app feedback storage is not enabled in V1.6.3. Tutor reviews and support tickets are never silently repurposed for general app feedback.',
          ),
          const SizedBox(height: AppSpacing.md),
          if (_validationError != null) ...[
            AppStatusBanner(
              variant: AppBadgeVariant.error,
              message: _validationError!,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (_statusError != null) ...[
            AppStatusBanner(
              variant: AppBadgeVariant.warning,
              title: 'Submission Unavailable',
              message: _statusError!,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppCard(
            title: 'Feedback Type',
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final t in AppFeedbackType.values)
                  ChoiceChip(
                    label: Text(t.label),
                    selected: _type == t,
                    selectedColor: AppColors.primary,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: _type == t ? Colors.white : AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Rate Your Experience',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: 'Rate $star star${star == 1 ? '' : 's'}',
                    onPressed: () => setState(() => _rating = star),
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.accent,
                      size: 36,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Your Details & Message',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _messageController,
                  maxLength: 500,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Feedback Message *',
                    hintText: 'Share suggestions or report an app issue',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Submit Feedback'),
          ),
        ],
      ),
    );
  }
}

/// Screen 5 — App Update (`/parent/app-update`).
///
/// Shows actual installed package version (`0.1.0+1`) without fabricating
/// latest versions, release notes, or Play Store URLs.
class ParentAppUpdateScreen extends StatefulWidget {
  /// Creates a [ParentAppUpdateScreen].
  const ParentAppUpdateScreen({super.key});

  @override
  State<ParentAppUpdateScreen> createState() => _ParentAppUpdateScreenState();
}

class _ParentAppUpdateScreenState extends State<ParentAppUpdateScreen> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'App Update',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeroBanner(
            eyebrow: 'Software Version',
            title: 'App Update',
            subtitle:
                'Installed Version: $_installedAppVersion (Build $_installedBuildNumber)',
            leading: AppAvatar(
              label: 'AU',
              icon: Icons.system_update_rounded,
              size: 48,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Remote Update Endpoint Not Configured',
            message:
                'No verified version-check endpoint or store URL is configured in this Development build. Latest version and forced updates remain disabled.',
          ),
          const SizedBox(height: AppSpacing.md),
          if (_checked) ...[
            const AppCard(
              title: 'Update Check Result',
              subtitle: 'Unable to verify remote version',
              child: Text(
                'Update metadata service is unavailable. Your installed version is $_installedAppVersion (Build $_installedBuildNumber).',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          FilledButton.icon(
            onPressed: () => setState(() => _checked = true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Check for Updates'),
          ),
        ],
      ),
    );
  }
}
