import 'package:json_annotation/json_annotation.dart';

part 'report_draft.g.dart';

/// Status urgensi lapangan (PRD 4.2).
@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum UrgencyStatus { terkendali, butuhBantuan, daruratEvakuasi }

extension UrgencyStatusInfo on UrgencyStatus {
  String get label => switch (this) {
        UrgencyStatus.terkendali => 'Terkendali',
        UrgencyStatus.butuhBantuan => 'Butuh Bantuan',
        UrgencyStatus.daruratEvakuasi => 'Darurat Evakuasi',
      };

  String get description => switch (this) {
        UrgencyStatus.terkendali =>
          'Api dapat ditangani oleh regu Anda sendiri.',
        UrgencyStatus.butuhBantuan =>
          'Perlu dukungan regu atau peralatan tambahan.',
        UrgencyStatus.daruratEvakuasi =>
          'Api besar dan membahayakan — evakuasi segera.',
      };

  /// Nilai wire format sesuai backend (SCREAMING_SNAKE_CASE).
  String get wireName => switch (this) {
        UrgencyStatus.terkendali => 'TERKENDALI',
        UrgencyStatus.butuhBantuan => 'BUTUH_BANTUAN',
        UrgencyStatus.daruratEvakuasi => 'DARURAT_EVAKUASI',
      };
}

/// Akses air di sekitar titik kejadian (PRD 4.2).
@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum WaterAccess { near, medium, far }

extension WaterAccessInfo on WaterAccess {
  String get label => switch (this) {
        WaterAccess.near => 'Dekat',
        WaterAccess.medium => 'Sedang',
        WaterAccess.far => 'Jauh',
      };

  String get wireName => switch (this) {
        WaterAccess.near => 'NEAR',
        WaterAccess.medium => 'MEDIUM',
        WaterAccess.far => 'FAR',
      };
}

/// Data laporan ground-check sebelum dikirim (outbox offline menyusul M7).
@JsonSerializable()
class ReportDraft {
  const ReportDraft({
    required this.clientId,
    required this.latitude,
    required this.longitude,
    required this.urgencyStatus,
    required this.description,
    this.gpsAccuracyM,
    this.hotspotId,
    this.estimatedAreaM2,
    this.vegetationType,
    this.windDirection,
    this.waterAccess,
  });

  factory ReportDraft.fromJson(Map<String, dynamic> json) =>
      _$ReportDraftFromJson(json);

  final String clientId;
  final double latitude;
  final double longitude;
  final UrgencyStatus urgencyStatus;
  final String description;
  final double? gpsAccuracyM;
  final String? hotspotId;
  final double? estimatedAreaM2;
  final String? vegetationType;
  final String? windDirection;
  final WaterAccess? waterAccess;

  Map<String, dynamic> toJson() => _$ReportDraftToJson(this);
}
