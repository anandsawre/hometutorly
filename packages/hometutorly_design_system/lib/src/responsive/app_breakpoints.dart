import 'package:flutter/widgets.dart';

/// Responsive device size categories.
enum ScreenBreakpoint {
  /// Compact mobile viewport (< 600dp).
  mobile,

  /// Medium tablet viewport (600dp - 1023dp).
  tablet,

  /// Expanded desktop viewport (>= 1024dp).
  desktop,
}

/// Responsive layout breakpoints and viewport helpers.
abstract final class AppBreakpoints {
  /// Upper bound for mobile screens (< 600dp).
  static const double mobile = 600;

  /// Upper bound for tablet screens (600dp - 1023dp).
  static const double tablet = 1024;

  /// Desktop threshold (>= 1024dp).
  static const double desktop = 1024;

  /// Returns `true` when [width] is mobile-sized.
  static bool isMobile(double width) => width < mobile;

  /// Returns `true` when [width] is tablet-sized.
  static bool isTablet(double width) => width >= mobile && width < desktop;

  /// Returns `true` when [width] is desktop-sized.
  static bool isDesktop(double width) => width >= desktop;

  /// Resolves the [ScreenBreakpoint] for a given viewport [width].
  static ScreenBreakpoint fromWidth(double width) {
    if (isMobile(width)) return ScreenBreakpoint.mobile;
    if (isTablet(width)) return ScreenBreakpoint.tablet;
    return ScreenBreakpoint.desktop;
  }

  /// Resolves the [ScreenBreakpoint] from [BuildContext] media query width.
  static ScreenBreakpoint of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);
}
