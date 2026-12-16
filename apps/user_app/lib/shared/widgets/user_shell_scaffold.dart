import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

/// Foundation shell scaffold for Parent and Teacher screens.
class UserShellScaffold extends StatelessWidget {
  /// Creates a [UserShellScaffold].
  const UserShellScaffold({
    required this.title,
    required this.roleLabel,
    required this.body,
    super.key,
  });

  /// Screen title shown in the app bar.
  final String title;

  /// Active role badge label (e.g. "Parent" or "Teacher").
  final String roleLabel;

  /// Main screen body.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(title, style: AppTypography.titleLarge),
            const SizedBox(width: AppSpacing.sm),
            AppBadge(label: roleLabel),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Design System Playground',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => context.push(SharedRoutePaths.designSystem),
          ),
          IconButton(
            tooltip: 'Back to Sign In',
            icon: const Icon(Icons.logout_outlined),
            onPressed: () => context.go(SharedRoutePaths.signIn),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(child: body),
      ),
    );
  }
}
