import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

void main() {
  group('Enums serialization', () {
    test('UT-01: UserRole round-trips parent, teacher, admin, super_admin', () {
      const user = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'admin@test.local',
        roles: [
          UserRole.parent,
          UserRole.teacher,
          UserRole.admin,
          UserRole.superAdmin,
        ],
        activeUserRole: UserRole.parent,
      );

      final json = user.toJson();
      expect(json['roles'], ['parent', 'teacher', 'admin', 'super_admin']);
      expect(json['active_user_role'], 'parent');

      final decoded = AppUser.fromJson(json);
      expect(decoded.roles, user.roles);
      expect(decoded.activeUserRole, UserRole.parent);
    });

    test('AccountStatus and VerificationStatus serialize in snake_case', () {
      final profile = TeacherProfile.fromJson(const {
        'user_id': '33333333-3333-3333-3333-333333333333',
        'verification_status': 'resubmission_required',
        'service_radius_km': 15,
        'is_accepting_students': false,
      });

      expect(
        profile.verificationStatus,
        VerificationStatus.resubmissionRequired,
      );
      expect(profile.serviceRadiusKm, 15);
      expect(profile.isAcceptingStudents, isFalse);

      final pendingUser = AppUser.fromJson(const {
        'id': '22222222-2222-2222-2222-222222222222',
        'email': 'pending@test.local',
        'status': 'pending_verification',
      });
      expect(pendingUser.status, AccountStatus.pendingVerification);
    });
  });

  group('AppUser phone OTP and contact invariants', () {
    test('UT-02: Phone OTP user deserializes with nullable email', () {
      final user = AppUser.fromJson(const {
        'id': '11111111-1111-1111-1111-111111111111',
        'email': null,
        'phone': '+919800000001',
        'full_name': 'Phone Parent',
        'status': 'active',
        'roles': ['parent'],
      });

      expect(user.email, isNull);
      expect(user.phone, '+919800000001');
      expect(user.fullName, 'Phone Parent');
      expect(user.hasContactIdentifier, isTrue);
    });

    test('hasContactIdentifier is false when both email and phone missing', () {
      const user = AppUser(id: '11111111-1111-1111-1111-111111111111');
      expect(user.hasContactIdentifier, isFalse);
    });
  });

  group('Deterministic UserApp & AdminApp role resolution', () {
    test('UT-03: Suspended/deactivated user is blocked from both apps', () {
      const suspended = AppUser(
        id: '55555555-5555-5555-5555-555555555555',
        phone: '+919800000005',
        status: AccountStatus.suspended,
        roles: [UserRole.teacher, UserRole.superAdmin],
        activeUserRole: UserRole.teacher,
      );

      final userResolution = suspended.resolveUserAppRole();
      expect(userResolution, isA<UserAppAccountBlocked>());
      expect(
        (userResolution as UserAppAccountBlocked).status,
        AccountStatus.suspended,
      );
      expect(suspended.resolveAdminRole(), isNull);
    });

    test('UT-04: Single-role user resolves single available role', () {
      const singleTeacher = AppUser(
        id: '33333333-3333-3333-3333-333333333333',
        email: 'teacher@test.local',
        roles: [UserRole.teacher],
      );

      final resolution = singleTeacher.resolveUserAppRole();
      expect(resolution, isA<UserAppSingleRoleAvailable>());
      expect(
        (resolution as UserAppSingleRoleAvailable).role,
        UserRole.teacher,
      );
    });

    test('UT-05: Dual-role user without activeUserRole requires selection', () {
      const dual = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'dual@test.local',
        roles: [UserRole.parent, UserRole.teacher],
      );

      // Must NOT fall back to roles.first.
      expect(dual.resolveUserAppRole(), isA<UserAppRoleSelectionRequired>());
    });

    test('UT-06: Dual-role user with valid activeUserRole resolves cleanly',
        () {
      const dual = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'dual@test.local',
        roles: [UserRole.parent, UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );

      final resolution = dual.resolveUserAppRole();
      expect(resolution, isA<UserAppRoleResolved>());
      expect((resolution as UserAppRoleResolved).role, UserRole.teacher);
    });

    test('UT-07: Revoked or admin activeUserRole fails closed', () {
      const revokedRole = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'user@test.local',
        roles: [UserRole.parent],
        activeUserRole: UserRole.teacher,
      );
      expect(
        revokedRole.resolveUserAppRole(),
        isA<UserAppInvalidActiveRole>(),
      );

      const adminInActiveField = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'admin@test.local',
        roles: [UserRole.parent, UserRole.admin],
        activeUserRole: UserRole.admin,
      );
      expect(
        adminInActiveField.resolveUserAppRole(),
        isA<UserAppInvalidActiveRole>(),
      );
    });

    test('User with no parent/teacher roles requires onboarding in user_app',
        () {
      const adminOnly = AppUser(
        id: '66666666-6666-6666-6666-666666666666',
        email: 'admin@test.local',
        roles: [UserRole.admin],
      );
      expect(
        adminOnly.resolveUserAppRole(),
        isA<UserAppOnboardingRequired>(),
      );
    });

    test('UT-08: resolveAdminRole ignores activeUserRole and roles.first', () {
      const multiAdmin = AppUser(
        id: '66666666-6666-6666-6666-666666666666',
        email: 'admin@test.local',
        roles: [UserRole.parent, UserRole.admin],
        activeUserRole: UserRole.parent,
      );
      expect(multiAdmin.resolveAdminRole(), UserRole.admin);

      const superAdmin = AppUser(
        id: '88888888-8888-8888-8888-888888888888',
        email: 'super@test.local',
        roles: [UserRole.admin, UserRole.superAdmin],
      );
      expect(superAdmin.resolveAdminRole(), UserRole.superAdmin);

      const nonAdmin = AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        email: 'parent@test.local',
        roles: [UserRole.parent, UserRole.teacher],
      );
      expect(nonAdmin.resolveAdminRole(), isNull);
    });
  });

  group('ParentProfile and ApprovedTeacherListing serialization', () {
    test('ApprovedTeacherListing and ParentProfile parse snake_case JSON', () {
      final parent = ParentProfile.fromJson(const {
        'user_id': '11111111-1111-1111-1111-111111111111',
        'guardian_relation': 'Mother',
        'emergency_contact_phone': '+919800000099',
      });
      expect(parent.userId, '11111111-1111-1111-1111-111111111111');
      expect(parent.guardianRelation, 'Mother');

      final listing = ApprovedTeacherListing.fromJson(const {
        'teacher_id': '33333333-3333-3333-3333-333333333333',
        'full_name': 'Teacher A',
        'base_city': 'Delhi',
        'service_radius_km': 12,
        'subjects': [
          {'subject_name': 'Mathematics', 'grade_level': 'Grade 10'},
        ],
      });
      expect(listing.teacherId, '33333333-3333-3333-3333-333333333333');
      expect(listing.subjects.single.subjectName, 'Mathematics');
    });
  });
}
