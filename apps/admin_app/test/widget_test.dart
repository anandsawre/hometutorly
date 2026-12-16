import 'package:admin_app/app/app.dart';
import 'package:admin_app/core/config_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

void main() {
  EnvConfig buildTestConfig() => EnvConfig.validated(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://test.supabase.co',
        supabaseAnonKey: 'test-anon-key',
      );

  testWidgets('AdminApp renders header navigation on desktop and navigates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(buildTestConfig()),
        ],
        child: const AdminApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Overview'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Admin Overview')));
    expect(
      theme.textTheme.bodyMedium?.fontFamily,
      contains(AppTypography.fontFamily),
    );
    expect(find.byTooltip('Navigation Menu'), findsNothing);

    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();
    expect(find.text('Users Module'), findsOneWidget);
  });

  testWidgets('AdminApp adapts header navigation for mobile screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(buildTestConfig()),
        ],
        child: const AdminApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Navigation Menu'), findsOneWidget);
  });
}
