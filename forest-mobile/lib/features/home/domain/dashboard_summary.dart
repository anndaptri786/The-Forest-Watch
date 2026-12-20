import 'package:json_annotation/json_annotation.dart';

part 'dashboard_summary.g.dart';

/// Ringkasan pemantauan untuk banner beranda.
@JsonSerializable()
class DashboardSummary {
  const DashboardSummary({
    required this.totalHotspots,
    required this.criticalAlerts,
    required this.warningAlerts,
    required this.lowMonitoring,
    required this.totalReports,
    required this.reportsToday,
    required this.activeRangers,
    required this.pendingGroundChecks,
    required this.lastUpdated,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) =>
      _$DashboardSummaryFromJson(json);

  final int totalHotspots;
  final int criticalAlerts;
  final int warningAlerts;
  final int lowMonitoring;
  final int totalReports;
  final int reportsToday;
  final int activeRangers;
  final int pendingGroundChecks;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() => _$DashboardSummaryToJson(this);
}
