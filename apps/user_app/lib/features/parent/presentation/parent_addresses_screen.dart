import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Displays and manages Parent saved addresses (`public.parent_addresses`).
class ParentAddressesScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentAddressesScreen].
  const ParentAddressesScreen({super.key});

  @override
  ConsumerState<ParentAddressesScreen> createState() =>
      _ParentAddressesScreenState();
}

class _ParentAddressesScreenState extends ConsumerState<ParentAddressesScreen> {
  String? _errorMessage;

  Future<void> _setPrimary(String id) async {
    setState(() => _errorMessage = null);
    try {
      await ref.read(parentActionsControllerProvider).setPrimaryAddress(id);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    }
  }

  Future<void> _deleteAddress(String id) async {
    setState(() => _errorMessage = null);
    try {
      await ref.read(parentActionsControllerProvider).deleteAddress(id);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressesAsync = ref.watch(parentAddressesProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Saved Addresses',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Profile',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.parentProfile),
              ),
              PrimaryButton(
                label: 'Add New Address',
                icon: Icons.add_location_alt_outlined,
                onPressed: () async {
                  await context.push(UserRoutePaths.parentAddressSetup);
                  ref.invalidate(parentAddressesProvider);
                },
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
          addressesAsync.when(
            loading: () => const AppSkeletonList(itemCount: 2),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Addresses',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve your saved addresses.',
              onRetry: () => ref.invalidate(parentAddressesProvider),
            ),
            data: (addresses) {
              if (addresses.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.location_off_outlined,
                    title: 'No Addresses Saved',
                    message:
                        'Add a service address to enable posting tuition requirements.',
                    actionLabel: 'Add First Address',
                    onAction: () async {
                      await context.push(UserRoutePaths.parentAddressSetup);
                      ref.invalidate(parentAddressesProvider);
                    },
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final addr in addresses) ...[
                    AppCard(
                      title: addr.label,
                      subtitle:
                          '${addr.city}, ${addr.state} ${addr.postalCode}',
                      trailing: addr.isPrimary
                          ? const AppBadge(
                              label: 'Primary',
                              variant: AppBadgeVariant.success,
                            )
                          : const AppBadge(
                              label: 'Saved',
                              variant: AppBadgeVariant.info,
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            addr.addressLine1 +
                                (addr.addressLine2 != null
                                    ? ', ${addr.addressLine2}'
                                    : ''),
                            style: AppTypography.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Coordinates: ${addr.latitude.toStringAsFixed(4)}, ${addr.longitude.toStringAsFixed(4)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: themeExt.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              if (!addr.isPrimary)
                                AppOutlinedButton(
                                  label: 'Set as Primary',
                                  onPressed: () => _setPrimary(addr.id),
                                ),
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Remove'),
                                onPressed: () => _deleteAddress(addr.id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
