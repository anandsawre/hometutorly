import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../domain/parent_extras_models.dart';

/// Screen 6 — Notification Settings (`/parent/notification-settings`).
///
/// Uses a dedicated typed preference model and Riverpod notifier. Clearly
/// discloses that preferences are **device/session-local** until an approved
/// server persistence table exists, and keeps security alerts locked ON.
class ParentNotificationSettingsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentNotificationSettingsScreen].
  const ParentNotificationSettingsScreen({super.key});

  @override
  ConsumerState<ParentNotificationSettingsScreen> createState() =>
      _ParentNotificationSettingsScreenState();
}

class _ParentNotificationSettingsScreenState
    extends ConsumerState<ParentNotificationSettingsScreen> {
  late ParentNotificationPreferences _draft;
  bool _savedBanner = false;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(parentNotificationPreferencesProvider);
  }

  void _save() {
    ref.read(parentNotificationPreferencesProvider.notifier).save(_draft);
    setState(() => _savedBanner = true);
  }

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Notification Settings',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Notification Settings',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Choose which non-critical alerts you prefer.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Local Session Preferences Only',
            message:
                'Server-side notification preference sync is not enabled in V1.6.3. Changes apply to this session only.',
          ),
          if (_savedBanner) ...[
            const SizedBox(height: AppSpacing.sm),
            const AppStatusBanner(
              variant: AppBadgeVariant.success,
              title: 'Preferences Saved Locally',
              message: 'Updated for your current session.',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Notification Controls',
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Master Notification Toggle'),
                  value: _draft.masterEnabled,
                  onChanged: (v) => setState(() {
                    _savedBanner = false;
                    _draft = _draft.copyWith(masterEnabled: v);
                  }),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Match & Tutor Suggestions'),
                  value: _draft.masterEnabled && _draft.matchesEnabled,
                  onChanged: _draft.masterEnabled
                      ? (v) => setState(() {
                            _savedBanner = false;
                            _draft = _draft.copyWith(matchesEnabled: v);
                          })
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Class & Schedule Updates'),
                  value: _draft.masterEnabled && _draft.scheduleEnabled,
                  onChanged: _draft.masterEnabled
                      ? (v) => setState(() {
                            _savedBanner = false;
                            _draft = _draft.copyWith(scheduleEnabled: v);
                          })
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Messages & Chat'),
                  value: _draft.masterEnabled && _draft.messagesEnabled,
                  onChanged: _draft.masterEnabled
                      ? (v) => setState(() {
                            _savedBanner = false;
                            _draft = _draft.copyWith(messagesEnabled: v);
                          })
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Payments & Transactions'),
                  value: _draft.masterEnabled && _draft.paymentsEnabled,
                  onChanged: _draft.masterEnabled
                      ? (v) => setState(() {
                            _savedBanner = false;
                            _draft = _draft.copyWith(paymentsEnabled: v);
                          })
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Offers & Announcements'),
                  value: _draft.masterEnabled && _draft.offersEnabled,
                  onChanged: _draft.masterEnabled
                      ? (v) => setState(() {
                            _savedBanner = false;
                            _draft = _draft.copyWith(offersEnabled: v);
                          })
                      : null,
                ),
                const Divider(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Security-Critical Alerts'),
                  subtitle: Text('Always enabled for account protection'),
                  trailing: AppBadge(
                    label: 'Always On',
                    variant: AppBadgeVariant.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            child: const Text('Save Preferences'),
          ),
        ],
      ),
    );
  }
}

/// Screen 7 — Language Settings (`/parent/language-settings`).
///
/// Only marks English (`en`) as active/available; Hindi (`hi`) is clearly
/// marked as coming soon rather than claiming untranslated screens are
/// localized.
class ParentLanguageSettingsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentLanguageSettingsScreen].
  const ParentLanguageSettingsScreen({super.key});

  @override
  ConsumerState<ParentLanguageSettingsScreen> createState() =>
      _ParentLanguageSettingsScreenState();
}

