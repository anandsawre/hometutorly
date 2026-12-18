// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approved_teacher_listing.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

TeacherSubjectSummary _$TeacherSubjectSummaryFromJson(
    Map<String, dynamic> json) {
  return _TeacherSubjectSummary.fromJson(json);
}

/// @nodoc
mixin _$TeacherSubjectSummary {
  String get subjectName => throw _privateConstructorUsedError;
  String get gradeLevel => throw _privateConstructorUsedError;
  String? get board => throw _privateConstructorUsedError;

  /// Serializes this TeacherSubjectSummary to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TeacherSubjectSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherSubjectSummaryCopyWith<TeacherSubjectSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherSubjectSummaryCopyWith<$Res> {
  factory $TeacherSubjectSummaryCopyWith(TeacherSubjectSummary value,
          $Res Function(TeacherSubjectSummary) then) =
      _$TeacherSubjectSummaryCopyWithImpl<$Res, TeacherSubjectSummary>;
  @useResult
  $Res call({String subjectName, String gradeLevel, String? board});
}

/// @nodoc
class _$TeacherSubjectSummaryCopyWithImpl<$Res,
        $Val extends TeacherSubjectSummary>
    implements $TeacherSubjectSummaryCopyWith<$Res> {
  _$TeacherSubjectSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherSubjectSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectName = null,
    Object? gradeLevel = null,
    Object? board = freezed,
  }) {
    return _then(_value.copyWith(
      subjectName: null == subjectName
          ? _value.subjectName
          : subjectName // ignore: cast_nullable_to_non_nullable
              as String,
      gradeLevel: null == gradeLevel
          ? _value.gradeLevel
          : gradeLevel // ignore: cast_nullable_to_non_nullable
              as String,
      board: freezed == board
          ? _value.board
          : board // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$TeacherSubjectSummaryImplCopyWith<$Res>
    implements $TeacherSubjectSummaryCopyWith<$Res> {
  factory _$$TeacherSubjectSummaryImplCopyWith(
          _$TeacherSubjectSummaryImpl value,
          $Res Function(_$TeacherSubjectSummaryImpl) then) =
      __$$TeacherSubjectSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String subjectName, String gradeLevel, String? board});
}

/// @nodoc
class __$$TeacherSubjectSummaryImplCopyWithImpl<$Res>
    extends _$TeacherSubjectSummaryCopyWithImpl<$Res,
        _$TeacherSubjectSummaryImpl>
    implements _$$TeacherSubjectSummaryImplCopyWith<$Res> {
  __$$TeacherSubjectSummaryImplCopyWithImpl(_$TeacherSubjectSummaryImpl _value,
      $Res Function(_$TeacherSubjectSummaryImpl) _then)
      : super(_value, _then);

  /// Create a copy of TeacherSubjectSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectName = null,
    Object? gradeLevel = null,
    Object? board = freezed,
  }) {
    return _then(_$TeacherSubjectSummaryImpl(
      subjectName: null == subjectName
          ? _value.subjectName
          : subjectName // ignore: cast_nullable_to_non_nullable
              as String,
      gradeLevel: null == gradeLevel
          ? _value.gradeLevel
          : gradeLevel // ignore: cast_nullable_to_non_nullable
              as String,
      board: freezed == board
          ? _value.board
          : board // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$TeacherSubjectSummaryImpl implements _TeacherSubjectSummary {
  const _$TeacherSubjectSummaryImpl(
      {required this.subjectName, required this.gradeLevel, this.board});

  factory _$TeacherSubjectSummaryImpl.fromJson(Map<String, dynamic> json) =>
      _$$TeacherSubjectSummaryImplFromJson(json);

  @override
  final String subjectName;
  @override
  final String gradeLevel;
  @override
  final String? board;

  @override
  String toString() {
    return 'TeacherSubjectSummary(subjectName: $subjectName, gradeLevel: $gradeLevel, board: $board)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherSubjectSummaryImpl &&
            (identical(other.subjectName, subjectName) ||
                other.subjectName == subjectName) &&
            (identical(other.gradeLevel, gradeLevel) ||
                other.gradeLevel == gradeLevel) &&
            (identical(other.board, board) || other.board == board));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, subjectName, gradeLevel, board);

  /// Create a copy of TeacherSubjectSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherSubjectSummaryImplCopyWith<_$TeacherSubjectSummaryImpl>
      get copyWith => __$$TeacherSubjectSummaryImplCopyWithImpl<
          _$TeacherSubjectSummaryImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TeacherSubjectSummaryImplToJson(
      this,
    );
  }
}

abstract class _TeacherSubjectSummary implements TeacherSubjectSummary {
  const factory _TeacherSubjectSummary(
      {required final String subjectName,
      required final String gradeLevel,
      final String? board}) = _$TeacherSubjectSummaryImpl;

  factory _TeacherSubjectSummary.fromJson(Map<String, dynamic> json) =
      _$TeacherSubjectSummaryImpl.fromJson;

  @override
  String get subjectName;
  @override
  String get gradeLevel;
  @override
  String? get board;

