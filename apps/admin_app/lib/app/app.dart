import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/admin_router.dart';
import 'theme/admin_theme.dart';

/// Root widget for the Home Tutorly Admin Application.
class AdminApp extends ConsumerWidget {
  /// Creates an [AdminApp].
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);

    return MaterialApp.router(
      title: 'Home Tutorly Admin',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.light,
      darkTheme: AdminTheme.dark,
      routerConfig: router,
    );
  }
}
