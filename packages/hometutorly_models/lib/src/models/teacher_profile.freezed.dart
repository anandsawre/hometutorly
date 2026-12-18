// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

TeacherProfile _$TeacherProfileFromJson(Map<String, dynamic> json) {
  return _TeacherProfile.fromJson(json);
}

/// @nodoc
mixin _$TeacherProfile {
  String get userId => throw _privateConstructorUsedError;
  String? get headline => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  VerificationStatus get verificationStatus =>
      throw _privateConstructorUsedError;
  DateTime? get verifiedAt => throw _privateConstructorUsedError;
  String? get verifiedBy => throw _privateConstructorUsedError;
  String? get rejectionReason => throw _privateConstructorUsedError;
  String? get baseCity => throw _privateConstructorUsedError;
  double? get baseLatitude => throw _privateConstructorUsedError;
  double? get baseLongitude => throw _privateConstructorUsedError;
  int get serviceRadiusKm => throw _privateConstructorUsedError;
  double? get hourlyRateMin => throw _privateConstructorUsedError;
  double? get hourlyRateMax => throw _privateConstructorUsedError;
  bool get isAcceptingStudents => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this TeacherProfile to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TeacherProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherProfileCopyWith<TeacherProfile> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherProfileCopyWith<$Res> {
  factory $TeacherProfileCopyWith(
          TeacherProfile value, $Res Function(TeacherProfile) then) =
      _$TeacherProfileCopyWithImpl<$Res, TeacherProfile>;
  @useResult
  $Res call(
      {String userId,
      String? headline,
      String? bio,
      VerificationStatus verificationStatus,
      DateTime? verifiedAt,
      String? verifiedBy,
      String? rejectionReason,
      String? baseCity,
      double? baseLatitude,
      double? baseLongitude,
      int serviceRadiusKm,
      double? hourlyRateMin,
      double? hourlyRateMax,
      bool isAcceptingStudents,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class _$TeacherProfileCopyWithImpl<$Res, $Val extends TeacherProfile>
    implements $TeacherProfileCopyWith<$Res> {
  _$TeacherProfileCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? headline = freezed,
    Object? bio = freezed,
    Object? verificationStatus = null,
    Object? verifiedAt = freezed,
    Object? verifiedBy = freezed,
    Object? rejectionReason = freezed,
    Object? baseCity = freezed,
    Object? baseLatitude = freezed,
    Object? baseLongitude = freezed,
    Object? serviceRadiusKm = null,
    Object? hourlyRateMin = freezed,
    Object? hourlyRateMax = freezed,
    Object? isAcceptingStudents = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_value.copyWith(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      headline: freezed == headline
          ? _value.headline
          : headline // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      verificationStatus: null == verificationStatus
          ? _value.verificationStatus
          : verificationStatus // ignore: cast_nullable_to_non_nullable
              as VerificationStatus,
      verifiedAt: freezed == verifiedAt
          ? _value.verifiedAt
          : verifiedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      verifiedBy: freezed == verifiedBy
          ? _value.verifiedBy
          : verifiedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      rejectionReason: freezed == rejectionReason
          ? _value.rejectionReason
          : rejectionReason // ignore: cast_nullable_to_non_nullable
              as String?,
      baseCity: freezed == baseCity
          ? _value.baseCity
          : baseCity // ignore: cast_nullable_to_non_nullable
              as String?,
      baseLatitude: freezed == baseLatitude
          ? _value.baseLatitude
          : baseLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      baseLongitude: freezed == baseLongitude
          ? _value.baseLongitude
          : baseLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
      serviceRadiusKm: null == serviceRadiusKm
          ? _value.serviceRadiusKm
          : serviceRadiusKm // ignore: cast_nullable_to_non_nullable
              as int,
      hourlyRateMin: freezed == hourlyRateMin
          ? _value.hourlyRateMin
          : hourlyRateMin // ignore: cast_nullable_to_non_nullable
              as double?,
      hourlyRateMax: freezed == hourlyRateMax
          ? _value.hourlyRateMax
          : hourlyRateMax // ignore: cast_nullable_to_non_nullable
              as double?,
      isAcceptingStudents: null == isAcceptingStudents
          ? _value.isAcceptingStudents
          : isAcceptingStudents // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$TeacherProfileImplCopyWith<$Res>
    implements $TeacherProfileCopyWith<$Res> {
  factory _$$TeacherProfileImplCopyWith(_$TeacherProfileImpl value,
          $Res Function(_$TeacherProfileImpl) then) =
      __$$TeacherProfileImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String userId,
      String? headline,
      String? bio,
      VerificationStatus verificationStatus,
      DateTime? verifiedAt,
      String? verifiedBy,
      String? rejectionReason,
      String? baseCity,
      double? baseLatitude,
      double? baseLongitude,
      int serviceRadiusKm,
      double? hourlyRateMin,
      double? hourlyRateMax,
      bool isAcceptingStudents,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class __$$TeacherProfileImplCopyWithImpl<$Res>
    extends _$TeacherProfileCopyWithImpl<$Res, _$TeacherProfileImpl>
    implements _$$TeacherProfileImplCopyWith<$Res> {
  __$$TeacherProfileImplCopyWithImpl(
      _$TeacherProfileImpl _value, $Res Function(_$TeacherProfileImpl) _then)
      : super(_value, _then);

  /// Create a copy of TeacherProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? headline = freezed,
    Object? bio = freezed,
    Object? verificationStatus = null,
    Object? verifiedAt = freezed,
    Object? verifiedBy = freezed,
    Object? rejectionReason = freezed,
    Object? baseCity = freezed,
    Object? baseLatitude = freezed,
    Object? baseLongitude = freezed,
    Object? serviceRadiusKm = null,
    Object? hourlyRateMin = freezed,
    Object? hourlyRateMax = freezed,
    Object? isAcceptingStudents = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_$TeacherProfileImpl(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      headline: freezed == headline
          ? _value.headline
          : headline // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      verificationStatus: null == verificationStatus
          ? _value.verificationStatus
          : verificationStatus // ignore: cast_nullable_to_non_nullable
              as VerificationStatus,
      verifiedAt: freezed == verifiedAt
          ? _value.verifiedAt
          : verifiedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      verifiedBy: freezed == verifiedBy
          ? _value.verifiedBy
          : verifiedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      rejectionReason: freezed == rejectionReason
          ? _value.rejectionReason
          : rejectionReason // ignore: cast_nullable_to_non_nullable
              as String?,
      baseCity: freezed == baseCity
          ? _value.baseCity
          : baseCity // ignore: cast_nullable_to_non_nullable
              as String?,
      baseLatitude: freezed == baseLatitude
          ? _value.baseLatitude
          : baseLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      baseLongitude: freezed == baseLongitude
          ? _value.baseLongitude
          : baseLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
      serviceRadiusKm: null == serviceRadiusKm
          ? _value.serviceRadiusKm
          : serviceRadiusKm // ignore: cast_nullable_to_non_nullable
              as int,
      hourlyRateMin: freezed == hourlyRateMin
          ? _value.hourlyRateMin
          : hourlyRateMin // ignore: cast_nullable_to_non_nullable
              as double?,
      hourlyRateMax: freezed == hourlyRateMax
          ? _value.hourlyRateMax
          : hourlyRateMax // ignore: cast_nullable_to_non_nullable
              as double?,
      isAcceptingStudents: null == isAcceptingStudents
          ? _value.isAcceptingStudents
          : isAcceptingStudents // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$TeacherProfileImpl implements _TeacherProfile {
  const _$TeacherProfileImpl(
      {required this.userId,
      this.headline,
      this.bio,
      this.verificationStatus = VerificationStatus.unsubmitted,
      this.verifiedAt,
      this.verifiedBy,
      this.rejectionReason,
      this.baseCity,
      this.baseLatitude,
      this.baseLongitude,
      this.serviceRadiusKm = 10,
      this.hourlyRateMin,
      this.hourlyRateMax,
      this.isAcceptingStudents = true,
      this.createdAt,
      this.updatedAt});

  factory _$TeacherProfileImpl.fromJson(Map<String, dynamic> json) =>
      _$$TeacherProfileImplFromJson(json);

  @override
  final String userId;
  @override
  final String? headline;
  @override
  final String? bio;
  @override
  @JsonKey()
  final VerificationStatus verificationStatus;
  @override
  final DateTime? verifiedAt;
  @override
  final String? verifiedBy;
  @override
  final String? rejectionReason;
  @override
  final String? baseCity;
  @override
  final double? baseLatitude;
  @override
  final double? baseLongitude;
  @override
  @JsonKey()
  final int serviceRadiusKm;
  @override
  final double? hourlyRateMin;
  @override
  final double? hourlyRateMax;
  @override
  @JsonKey()
  final bool isAcceptingStudents;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'TeacherProfile(userId: $userId, headline: $headline, bio: $bio, verificationStatus: $verificationStatus, verifiedAt: $verifiedAt, verifiedBy: $verifiedBy, rejectionReason: $rejectionReason, baseCity: $baseCity, baseLatitude: $baseLatitude, baseLongitude: $baseLongitude, serviceRadiusKm: $serviceRadiusKm, hourlyRateMin: $hourlyRateMin, hourlyRateMax: $hourlyRateMax, isAcceptingStudents: $isAcceptingStudents, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherProfileImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.headline, headline) ||
                other.headline == headline) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            (identical(other.verificationStatus, verificationStatus) ||
                other.verificationStatus == verificationStatus) &&
            (identical(other.verifiedAt, verifiedAt) ||
                other.verifiedAt == verifiedAt) &&
            (identical(other.verifiedBy, verifiedBy) ||
                other.verifiedBy == verifiedBy) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason) &&
            (identical(other.baseCity, baseCity) ||
                other.baseCity == baseCity) &&
            (identical(other.baseLatitude, baseLatitude) ||
                other.baseLatitude == baseLatitude) &&
            (identical(other.baseLongitude, baseLongitude) ||
                other.baseLongitude == baseLongitude) &&
            (identical(other.serviceRadiusKm, serviceRadiusKm) ||
                other.serviceRadiusKm == serviceRadiusKm) &&
            (identical(other.hourlyRateMin, hourlyRateMin) ||
                other.hourlyRateMin == hourlyRateMin) &&
            (identical(other.hourlyRateMax, hourlyRateMax) ||
                other.hourlyRateMax == hourlyRateMax) &&
            (identical(other.isAcceptingStudents, isAcceptingStudents) ||
                other.isAcceptingStudents == isAcceptingStudents) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      userId,
      headline,
      bio,
      verificationStatus,
      verifiedAt,
      verifiedBy,
      rejectionReason,
      baseCity,
      baseLatitude,
      baseLongitude,
      serviceRadiusKm,
      hourlyRateMin,
      hourlyRateMax,
      isAcceptingStudents,
      createdAt,
      updatedAt);

  /// Create a copy of TeacherProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherProfileImplCopyWith<_$TeacherProfileImpl> get copyWith =>
      __$$TeacherProfileImplCopyWithImpl<_$TeacherProfileImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TeacherProfileImplToJson(
      this,
    );
  }
}

abstract class _TeacherProfile implements TeacherProfile {
  const factory _TeacherProfile(
      {required final String userId,
      final String? headline,
      final String? bio,
      final VerificationStatus verificationStatus,
      final DateTime? verifiedAt,
      final String? verifiedBy,
      final String? rejectionReason,
      final String? baseCity,
      final double? baseLatitude,
      final double? baseLongitude,
      final int serviceRadiusKm,
      final double? hourlyRateMin,
      final double? hourlyRateMax,
      final bool isAcceptingStudents,
      final DateTime? createdAt,
      final DateTime? updatedAt}) = _$TeacherProfileImpl;

  factory _TeacherProfile.fromJson(Map<String, dynamic> json) =
      _$TeacherProfileImpl.fromJson;

  @override
  String get userId;
  @override
  String? get headline;
  @override
  String? get bio;
  @override
  VerificationStatus get verificationStatus;
  @override
  DateTime? get verifiedAt;
  @override
  String? get verifiedBy;
  @override
  String? get rejectionReason;
  @override
  String? get baseCity;
  @override
  double? get baseLatitude;
  @override
  double? get baseLongitude;
  @override
  int get serviceRadiusKm;
  @override
  double? get hourlyRateMin;
  @override
  double? get hourlyRateMax;
  @override
  bool get isAcceptingStudents;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of TeacherProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherProfileImplCopyWith<_$TeacherProfileImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
