import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Session-scoped theme mode preference controlled from App Settings.
///
/// Defaults to [ThemeMode.system] to match initial [MaterialApp.router] behavior.
final appThemeModeProvider =
    StateProvider<ThemeMode>((ref) => ThemeMode.system);
