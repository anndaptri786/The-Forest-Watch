// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ranger_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RangerProfile _$RangerProfileFromJson(Map<String, dynamic> json) =>
    RangerProfile(
      rangerId: json['ranger_id'] as String,
      badgeId: json['badge_id'] as String,
      fullName: json['full_name'] as String,
      squadNumber: json['squad_number'] as String,
      baseCamp: json['base_camp'] as String,
      role: json['role'] as String,
    );

Map<String, dynamic> _$RangerProfileToJson(RangerProfile instance) =>
    <String, dynamic>{
      'ranger_id': instance.rangerId,
      'badge_id': instance.badgeId,
      'full_name': instance.fullName,
      'squad_number': instance.squadNumber,
      'base_camp': instance.baseCamp,
      'role': instance.role,
    };
