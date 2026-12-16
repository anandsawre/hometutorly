import 'package:flutter/material.dart';

import '../components/app_buttons.dart';
import '../components/app_card.dart';
import '../components/app_data_table.dart';
import '../components/app_indicators.dart';
import '../components/app_inputs.dart';
import '../components/app_overlays.dart';
import '../components/app_states.dart';
import '../components/responsive_container.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_layout_tokens.dart';
import '../tokens/app_typography.dart';

/// Interactive showcase of Home Tutorly design tokens and components.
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design System Playground'),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Brand Colors', style: AppTypography.headlineMedium),
              const SizedBox(height: AppSpacing.md),
              const Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  _ColorSwatchChip(label: 'Primary', color: AppColors.primary),
                  _ColorSwatchChip(
                    label: 'Secondary',
                    color: AppColors.secondary,
                  ),
                  _ColorSwatchChip(
                    label: 'Supporting',
                    color: AppColors.supporting,
                  ),
                  _ColorSwatchChip(label: 'Surface', color: AppColors.surface),
                  _ColorSwatchChip(label: 'Accent', color: AppColors.accent),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text(
                'Buttons & Badges',
                style: AppTypography.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                title: 'Actions & Statuses',
                subtitle: 'Primary, Secondary, and semantic badges',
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
                          icon: Icons.open_in_new,
                          onPressed: () => AppDialog.show<void>(
                            context,
                            title: 'Sample Dialog',
                            content: const Text(
                              'This dialog uses centralized design tokens.',
                            ),
                            actions: [
                              PrimaryButton(
                                label: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        SecondaryButton(
                          label: 'Open Sheet',
                          onPressed: () => AppBottomSheet.show<void>(
                            context,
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
              const Text('Inputs', style: AppTypography.headlineMedium),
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
              const Text('Data Table', style: AppTypography.headlineMedium),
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
                      DataCell(Text('AppDataTable')),
                      DataCell(Text('Data Display')),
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
              const Text(
                'States & Loaders',
                style: AppTypography.headlineMedium,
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
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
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
              border: Border.all(color: AppColors.border),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(label, style: AppTypography.bodyMedium),
        ],
      ),
    );
  }
}
