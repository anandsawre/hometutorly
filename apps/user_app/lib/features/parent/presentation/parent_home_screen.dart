import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../../shared/widgets/user_shell_scaffold.dart';

/// Foundation home screen for the Parent role.
class ParentHomeScreen extends StatelessWidget {
  /// Creates a [ParentHomeScreen].
  const ParentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserShellScaffold(
      title: 'Parent Home',
      roleLabel: 'Parent',
      body: AppCard(
        title: 'Parent Workspace Foundation',
        subtitle: 'Ready for upcoming Parent feature modules',
        child: AppEmptyState(
          icon: Icons.school_outlined,
          title: 'Parent Dashboard',
          message:
              'Tutor discovery, requests, and booking modules will be built here.',
        ),
      ),
    );
  }
}
