import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Standard fallback page when a GoRouter route cannot be resolved.
class RouterErrorScreen extends StatelessWidget {
  /// Creates a [RouterErrorScreen].
  const RouterErrorScreen({
    required this.error,
    super.key,
    this.fallbackRoute = '/',
  });

  /// Routing error raised by [GoRouter].
  final Exception? error;

  /// Route navigated to when the user taps the home button.
  final String fallbackRoute;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: AppErrorState(
        title: 'We could not find that page',
        message: error?.toString() ?? 'The requested route does not exist.',
        retryLabel: 'Go Home',
        onRetry: () => context.go(fallbackRoute),
      ),
    );
  }
}
