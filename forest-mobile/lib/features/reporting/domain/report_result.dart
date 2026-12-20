import 'package:json_annotation/json_annotation.dart';

part 'report_result.g.dart';

/// Respons backend setelah laporan diterima (POST /api/v1/reports).
@JsonSerializable()
class ReportResult {
  const ReportResult({
    required this.reportId,
    required this.status,
    required this.syncedAt,
    required this.dashboardBroadcast,
  });

  factory ReportResult.fromJson(Map<String, dynamic> json) =>
      _$ReportResultFromJson(json);

  final String reportId;
  final String status;
  final DateTime syncedAt;
  final bool dashboardBroadcast;

  Map<String, dynamic> toJson() => _$ReportResultToJson(this);
}
