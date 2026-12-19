import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';

/// Animated shimmer-free pulse box used for loading skeleton placeholders.
class AppSkeletonBox extends StatefulWidget {
  /// Creates an [AppSkeletonBox].
  const AppSkeletonBox({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = AppRadius.sm,
  });

  /// Box width; defaults to expanding to available parent width.
  final double width;

  /// Box height in logical pixels.
  final double height;

  /// Corner radius for the placeholder block.
  final double borderRadius;

  @override
  State<AppSkeletonBox> createState() => _AppSkeletonBoxState();
}

class _AppSkeletonBoxState extends State<AppSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          themeExt.divider,
          themeExt.border,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color ?? themeExt.divider,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Skeleton card mimicking [AppCard] while content loads.
class AppSkeletonCard extends StatelessWidget {
  /// Creates an [AppSkeletonCard].
  const AppSkeletonCard({super.key, this.lines = 3});

  /// Number of placeholder content lines below the card header.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Semantics(
      label: 'Loading content',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: themeExt.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: themeExt.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(child: AppSkeletonBox(height: 18)),
                SizedBox(width: AppSpacing.xl),
                AppSkeletonBox(
                  width: 72,
                  height: 22,
                  borderRadius: AppRadius.full,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < lines; i++) ...[
              AppSkeletonBox(
                width: i == lines - 1 ? 180 : double.infinity,
                height: 14,
              ),
              if (i < lines - 1) const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

/// Vertical stack of [AppSkeletonCard] placeholders for feed/list views.
class AppSkeletonList extends StatelessWidget {
  /// Creates an [AppSkeletonList].
  const AppSkeletonList({super.key, this.itemCount = 3});

  /// Number of skeleton cards to render.
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          const AppSkeletonCard(),
          if (i < itemCount - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
