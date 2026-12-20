// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReportResult _$ReportResultFromJson(Map<String, dynamic> json) => ReportResult(
  reportId: json['report_id'] as String,
  status: json['status'] as String,
  syncedAt: DateTime.parse(json['synced_at'] as String),
  dashboardBroadcast: json['dashboard_broadcast'] as bool,
);

Map<String, dynamic> _$ReportResultToJson(ReportResult instance) =>
    <String, dynamic>{
      'report_id': instance.reportId,
      'status': instance.status,
      'synced_at': instance.syncedAt.toIso8601String(),
      'dashboard_broadcast': instance.dashboardBroadcast,
    };
