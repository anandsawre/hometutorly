import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/parent/application/parent_phase3_providers.dart';
import 'package:user_app/features/parent/application/parent_providers.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/parent/presentation/parent_requirement_detail_screen.dart';

const _qaOutRoot = '../../docs/visual-qa/phase-4a';

const _viewports = <(String, Size)>[
  ('360x800', Size(360, 800)),
  ('393x852', Size(393, 852)),
  ('430x932', Size(430, 932)),
];

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

class _FakeUserNotifier extends CurrentAppUserNotifier {
  _FakeUserNotifier(this._user);

  final AppUser? _user;

  @override
  AppUser? build() => _user;

  @override
  Future<AppUser?> refresh() async => state;
}

const _parentUser = AppUser(
  id: 'parent-4a',
  fullName: 'Ananya Verma',
  email: 'ananya@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

final _sampleReq = TuitionRequirement(
  id: 'req-4a-1',
  parentId: 'parent-4a',
  addressId: 'addr-1',
  studentGrade: 'Class 10',
  board: 'CBSE',
  status: RequirementStatus.open,
  budgetMin: 2000,
  budgetMax: 3000,
  sessionsPerWeek: 4,
  subjects: const ['Mathematics', 'Science'],
  addressSummary: 'Vidhyadhar Nagar, Jaipur',
  notes: 'Need a patient and experienced tutor.',
  createdAt: DateTime.utc(2026, 12, 12, 4, 11),
  updatedAt: DateTime.utc(2026, 12, 12, 6, 30),
  preferences: const TuitionPreferences(
    mode: 'home',
    preferredGender: 'any',
    preferredDays: [1, 2, 4, 5],
    preferredTimeSlot: 'Evening (5:00 PM – 9:00 PM)',
  ),
);

const _sampleMatches = <ParentMatchSummary>[
  ParentMatchSummary(
    matchId: 'm-1',
    requirementId: 'req-4a-1',
    teacherId: 't-1',
    status: 'proposed',
    requirementGrade: 'Class 10',
    requirementSubjects: ['Mathematics', 'Science'],
    teacherSummary: ApprovedTeacherListing(
      teacherId: 't-1',
      fullName: 'Vikram Mehta',
      baseCity: 'Jaipur',
    ),
  ),
];

Future<void> _loadFonts() async {
  const fontDir = '../../packages/hometutorly_design_system/assets/fonts';
  const files = <String>[
    '$fontDir/PlusJakartaSans-Regular.ttf',
    '$fontDir/PlusJakartaSans-Medium.ttf',
    '$fontDir/PlusJakartaSans-SemiBold.ttf',
    '$fontDir/PlusJakartaSans-Bold.ttf',
    '$fontDir/PlusJakartaSans-ExtraBold.ttf',
  ];

  for (final family in const <String>[
    'Plus Jakarta Sans',
    'packages/hometutorly_design_system/Plus Jakarta Sans',
  ]) {
    final loader = FontLoader(family);
    for (final path in files) {
      final bytes = await File(path).readAsBytes();
      loader.addFont(
        Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(bytes)),
        ),
      );
    }
    await loader.load();
  }

  const materialIconsPath =
      r'C:\src\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf';
  final iconFile = File(materialIconsPath);
  if (await iconFile.exists()) {
    final iconBytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(iconBytes)),
        ),
      );
    await iconLoader.load();
  }
}

Widget _wrapScreen({GlobalKey? key}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
      parentRequirementDetailProvider.overrideWith(
        (_, __) async => _sampleReq,
      ),
      parentMatchesProvider.overrideWith((_) async => _sampleMatches),
      savedTutorIdsProvider.overrideWith(
        (_) => SavedTutorIdsNotifier(const {'t-1', 't-2'}),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: UserTheme.light,
      home: key != null
          ? RepaintBoundary(
              key: key,
              child: const ParentRequirementDetailScreen(
                requirementId: 'req-4a-1',
              ),
            )
          : const ParentRequirementDetailScreen(requirementId: 'req-4a-1'),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('Phase 4A Requirement Details shows real stats & switches 4 tabs',
      (tester) async {
    await tester.pumpWidget(_wrapScreen());
    await tester.pumpAndSettle();

    expect(find.text('Requirement Details'), findsOneWidget);
    expect(find.text('Requirement Information'), findsOneWidget);
    expect(find.text('Class & Subjects'), findsOneWidget);
    expect(find.text('Additional Note'), findsOneWidget);
    expect(find.text('Pause Request'), findsOneWidget);
    expect(find.text('Mark as Closed'), findsOneWidget);
    // Confirm zero fabricated reference sample values appear.
    expect(find.textContaining('Paharpur'), findsNothing);
    expect(find.text('86'), findsNothing);

    await tester.ensureVisible(find.text('Matched Tutors (1)'));
    await tester.tap(find.text('Matched Tutors (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Vikram Mehta'), findsOneWidget);

    await tester.ensureVisible(find.text('Messages'));
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.text('Requirement Messages'), findsOneWidget);

    await tester.ensureVisible(find.text('Activity'));
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Requirement Activity'), findsOneWidget);
  });

  for (final (label, size) in _viewports) {
    testWidgets('Capture Ref 19 Requirement Details @ $label', (tester) async {
      await tester.binding.setSurfaceSize(size);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final key = GlobalKey();
      await tester.pumpWidget(_wrapScreen(key: key));
      await tester.pumpAndSettle(const Duration(milliseconds: 250));

      expect(tester.takeException(), isNull, reason: 'No overflow at $label');

      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final bytes = data!.buffer.asUint8List();
        final outFile = File('$_qaOutRoot/19_requirement_details_$label.png');
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(bytes);
        expect(bytes.length, greaterThan(5000));
      });
    });
  }
}
