import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// Standard modal dialog wrapper styled with Home Tutorly tokens.
class AppDialog extends StatelessWidget {
  /// Creates an [AppDialog].
  const AppDialog({
    required this.title,
    required this.content,
    super.key,
    this.actions = const [],
  });

  /// Dialog title.
  final String title;

  /// Dialog body widget.
  final Widget content;

  /// Action buttons rendered at the bottom of the dialog.
  final List<Widget> actions;

  /// Displays an [AppDialog] using [showDialog].
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget content,
    List<Widget> actions = const [],
  }) {
    return showDialog<T>(
      context: context,
      builder: (_) => AppDialog(
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return AlertDialog(
      backgroundColor: themeExt.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      title: Text(
        title,
        style: AppTypography.titleLarge.copyWith(color: themeExt.textPrimary),
      ),
      content: content,
      actions: actions,
    );
  }
}

/// Standard modal bottom sheet wrapper styled with Home Tutorly tokens.
class AppBottomSheet extends StatelessWidget {
  /// Creates an [AppBottomSheet].
  const AppBottomSheet({
    required this.child,
    super.key,
    this.title,
  });

  /// Optional sheet header title.
  final String? title;

  /// Sheet body widget.
  final Widget child;

  /// Displays an [AppBottomSheet] using [showModalBottomSheet].
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? title,
  }) {
    final themeExt = context.appTheme;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: themeExt.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (_) => AppBottomSheet(title: title, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: themeExt.border,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                title!,
                style: AppTypography.titleLarge.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}
