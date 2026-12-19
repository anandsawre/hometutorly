import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import 'user_shell_scaffold.dart';

/// Shared Milestone 3A placeholder shell for destinations scheduled in
/// Milestones 3B–3E, preventing dead routes while staying strictly honest about
/// module completion status.
class RoleModulePreviewScreen extends StatelessWidget {
  /// Creates a [RoleModulePreviewScreen].
  const RoleModulePreviewScreen({
    required this.title,
    required this.roleLabel,
    required this.activeRoutePath,
    required this.milestoneTag,
    required this.description,
    required this.icon,
    super.key,
    this.primaryActionLabel,
    this.primaryActionRoute,
  });

  /// Screen bar and header title.
  final String title;

  /// Role shell (`Parent` or `Teacher`).
  final String roleLabel;

  /// Active route path for highlighting the current tab.
  final String activeRoutePath;

  /// Upcoming milestone indicator label (e.g. `Milestone 3B`).
  final String milestoneTag;

  /// Honest summary of what will live on this screen.
  final String description;

  /// Leading icon in the empty-state preview.
  final IconData icon;

  /// Optional navigation button label (e.g. jumping to an already live route).
  final String? primaryActionLabel;

  /// Optional destination route path when [primaryActionLabel] is tapped.
  final String? primaryActionRoute;

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: title,
      roleLabel: roleLabel,
      activeRoutePath: activeRoutePath,
      body: AppCard(
        title: title,
        subtitle: 'Scheduled module ($milestoneTag)',
        trailing: AppBadge(
          label: milestoneTag,
          variant: AppBadgeVariant.info,
        ),
        child: AppEmptyState(
          icon: icon,
          title: '$title Coming in $milestoneTag',
          message: description,
          actionLabel: primaryActionLabel,
          onAction: primaryActionRoute != null
              ? () => context.go(primaryActionRoute!)
              : null,
        ),
      ),
    );
  }
}
