// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parent_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ParentProfileImpl _$$ParentProfileImplFromJson(Map<String, dynamic> json) =>
    _$ParentProfileImpl(
      userId: json['user_id'] as String,
      guardianRelation: json['guardian_relation'] as String?,
      emergencyContactPhone: json['emergency_contact_phone'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$$ParentProfileImplToJson(_$ParentProfileImpl instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'guardian_relation': instance.guardianRelation,
      'emergency_contact_phone': instance.emergencyContactPhone,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
