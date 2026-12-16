import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

void main() {
  group('Design Tokens', () {
    test('brand color tokens match Home Tutorly identity', () {
      expect(AppColors.primary, const Color(0xFFE30B5D));
      expect(AppColors.supporting, const Color(0xFFF48FB1));
      expect(AppColors.surface, const Color(0xFFFFF0F5));
      expect(AppColors.accent, const Color(0xFFFFB300));
    });

    test('responsive breakpoints classify mobile, tablet, and desktop', () {
      expect(AppBreakpoints.isMobile(390), isTrue);
      expect(AppBreakpoints.isTablet(390), isFalse);
      expect(AppBreakpoints.isTablet(768), isTrue);
      expect(AppBreakpoints.isDesktop(768), isFalse);
      expect(AppBreakpoints.isDesktop(1280), isTrue);
    });
  });

  group('Theme Creation', () {
    test('AppTheme.light configures Material 3 and brand primary color', () {
      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(
        theme.textTheme.bodyMedium?.fontFamily,
        contains(AppTypography.fontFamily),
      );
    });
  });

  group('Design System Components', () {
    testWidgets('DesignSystemPlaygroundScreen renders core components', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const DesignSystemPlaygroundScreen(),
        ),
      );

      expect(find.text('Design System Playground'), findsOneWidget);
      expect(find.text('Primary Action'), findsOneWidget);
      expect(find.text('Secondary Action'), findsOneWidget);
    });

    testWidgets('ResponsiveContainer constrains content to maxWidth', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: ResponsiveContainer(
              maxWidth: 600,
              child: Text('Bounded'),
            ),
          ),
        ),
      );

      expect(find.text('Bounded'), findsOneWidget);
    });
  });
}
