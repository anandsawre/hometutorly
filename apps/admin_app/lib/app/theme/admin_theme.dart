import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Theme configuration for the Home Tutorly Admin Application.
abstract final class AdminTheme {
  /// Light theme derived from the centralized [AppTheme].
  static ThemeData get light => AppTheme.light;

  /// Dark theme derived from the centralized [AppTheme].
  static ThemeData get dark => AppTheme.dark;
}
