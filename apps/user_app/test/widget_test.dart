import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:user_app/app/app.dart';
import 'package:user_app/core/config_provider.dart';

void main() {
  EnvConfig buildTestConfig() => EnvConfig.validated(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://test.supabase.co',
        supabaseAnonKey: 'test-anon-key',
      );

  test('shared models package resolves UserRole', () {
    expect(UserRole.values, containsAll([UserRole.parent, UserRole.teacher]));
  });

  testWidgets('UserApp initializes and navigates between Parent and Teacher', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(buildTestConfig()),
        ],
        child: const UserApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home Tutorly'), findsOneWidget);
    expect(find.text('Continue as Parent'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Home Tutorly')));
    expect(
      theme.textTheme.bodyMedium?.fontFamily,
      contains(AppTypography.fontFamily),
    );

    await tester.tap(find.text('Continue as Parent'));
    await tester.pumpAndSettle();
    expect(find.text('Parent Dashboard'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to Sign In'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Teacher'));
    await tester.pumpAndSettle();
    expect(find.text('Teacher Dashboard'), findsOneWidget);
  });
}
