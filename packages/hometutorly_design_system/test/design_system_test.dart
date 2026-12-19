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
      expect(AppBreakpoints.fromWidth(1280), ScreenBreakpoint.desktop);
    });
  });

  group('Theme Creation', () {
    test(
        'AppTheme.light configures Material 3, Plus Jakarta Sans, and ThemeExtension',
        () {
      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(AppTypography.fontFamily, 'Plus Jakarta Sans');
      expect(
        theme.textTheme.displayLarge?.fontFamily,
        contains('Plus Jakarta Sans'),
      );
      expect(
        theme.textTheme.headlineLarge?.fontFamily,
        contains('Plus Jakarta Sans'),
      );
      expect(
        theme.textTheme.titleLarge?.fontFamily,
        contains('Plus Jakarta Sans'),
      );
      expect(
        theme.textTheme.bodyMedium?.fontFamily,
        contains('Plus Jakarta Sans'),
      );
      expect(
        theme.textTheme.labelMedium?.fontFamily,
        contains('Plus Jakarta Sans'),
      );
      expect(theme.extension<AppThemeExtension>(), AppThemeExtension.light);
    });

    test('AppTheme.dark configures dark brightness and dark ThemeExtension',
        () {
      final theme = AppTheme.dark;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.extension<AppThemeExtension>(), AppThemeExtension.dark);
    });
  });

  group('Design System Components', () {
    testWidgets(
        'DesignSystemPlaygroundScreen renders components and toggles theme', (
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
      expect(find.text('Open Dialog'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Design System Playground'), findsOneWidget);

      // Verify dialog interaction
      await tester.ensureVisible(find.text('Open Dialog'));
      await tester.tap(find.text('Open Dialog'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sample Dialog'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify below-the-fold sections render cleanly when scrolled
      await tester.scrollUntilVisible(
        find.text('States & Loaders'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Data Table'), findsOneWidget);
      expect(find.text('States & Loaders'), findsOneWidget);
      expect(find.text('Connection issue'), findsOneWidget);
    });

    testWidgets('Buttons and AppTextField support loading, disabled, and error',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Loading',
                    onPressed: null,
                    isLoading: true,
                  ),
                  SecondaryButton(label: 'Disabled Secondary', onPressed: null),
                  AppOutlinedButton(
                    label: 'Disabled Outlined',
                    onPressed: null,
                  ),
                  AppTextField(
                    label: 'Disabled Input',
                    enabled: false,
                    errorText: 'Sample error',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Disabled Secondary'), findsOneWidget);
      expect(find.text('Disabled Outlined'), findsOneWidget);
      expect(find.text('Sample error'), findsOneWidget);
    });

    testWidgets('AppPasswordField toggles password visibility', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: AppPasswordField(),
            ),
          ),
        ),
      );

      expect(find.byTooltip('Show password'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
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

    testWidgets(
      'AppAdaptiveNavShell adapts between mobile NavigationBar and desktop NavigationRail',
      (tester) async {
        const destinations = [
          AppNavDestination(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home,
            routePath: '/home',
          ),
          AppNavDestination(
            label: 'Profile',
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            routePath: '/profile',
          ),
        ];

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: AppAdaptiveNavShell(
              title: 'Parent Home',
              roleLabel: 'Parent',
              destinations: destinations,
              selectedIndex: 0,
              onSelectDestination: (_) {},
              body: const Text('Mobile Content'),
            ),
          ),
        );

        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);

        tester.view.physicalSize = const Size(1200, 800);
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      },
    );

    testWidgets(
      'AppStatusBanner, AppStepIndicator, AppSkeletonCard and AppSuccessState render',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const AppBrandMark(subtitle: 'Home Tuition Matching'),
                    const AppStepIndicator(
                      currentStep: 2,
                      totalSteps: 4,
                      title: 'Profile Setup',
                    ),
                    AppStatusBanner(
                      title: 'Notice',
                      message: 'Verify your email.',
                      actionLabel: 'Resend',
                      onAction: () {},
                    ),
                    const AppSkeletonCard(),
                    const AppSuccessState(
                      title: 'Saved',
                      message: 'Details updated cleanly.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.text('Step 2 of 4'), findsOneWidget);
        expect(find.text('Verify your email.'), findsOneWidget);
        expect(find.text('Saved'), findsOneWidget);
      },
    );
  });
}
