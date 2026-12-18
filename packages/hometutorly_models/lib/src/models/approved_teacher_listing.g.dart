// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'approved_teacher_listing.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TeacherSubjectSummaryImpl _$$TeacherSubjectSummaryImplFromJson(
        Map<String, dynamic> json) =>
    _$TeacherSubjectSummaryImpl(
      subjectName: json['subject_name'] as String,
      gradeLevel: json['grade_level'] as String,
      board: json['board'] as String?,
    );

Map<String, dynamic> _$$TeacherSubjectSummaryImplToJson(
        _$TeacherSubjectSummaryImpl instance) =>
    <String, dynamic>{
      'subject_name': instance.subjectName,
      'grade_level': instance.gradeLevel,
      'board': instance.board,
    };

_$ApprovedTeacherListingImpl _$$ApprovedTeacherListingImplFromJson(
        Map<String, dynamic> json) =>
    _$ApprovedTeacherListingImpl(
      teacherId: json['teacher_id'] as String,
      fullName: json['full_name'] as String,
      avatarPath: json['avatar_path'] as String?,
      headline: json['headline'] as String?,
      bio: json['bio'] as String?,
      baseCity: json['base_city'] as String?,
      serviceRadiusKm: (json['service_radius_km'] as num?)?.toInt() ?? 10,
      hourlyRateMin: (json['hourly_rate_min'] as num?)?.toDouble(),
      hourlyRateMax: (json['hourly_rate_max'] as num?)?.toDouble(),
      isAcceptingStudents: json['is_accepting_students'] as bool? ?? true,
      subjects: (json['subjects'] as List<dynamic>?)
              ?.map((e) =>
                  TeacherSubjectSummary.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <TeacherSubjectSummary>[],
    );

Map<String, dynamic> _$$ApprovedTeacherListingImplToJson(
        _$ApprovedTeacherListingImpl instance) =>
    <String, dynamic>{
      'teacher_id': instance.teacherId,
      'full_name': instance.fullName,
      'avatar_path': instance.avatarPath,
      'headline': instance.headline,
      'bio': instance.bio,
      'base_city': instance.baseCity,
      'service_radius_km': instance.serviceRadiusKm,
      'hourly_rate_min': instance.hourlyRateMin,
      'hourly_rate_max': instance.hourlyRateMax,
      'is_accepting_students': instance.isAcceptingStudents,
      'subjects': instance.subjects.map((e) => e.toJson()).toList(),
    };
