import 'package:flutter/material.dart';

import '../spacing/app_spacing.dart';
import '../tokens/app_dimensions.dart';
import 'app_breakpoints.dart';

/// Constrains child content to [maxWidth] with responsive horizontal padding.
class ResponsiveContainer extends StatelessWidget {
  /// Creates a [ResponsiveContainer].
  const ResponsiveContainer({
    required this.child,
    super.key,
    this.maxWidth = AppDimensions.maxContentWidth,
    this.padding,
  });

  /// Content rendered inside the constrained container.
  final Widget child;

  /// Maximum width on large screens.
  final double maxWidth;

  /// Optional custom padding; defaults to breakpoint-aware horizontal padding.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final defaultHorizontal = AppBreakpoints.isMobile(width)
        ? AppSpacing.lg
        : AppBreakpoints.isTablet(width)
            ? AppSpacing.xl
            : AppSpacing.xxl;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: defaultHorizontal,
                vertical: AppSpacing.lg,
              ),
          child: child,
        ),
      ),
    );
  }
}
