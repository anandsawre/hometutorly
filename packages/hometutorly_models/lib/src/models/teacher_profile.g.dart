// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teacher_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TeacherProfileImpl _$$TeacherProfileImplFromJson(Map<String, dynamic> json) =>
    _$TeacherProfileImpl(
      userId: json['user_id'] as String,
      headline: json['headline'] as String?,
      bio: json['bio'] as String?,
      verificationStatus: $enumDecodeNullable(
              _$VerificationStatusEnumMap, json['verification_status']) ??
          VerificationStatus.unsubmitted,
      verifiedAt: json['verified_at'] == null
          ? null
          : DateTime.parse(json['verified_at'] as String),
      verifiedBy: json['verified_by'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      baseCity: json['base_city'] as String?,
      baseLatitude: (json['base_latitude'] as num?)?.toDouble(),
      baseLongitude: (json['base_longitude'] as num?)?.toDouble(),
      serviceRadiusKm: (json['service_radius_km'] as num?)?.toInt() ?? 10,
      hourlyRateMin: (json['hourly_rate_min'] as num?)?.toDouble(),
      hourlyRateMax: (json['hourly_rate_max'] as num?)?.toDouble(),
      isAcceptingStudents: json['is_accepting_students'] as bool? ?? true,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$$TeacherProfileImplToJson(
        _$TeacherProfileImpl instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'headline': instance.headline,
      'bio': instance.bio,
      'verification_status':
          _$VerificationStatusEnumMap[instance.verificationStatus]!,
      'verified_at': instance.verifiedAt?.toIso8601String(),
      'verified_by': instance.verifiedBy,
      'rejection_reason': instance.rejectionReason,
      'base_city': instance.baseCity,
      'base_latitude': instance.baseLatitude,
      'base_longitude': instance.baseLongitude,
      'service_radius_km': instance.serviceRadiusKm,
      'hourly_rate_min': instance.hourlyRateMin,
      'hourly_rate_max': instance.hourlyRateMax,
      'is_accepting_students': instance.isAcceptingStudents,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

const _$VerificationStatusEnumMap = {
  VerificationStatus.unsubmitted: 'unsubmitted',
  VerificationStatus.pending: 'pending',
  VerificationStatus.approved: 'approved',
  VerificationStatus.rejected: 'rejected',
  VerificationStatus.resubmissionRequired: 'resubmission_required',
};
