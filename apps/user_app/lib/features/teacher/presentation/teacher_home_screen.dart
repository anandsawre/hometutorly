import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../../shared/widgets/user_shell_scaffold.dart';

/// Foundation home screen for the Teacher role.
class TeacherHomeScreen extends StatelessWidget {
  /// Creates a [TeacherHomeScreen].
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserShellScaffold(
      title: 'Teacher Home',
      roleLabel: 'Teacher',
      body: AppCard(
        title: 'Teacher Workspace Foundation',
        subtitle: 'Ready for upcoming Teacher feature modules',
        child: AppEmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Teacher Dashboard',
          message:
              'Verification, availability, and student matching modules will be built here.',
        ),
      ),
    );
  }
}
