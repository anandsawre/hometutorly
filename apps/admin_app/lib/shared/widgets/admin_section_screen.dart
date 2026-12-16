import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import 'admin_header_shell.dart';

/// Reusable foundation screen for upcoming Admin feature sections.
class AdminSectionScreen extends StatelessWidget {
  /// Creates an [AdminSectionScreen].
  const AdminSectionScreen({
    required this.title,
    required this.currentRoute,
    required this.description,
    super.key,
  });

  /// Section title.
  final String title;

  /// Active route path for header highlighting.
  final String currentRoute;

  /// Brief description of the planned module.
  final String description;

  @override
  Widget build(BuildContext context) {
    return AdminHeaderShell(
      currentRoute: currentRoute,
      body: AppCard(
        title: title,
        subtitle: 'Feature module foundation',
        trailing: const AppBadge(
          label: 'Planned',
          variant: AppBadgeVariant.info,
        ),
        child: AppEmptyState(
          title: '$title Module',
          message: description,
        ),
      ),
    );
  }
}
