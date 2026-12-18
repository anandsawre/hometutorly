// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'parent_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

ParentProfile _$ParentProfileFromJson(Map<String, dynamic> json) {
  return _ParentProfile.fromJson(json);
}

/// @nodoc
mixin _$ParentProfile {
  String get userId => throw _privateConstructorUsedError;
  String? get guardianRelation => throw _privateConstructorUsedError;
  String? get emergencyContactPhone => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ParentProfile to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ParentProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ParentProfileCopyWith<ParentProfile> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ParentProfileCopyWith<$Res> {
  factory $ParentProfileCopyWith(
          ParentProfile value, $Res Function(ParentProfile) then) =
      _$ParentProfileCopyWithImpl<$Res, ParentProfile>;
  @useResult
  $Res call(
      {String userId,
      String? guardianRelation,
      String? emergencyContactPhone,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class _$ParentProfileCopyWithImpl<$Res, $Val extends ParentProfile>
    implements $ParentProfileCopyWith<$Res> {
  _$ParentProfileCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ParentProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? guardianRelation = freezed,
    Object? emergencyContactPhone = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_value.copyWith(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      guardianRelation: freezed == guardianRelation
          ? _value.guardianRelation
          : guardianRelation // ignore: cast_nullable_to_non_nullable
              as String?,
      emergencyContactPhone: freezed == emergencyContactPhone
          ? _value.emergencyContactPhone
          : emergencyContactPhone // ignore: cast_nullable_to_non_nullable
              as String?,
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
abstract class _$$ParentProfileImplCopyWith<$Res>
    implements $ParentProfileCopyWith<$Res> {
  factory _$$ParentProfileImplCopyWith(
          _$ParentProfileImpl value, $Res Function(_$ParentProfileImpl) then) =
      __$$ParentProfileImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String userId,
      String? guardianRelation,
      String? emergencyContactPhone,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class __$$ParentProfileImplCopyWithImpl<$Res>
    extends _$ParentProfileCopyWithImpl<$Res, _$ParentProfileImpl>
    implements _$$ParentProfileImplCopyWith<$Res> {
  __$$ParentProfileImplCopyWithImpl(
      _$ParentProfileImpl _value, $Res Function(_$ParentProfileImpl) _then)
      : super(_value, _then);

  /// Create a copy of ParentProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? guardianRelation = freezed,
    Object? emergencyContactPhone = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_$ParentProfileImpl(
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      guardianRelation: freezed == guardianRelation
          ? _value.guardianRelation
          : guardianRelation // ignore: cast_nullable_to_non_nullable
              as String?,
      emergencyContactPhone: freezed == emergencyContactPhone
          ? _value.emergencyContactPhone
          : emergencyContactPhone // ignore: cast_nullable_to_non_nullable
              as String?,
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
class _$ParentProfileImpl implements _ParentProfile {
  const _$ParentProfileImpl(
      {required this.userId,
      this.guardianRelation,
      this.emergencyContactPhone,
      this.createdAt,
      this.updatedAt});

  factory _$ParentProfileImpl.fromJson(Map<String, dynamic> json) =>
      _$$ParentProfileImplFromJson(json);

  @override
  final String userId;
  @override
  final String? guardianRelation;
  @override
  final String? emergencyContactPhone;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'ParentProfile(userId: $userId, guardianRelation: $guardianRelation, emergencyContactPhone: $emergencyContactPhone, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ParentProfileImpl &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.guardianRelation, guardianRelation) ||
                other.guardianRelation == guardianRelation) &&
            (identical(other.emergencyContactPhone, emergencyContactPhone) ||
                other.emergencyContactPhone == emergencyContactPhone) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, userId, guardianRelation,
      emergencyContactPhone, createdAt, updatedAt);

  /// Create a copy of ParentProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ParentProfileImplCopyWith<_$ParentProfileImpl> get copyWith =>
      __$$ParentProfileImplCopyWithImpl<_$ParentProfileImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ParentProfileImplToJson(
      this,
    );
  }
}

abstract class _ParentProfile implements ParentProfile {
  const factory _ParentProfile(
      {required final String userId,
      final String? guardianRelation,
      final String? emergencyContactPhone,
      final DateTime? createdAt,
      final DateTime? updatedAt}) = _$ParentProfileImpl;

  factory _ParentProfile.fromJson(Map<String, dynamic> json) =
      _$ParentProfileImpl.fromJson;

  @override
  String get userId;
  @override
  String? get guardianRelation;
  @override
  String? get emergencyContactPhone;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of ParentProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ParentProfileImplCopyWith<_$ParentProfileImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
