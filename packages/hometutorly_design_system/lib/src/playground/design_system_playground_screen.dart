import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../components/app_buttons.dart';
import '../components/app_card.dart';
import '../components/app_data_table.dart';
import '../components/app_indicators.dart';
import '../components/app_inputs.dart';
import '../components/app_overlays.dart';
import '../components/app_states.dart';
import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../responsive/app_breakpoints.dart';
import '../responsive/responsive_container.dart';
import '../spacing/app_spacing.dart';
import '../theme/app_theme.dart';
import '../typography/app_typography.dart';

/// Interactive showcase of Home Tutorly Design System V1.0 tokens,
/// components, responsive breakpoints, and light/dark themes.
class DesignSystemPlaygroundScreen extends StatefulWidget {
  /// Creates a [DesignSystemPlaygroundScreen].
  const DesignSystemPlaygroundScreen({super.key});

  @override
  State<DesignSystemPlaygroundScreen> createState() =>
      _DesignSystemPlaygroundScreenState();
}

class _DesignSystemPlaygroundScreenState
    extends State<DesignSystemPlaygroundScreen> {
  String _selectedRole = 'Parent';
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    final activeTheme = _isDark ? AppTheme.dark : AppTheme.light;

    return Theme(
      data: activeTheme,
      child: Builder(
        builder: (themedContext) {
          final breakpoint = AppBreakpoints.of(themedContext);

          return Scaffold(
            appBar: AppBar(
              title: const Text('Design System Playground'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.light_mode_outlined, size: 18),
                      Switch(
                        value: _isDark,
                        onChanged: (value) => setState(() => _isDark = value),
                      ),
                      const Icon(Icons.dark_mode_outlined, size: 18),
                    ],
                  ),
                ),
              ],
            ),
            body: SingleChildScrollView(
              child: ResponsiveContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Brand Colors',
                          style:
                              Theme.of(themedContext).textTheme.headlineMedium,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppBadge(
                          label: 'Viewport: ${breakpoint.name}',
                          variant: AppBadgeVariant.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        _ColorSwatchChip(
                          label: 'Primary',
                          color: AppColors.primary,
                        ),
                        _ColorSwatchChip(
                          label: 'Secondary',
                          color: AppColors.secondary,
                        ),
                        _ColorSwatchChip(
                          label: 'Supporting',
                          color: AppColors.supporting,
                        ),
                        _ColorSwatchChip(
                          label: 'Surface',
                          color: AppColors.surface,
                        ),
                        _ColorSwatchChip(
                          label: 'Accent',
                          color: AppColors.accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Typography Scale',
                      style: Theme.of(themedContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Display Large (36 ExtraBold)',
                            style:
                                Theme.of(themedContext).textTheme.displayLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Headline Medium (22 SemiBold)',
                            style: Theme.of(themedContext)
                                .textTheme
                                .headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Title Large (18 SemiBold)',
                            style: Theme.of(themedContext).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Body Medium (14 Regular) — Plus Jakarta Sans',
                            style: Theme.of(themedContext).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Body Small (12 Regular)',
                            style: Theme.of(themedContext).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Buttons & Badges',
                      style: Theme.of(themedContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      title: 'Actions & Statuses',
                      subtitle:
                          'Primary, Secondary, Outlined, and semantic badges',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppSpacing.md,
                            runSpacing: AppSpacing.md,
                            children: [
                              PrimaryButton(
                                label: 'Primary Action',
                                icon: Icons.check,
                                onPressed: () {},
                              ),
                              SecondaryButton(
                                label: 'Secondary Action',
                                icon: Icons.star_outline,
                                onPressed: () {},
                              ),
                              AppOutlinedButton(
                                label: 'Open Dialog',
                                icon: Icons.open_in_new,
                                onPressed: () => AppDialog.show<void>(
                                  themedContext,
                                  title: 'Sample Dialog',
                                  content: const Text(
                                    'This dialog uses centralized design tokens.',
                                  ),
                                  actions: [
                                    PrimaryButton(
                                      label: 'Close',
                                      onPressed: () =>
                                          Navigator.of(themedContext).pop(),
                                    ),
                                  ],
                                ),
                              ),
                              AppOutlinedButton(
                                label: 'Open Sheet',
                                onPressed: () => AppBottomSheet.show<void>(
                                  themedContext,
                                  title: 'Sample Bottom Sheet',
                                  child: const Text(
                                    'Bottom sheet powered by AppBottomSheet.',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              AppBadge(label: 'Brand'),
                              AppBadge(
                                label: 'Verified',
                                variant: AppBadgeVariant.success,
                              ),
                              AppBadge(
                                label: 'Pending',
                                variant: AppBadgeVariant.warning,
                              ),
                              AppBadge(
                                label: 'Rejected',
                                variant: AppBadgeVariant.error,
                              ),
                              AppBadge(
                                label: 'Info',
                                variant: AppBadgeVariant.info,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Inputs',
                      style: Theme.of(themedContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        children: [
                          const AppTextField(
                            label: 'Email Address',
                            hintText: 'parent@hometutorly.com',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const AppPasswordField(),
                          const SizedBox(height: AppSpacing.md),
                          AppDropdown<String>(
                            label: 'Role',
                            value: _selectedRole,
                            items: const [
                              DropdownMenuItem(
                                value: 'Parent',
                                child: Text('Parent'),
                              ),
                              DropdownMenuItem(
                                value: 'Teacher',
                                child: Text('Teacher'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedRole = value);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Data Table',
                      style: Theme.of(themedContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const AppDataTable(
                      columns: [
                        DataColumn(label: Text('Component')),
                        DataColumn(label: Text('Category')),
                        DataColumn(label: Text('Status')),
                      ],
                      rows: [
                        DataRow(
                          cells: [
                            DataCell(Text('PrimaryButton')),
                            DataCell(Text('Actions')),
                            DataCell(
                              AppBadge(
                                label: 'Ready',
                                variant: AppBadgeVariant.success,
                              ),
                            ),
                          ],
                        ),
                        DataRow(
                          cells: [
                            DataCell(Text('AppPasswordField')),
                            DataCell(Text('Inputs')),
                            DataCell(
                              AppBadge(
                                label: 'Ready',
                                variant: AppBadgeVariant.success,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'States & Loaders',
                      style: Theme.of(themedContext).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const AppCard(
                      child: Column(
                        children: [
                          AppLoader(message: 'Loading sample data...'),
                          Divider(height: AppSpacing.xxl),
                          AppEmptyState(
                            title: 'No items yet',
                            message: 'Items will appear here once created.',
                          ),
                          Divider(height: AppSpacing.xxl),
                          AppErrorState(
                            title: 'Connection issue',
                            message: 'Unable to reach the server right now.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  const _ColorSwatchChip({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: themeExt.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: themeExt.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: themeExt.border),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