  /// Create a copy of TeacherSubjectSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherSubjectSummaryImplCopyWith<_$TeacherSubjectSummaryImpl>
      get copyWith => throw _privateConstructorUsedError;
}

ApprovedTeacherListing _$ApprovedTeacherListingFromJson(
    Map<String, dynamic> json) {
  return _ApprovedTeacherListing.fromJson(json);
}

/// @nodoc
mixin _$ApprovedTeacherListing {
  String get teacherId => throw _privateConstructorUsedError;
  String get fullName => throw _privateConstructorUsedError;
  String? get avatarPath => throw _privateConstructorUsedError;
  String? get headline => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  String? get baseCity => throw _privateConstructorUsedError;
  int get serviceRadiusKm => throw _privateConstructorUsedError;
  double? get hourlyRateMin => throw _privateConstructorUsedError;
  double? get hourlyRateMax => throw _privateConstructorUsedError;
  bool get isAcceptingStudents => throw _privateConstructorUsedError;
  List<TeacherSubjectSummary> get subjects =>
      throw _privateConstructorUsedError;

  /// Serializes this ApprovedTeacherListing to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ApprovedTeacherListing
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ApprovedTeacherListingCopyWith<ApprovedTeacherListing> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ApprovedTeacherListingCopyWith<$Res> {
  factory $ApprovedTeacherListingCopyWith(ApprovedTeacherListing value,
          $Res Function(ApprovedTeacherListing) then) =
      _$ApprovedTeacherListingCopyWithImpl<$Res, ApprovedTeacherListing>;
  @useResult
  $Res call(
      {String teacherId,
      String fullName,
      String? avatarPath,
      String? headline,
      String? bio,
      String? baseCity,
      int serviceRadiusKm,
      double? hourlyRateMin,
      double? hourlyRateMax,
      bool isAcceptingStudents,
      List<TeacherSubjectSummary> subjects});
}

/// @nodoc
class _$ApprovedTeacherListingCopyWithImpl<$Res,
        $Val extends ApprovedTeacherListing>
    implements $ApprovedTeacherListingCopyWith<$Res> {
  _$ApprovedTeacherListingCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ApprovedTeacherListing
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? teacherId = null,
    Object? fullName = null,
    Object? avatarPath = freezed,
    Object? headline = freezed,
    Object? bio = freezed,
    Object? baseCity = freezed,
    Object? serviceRadiusKm = null,
    Object? hourlyRateMin = freezed,
    Object? hourlyRateMax = freezed,
    Object? isAcceptingStudents = null,
    Object? subjects = null,
  }) {
    return _then(_value.copyWith(
      teacherId: null == teacherId
          ? _value.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      fullName: null == fullName
          ? _value.fullName
          : fullName // ignore: cast_nullable_to_non_nullable
              as String,
      avatarPath: freezed == avatarPath
          ? _value.avatarPath
          : avatarPath // ignore: cast_nullable_to_non_nullable
              as String?,
      headline: freezed == headline
          ? _value.headline
          : headline // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      baseCity: freezed == baseCity
          ? _value.baseCity
          : baseCity // ignore: cast_nullable_to_non_nullable
              as String?,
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
      subjects: null == subjects
          ? _value.subjects
          : subjects // ignore: cast_nullable_to_non_nullable
              as List<TeacherSubjectSummary>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ApprovedTeacherListingImplCopyWith<$Res>
    implements $ApprovedTeacherListingCopyWith<$Res> {
  factory _$$ApprovedTeacherListingImplCopyWith(
          _$ApprovedTeacherListingImpl value,
          $Res Function(_$ApprovedTeacherListingImpl) then) =
      __$$ApprovedTeacherListingImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String teacherId,
      String fullName,
      String? avatarPath,
      String? headline,
      String? bio,
      String? baseCity,
      int serviceRadiusKm,
      double? hourlyRateMin,
      double? hourlyRateMax,
      bool isAcceptingStudents,
      List<TeacherSubjectSummary> subjects});
}

/// @nodoc
class __$$ApprovedTeacherListingImplCopyWithImpl<$Res>
    extends _$ApprovedTeacherListingCopyWithImpl<$Res,
        _$ApprovedTeacherListingImpl>
    implements _$$ApprovedTeacherListingImplCopyWith<$Res> {
  __$$ApprovedTeacherListingImplCopyWithImpl(
      _$ApprovedTeacherListingImpl _value,
      $Res Function(_$ApprovedTeacherListingImpl) _then)
      : super(_value, _then);

  /// Create a copy of ApprovedTeacherListing
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? teacherId = null,
    Object? fullName = null,
    Object? avatarPath = freezed,
    Object? headline = freezed,
    Object? bio = freezed,
    Object? baseCity = freezed,
    Object? serviceRadiusKm = null,
    Object? hourlyRateMin = freezed,
    Object? hourlyRateMax = freezed,
    Object? isAcceptingStudents = null,
    Object? subjects = null,
  }) {
    return _then(_$ApprovedTeacherListingImpl(
      teacherId: null == teacherId
          ? _value.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      fullName: null == fullName
          ? _value.fullName
          : fullName // ignore: cast_nullable_to_non_nullable
              as String,
      avatarPath: freezed == avatarPath
          ? _value.avatarPath
          : avatarPath // ignore: cast_nullable_to_non_nullable
              as String?,
      headline: freezed == headline
          ? _value.headline
          : headline // ignore: cast_nullable_to_non_nullable
              as String?,
      bio: freezed == bio
          ? _value.bio
          : bio // ignore: cast_nullable_to_non_nullable
              as String?,
      baseCity: freezed == baseCity
          ? _value.baseCity
          : baseCity // ignore: cast_nullable_to_non_nullable
              as String?,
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
      subjects: null == subjects
          ? _value._subjects
          : subjects // ignore: cast_nullable_to_non_nullable
              as List<TeacherSubjectSummary>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ApprovedTeacherListingImpl implements _ApprovedTeacherListing {
  const _$ApprovedTeacherListingImpl(
      {required this.teacherId,
      required this.fullName,
      this.avatarPath,
      this.headline,
      this.bio,
      this.baseCity,
      this.serviceRadiusKm = 10,
      this.hourlyRateMin,
      this.hourlyRateMax,
      this.isAcceptingStudents = true,
      final List<TeacherSubjectSummary> subjects =
          const <TeacherSubjectSummary>[]})
      : _subjects = subjects;

  factory _$ApprovedTeacherListingImpl.fromJson(Map<String, dynamic> json) =>
      _$$ApprovedTeacherListingImplFromJson(json);

  @override
  final String teacherId;
  @override
  final String fullName;
  @override
  final String? avatarPath;
  @override
  final String? headline;
  @override
  final String? bio;
  @override
  final String? baseCity;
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
  final List<TeacherSubjectSummary> _subjects;
  @override
  @JsonKey()
  List<TeacherSubjectSummary> get subjects {
    if (_subjects is EqualUnmodifiableListView) return _subjects;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_subjects);
  }

  @override
  String toString() {
    return 'ApprovedTeacherListing(teacherId: $teacherId, fullName: $fullName, avatarPath: $avatarPath, headline: $headline, bio: $bio, baseCity: $baseCity, serviceRadiusKm: $serviceRadiusKm, hourlyRateMin: $hourlyRateMin, hourlyRateMax: $hourlyRateMax, isAcceptingStudents: $isAcceptingStudents, subjects: $subjects)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ApprovedTeacherListingImpl &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.fullName, fullName) ||
                other.fullName == fullName) &&
            (identical(other.avatarPath, avatarPath) ||
                other.avatarPath == avatarPath) &&
            (identical(other.headline, headline) ||
                other.headline == headline) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            (identical(other.baseCity, baseCity) ||
                other.baseCity == baseCity) &&
            (identical(other.serviceRadiusKm, serviceRadiusKm) ||
                other.serviceRadiusKm == serviceRadiusKm) &&
            (identical(other.hourlyRateMin, hourlyRateMin) ||
                other.hourlyRateMin == hourlyRateMin) &&
            (identical(other.hourlyRateMax, hourlyRateMax) ||
                other.hourlyRateMax == hourlyRateMax) &&
            (identical(other.isAcceptingStudents, isAcceptingStudents) ||
                other.isAcceptingStudents == isAcceptingStudents) &&
            const DeepCollectionEquality().equals(other._subjects, _subjects));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      teacherId,
      fullName,
      avatarPath,
      headline,
      bio,
      baseCity,
      serviceRadiusKm,
      hourlyRateMin,
      hourlyRateMax,
      isAcceptingStudents,
      const DeepCollectionEquality().hash(_subjects));

  /// Create a copy of ApprovedTeacherListing
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ApprovedTeacherListingImplCopyWith<_$ApprovedTeacherListingImpl>
      get copyWith => __$$ApprovedTeacherListingImplCopyWithImpl<
          _$ApprovedTeacherListingImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ApprovedTeacherListingImplToJson(
      this,
    );
  }
}