class _ParentLanguageSettingsScreenState
    extends ConsumerState<ParentLanguageSettingsScreen> {
  late SupportedAppLanguage _pendingSelection;
  bool _applied = false;

  @override
  void initState() {
    super.initState();
    _pendingSelection = ref.read(selectedAppLanguageProvider);
  }

  void _apply() {
    if (!_pendingSelection.isAvailable) return;
    ref.read(selectedAppLanguageProvider.notifier).state = _pendingSelection;
    setState(() => _applied = true);
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(selectedAppLanguageProvider);

    return UserShellScaffold(
      title: 'Language Settings',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Language Settings',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Current active language: ${active.englishLabel}',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Localization Coverage Notice',
            message:
                'Only English translations are complete in this build. Hindi localization is planned and cannot be applied until translations are complete.',
          ),
          if (_applied) ...[
            const SizedBox(height: AppSpacing.sm),
            const AppStatusBanner(
              variant: AppBadgeVariant.success,
              title: 'Language Applied',
              message: 'English is active for the current session.',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Available Languages',
            child: Column(
              children: [
                for (final lang in SupportedAppLanguage.values) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _pendingSelection == lang
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: lang.isAvailable
                          ? AppColors.primary
                          : const Color(0xFF94A3B8),
                    ),
                    title: Text('${lang.englishLabel} (${lang.nativeLabel})'),
                    subtitle: Text(
                      lang.isAvailable
                          ? 'Fully supported'
                          : 'Translation pending — unavailable',
                    ),
                    trailing: lang == active
                        ? const AppBadge(
                            label: 'Active',
                            variant: AppBadgeVariant.success,
                          )
                        : null,
                    enabled: lang.isAvailable,
                    onTap: lang.isAvailable
                        ? () => setState(() {
                              _applied = false;
                              _pendingSelection = lang;
                            })
                        : null,
                  ),
                  if (lang != SupportedAppLanguage.values.last) const Divider(),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _pendingSelection.isAvailable ? _apply : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            child: const Text('Apply Language'),
          ),
        ],
      ),
    );
  }
}

/// Screen 8 — Security Settings (`/parent/security-settings`).
///
/// Never displays fake 2FA, biometric, or device-management toggles. Links to
/// the real password-reset screen and honestly flags unsupported capabilities.
class ParentSecuritySettingsScreen extends StatelessWidget {
  /// Creates a [ParentSecuritySettingsScreen].
  const ParentSecuritySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Security Settings',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Security Settings',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Manage account protection and sign-in recovery options.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Available Security Actions',
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.lock_reset_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Password Recovery'),
                  subtitle: const Text(
                    'Use the verified email reset flow to update your password.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(UserRoutePaths.forgotPassword),
                ),
                const Divider(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.sms_outlined, color: AppColors.secondary),
                  title: Text('Phone OTP Sign-In'),
                  subtitle: Text(
                    'OTP sign-in is available from the Sign-In screen when configured.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppCard(
            title: 'Not Yet Enabled',
            subtitle: 'Disabled until backend & Auth provider configuration',
            child: Column(
              children: [
                _UnavailableSecurityTile(
                  icon: Icons.security_rounded,
                  title: 'Two-Step Verification (MFA)',
                  reason: 'Not enabled in the current Auth configuration.',
                ),
                Divider(),
                _UnavailableSecurityTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'Biometric Login',
                  reason: 'Device biometric integration is not yet added.',
                ),
                Divider(),
                _UnavailableSecurityTile(
                  icon: Icons.devices_outlined,
                  title: 'Manage Logged-in Devices',
                  reason: 'Active session and device APIs are deferred.',
                ),
                Divider(),
                _UnavailableSecurityTile(
                  icon: Icons.phone_android_outlined,
                  title: 'Change Mobile Number / Email',
                  reason:
                      'Re-verification OTP workflow not yet wired inside Settings.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableSecurityTile extends StatelessWidget {
  const _UnavailableSecurityTile({
    required this.icon,
    required this.title,
    required this.reason,
  });

  final IconData icon;
  final String title;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: const Color(0xFF94A3B8)),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        reason,
        style: const TextStyle(color: Color(0xFF64748B)),
      ),
      trailing: const AppBadge(
        label: 'Unavailable',
        variant: AppBadgeVariant.warning,
      ),
    );
  }
}
