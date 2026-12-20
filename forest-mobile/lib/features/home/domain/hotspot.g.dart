// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hotspot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Hotspot _$HotspotFromJson(Map<String, dynamic> json) => Hotspot(
  hotspotId: json['hotspot_id'] as String,
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  brightness: (json['brightness'] as num).toDouble(),
  confidence: (json['confidence'] as num).toDouble(),
  satelliteSource: json['satellite_source'] as String,
  acquiredAt: DateTime.parse(json['acquired_at'] as String),
  isInsideGeofence: json['is_inside_geofence'] as bool,
  riskLevel: $enumDecode(_$RiskLevelEnumMap, json['risk_level']),
  actionRequired: json['action_required'] as String,
  alertDispatched: json['alert_dispatched'] as bool,
  createdAt: DateTime.parse(json['created_at'] as String),
  conservationArea: json['conservation_area'] as String?,
  externalId: json['external_id'] as String?,
);

Map<String, dynamic> _$HotspotToJson(Hotspot instance) => <String, dynamic>{
  'hotspot_id': instance.hotspotId,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'brightness': instance.brightness,
  'confidence': instance.confidence,
  'satellite_source': instance.satelliteSource,
  'acquired_at': instance.acquiredAt.toIso8601String(),
  'is_inside_geofence': instance.isInsideGeofence,
  'conservation_area': instance.conservationArea,
  'risk_level': _$RiskLevelEnumMap[instance.riskLevel]!,
  'action_required': instance.actionRequired,
  'alert_dispatched': instance.alertDispatched,
  'created_at': instance.createdAt.toIso8601String(),
  'external_id': instance.externalId,
};

const _$RiskLevelEnumMap = {
  RiskLevel.critical: 'CRITICAL',
  RiskLevel.warning: 'WARNING',
  RiskLevel.low: 'LOW',
};