abstract class _ApprovedTeacherListing implements ApprovedTeacherListing {
  const factory _ApprovedTeacherListing(
          {required final String teacherId,
          required final String fullName,
          final String? avatarPath,
          final String? headline,
          final String? bio,
          final String? baseCity,
          final int serviceRadiusKm,
          final double? hourlyRateMin,
          final double? hourlyRateMax,
          final bool isAcceptingStudents,
          final List<TeacherSubjectSummary> subjects}) =
      _$ApprovedTeacherListingImpl;

  factory _ApprovedTeacherListing.fromJson(Map<String, dynamic> json) =
      _$ApprovedTeacherListingImpl.fromJson;

  @override
  String get teacherId;
  @override
  String get fullName;
  @override
  String? get avatarPath;
  @override
  String? get headline;
  @override
  String? get bio;
  @override
  String? get baseCity;
  @override
  int get serviceRadiusKm;
  @override
  double? get hourlyRateMin;
  @override
  double? get hourlyRateMax;
  @override
  bool get isAcceptingStudents;
  @override
  List<TeacherSubjectSummary> get subjects;

  /// Create a copy of ApprovedTeacherListing
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ApprovedTeacherListingImplCopyWith<_$ApprovedTeacherListingImpl>
      get copyWith => throw _privateConstructorUsedError;
}
