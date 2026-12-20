// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DashboardSummary _$DashboardSummaryFromJson(Map<String, dynamic> json) =>
    DashboardSummary(
      totalHotspots: (json['total_hotspots'] as num).toInt(),
      criticalAlerts: (json['critical_alerts'] as num).toInt(),
      warningAlerts: (json['warning_alerts'] as num).toInt(),
      lowMonitoring: (json['low_monitoring'] as num).toInt(),
      totalReports: (json['total_reports'] as num).toInt(),
      reportsToday: (json['reports_today'] as num).toInt(),
      activeRangers: (json['active_rangers'] as num).toInt(),
      pendingGroundChecks: (json['pending_ground_checks'] as num).toInt(),
      lastUpdated: DateTime.parse(json['last_updated'] as String),
    );

Map<String, dynamic> _$DashboardSummaryToJson(DashboardSummary instance) =>
    <String, dynamic>{
      'total_hotspots': instance.totalHotspots,
      'critical_alerts': instance.criticalAlerts,
      'warning_alerts': instance.warningAlerts,
      'low_monitoring': instance.lowMonitoring,
      'total_reports': instance.totalReports,
      'reports_today': instance.reportsToday,
      'active_rangers': instance.activeRangers,
      'pending_ground_checks': instance.pendingGroundChecks,
      'last_updated': instance.lastUpdated.toIso8601String(),
    };
