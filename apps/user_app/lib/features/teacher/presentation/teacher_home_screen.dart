import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Home screen for the Teacher role with entry into assigned matches and
/// parent-contact unlock.
class TeacherHomeScreen extends StatelessWidget {
  /// Creates a [TeacherHomeScreen].
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Teacher Home',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherHome,
      body: AppCard(
        title: 'Teacher Workspace',
        subtitle: 'Assigned tuition matches and verified contact unlocks',
        child: AppEmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Teacher Dashboard',
          message:
              'Review assigned tuition matches and securely unlock parent contact details via Razorpay.',
          actionLabel: 'View Matched Requirements',
          onAction: () => context.push(UserRoutePaths.teacherMatches),
        ),
      ),
    );
  }
}
