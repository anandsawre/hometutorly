import 'package:flutter/material.dart';

/// Shadow tokens for Home Tutorly surfaces.
abstract final class AppShadows {
  /// Subtle shadow for cards.
  static const List<BoxShadow> sm = [
    BoxShadow(
      color: Color(0x0D1A161F),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  /// Medium shadow for elevated containers and popovers.
  static const List<BoxShadow> md = [
    BoxShadow(
      color: Color(0x141A161F),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  /// Large shadow for dialogs and floating panels.
  static const List<BoxShadow> lg = [
    BoxShadow(
      color: Color(0x1F1A161F),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
