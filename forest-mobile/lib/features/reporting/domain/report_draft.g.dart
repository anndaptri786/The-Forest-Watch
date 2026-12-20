// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReportDraft _$ReportDraftFromJson(Map<String, dynamic> json) => ReportDraft(
  clientId: json['client_id'] as String,
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  urgencyStatus: $enumDecode(_$UrgencyStatusEnumMap, json['urgency_status']),
  description: json['description'] as String,
  gpsAccuracyM: (json['gps_accuracy_m'] as num?)?.toDouble(),
  hotspotId: json['hotspot_id'] as String?,
  estimatedAreaM2: (json['estimated_area_m2'] as num?)?.toDouble(),
  vegetationType: json['vegetation_type'] as String?,
  windDirection: json['wind_direction'] as String?,
  waterAccess: $enumDecodeNullable(_$WaterAccessEnumMap, json['water_access']),
);

Map<String, dynamic> _$ReportDraftToJson(ReportDraft instance) =>
    <String, dynamic>{
      'client_id': instance.clientId,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'urgency_status': _$UrgencyStatusEnumMap[instance.urgencyStatus]!,
      'description': instance.description,
      'gps_accuracy_m': instance.gpsAccuracyM,
      'hotspot_id': instance.hotspotId,
      'estimated_area_m2': instance.estimatedAreaM2,
      'vegetation_type': instance.vegetationType,
      'wind_direction': instance.windDirection,
      'water_access': _$WaterAccessEnumMap[instance.waterAccess],
    };

const _$UrgencyStatusEnumMap = {
  UrgencyStatus.terkendali: 'TERKENDALI',
  UrgencyStatus.butuhBantuan: 'BUTUH_BANTUAN',
  UrgencyStatus.daruratEvakuasi: 'DARURAT_EVAKUASI',
};

const _$WaterAccessEnumMap = {
  WaterAccess.near: 'NEAR',
  WaterAccess.medium: 'MEDIUM',
  WaterAccess.far: 'FAR',
};
