import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../../app/router/admin_router.dart';
import '../../../shared/widgets/admin_header_shell.dart';

/// Foundation dashboard screen for the Home Tutorly Admin App.
class DashboardScreen extends StatelessWidget {
  /// Creates a [DashboardScreen].
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminHeaderShell(
      currentRoute: AdminRoutePaths.dashboard,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Admin Overview', style: AppTypography.headlineMedium),
          SizedBox(height: AppSpacing.xs),
          Text(
            'Foundation shell with responsive header-based navigation.',
            style: AppTypography.bodySmall,
          ),
          SizedBox(height: AppSpacing.xl),
          AppCard(
            title: 'Foundation Status',
            subtitle: 'Monorepo, Design System, and Supabase wiring ready',
            trailing: AppBadge(
              label: 'Ready',
              variant: AppBadgeVariant.success,
            ),
            child: AppEmptyState(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Admin Modules Pending Feature Phase',
              message:
                  'Metrics, verification queues, and operational tables will be '
                  'added once backend schemas are approved.',
            ),
          ),
        ],
      ),
    );
  }
}
