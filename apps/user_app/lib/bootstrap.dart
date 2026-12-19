import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import 'app/app.dart';
import 'core/config_provider.dart';
import 'core/error_handler.dart';

/// Initializes dependencies and launches the Home Tutorly User App.
Future<void> bootstrap({
  EnvConfig? overrideConfig,
  EnvConfig Function()? configLoader,
  bool initializeSupabase = true,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  const logger = AppLogger('UserAppBootstrap');

  EnvConfig config;
  try {
    config = overrideConfig ?? (configLoader ?? EnvConfig.fromDartDefine)();
  } on ConfigurationException catch (error, stackTrace) {
    logger.error('Configuration error during bootstrap', error, stackTrace);
    runApp(_ConfigurationErrorApp(message: error.message));
    return;
  }

  AppErrorHandler.install(logger: logger);

  if (initializeSupabase) {
    await SupabaseInitializer.initialize(config, logger: logger);
  }

  runApp(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(config),
      ],
      child: const UserApp(),
    ),
  );
}

class _ConfigurationErrorApp extends StatelessWidget {
  const _ConfigurationErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Tutorly — Configuration Error',
      theme: AppTheme.light,
      home: Scaffold(
        body: AppErrorState(
          title: 'Application Configuration Error',
          message: message,
        ),
      ),
    );
  }
}
