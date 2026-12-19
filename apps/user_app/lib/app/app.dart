import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/application/app_preferences_provider.dart';
import 'router/user_router.dart';
import 'theme/user_theme.dart';

/// Root widget for the Home Tutorly User Application.
class UserApp extends ConsumerWidget {
  /// Creates a [UserApp].
  const UserApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(userRouterProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    return MaterialApp.router(
      title: 'Home Tutorly',
      debugShowCheckedModeBanner: false,
      theme: UserTheme.light,
      darkTheme: UserTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
