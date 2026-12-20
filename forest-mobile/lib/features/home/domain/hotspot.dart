import 'package:json_annotation/json_annotation.dart';

part 'hotspot.g.dart';

/// Tingkat risiko hotspot sesuai matriks PRD 4.1B.
@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum RiskLevel { critical, warning, low }

/// Rekaman hotspot kebakaran hutan dari backend.
@JsonSerializable()
class Hotspot {
  const Hotspot({
    required this.hotspotId,
    required this.latitude,
    required this.longitude,
    required this.brightness,
    required this.confidence,
    required this.satelliteSource,
    required this.acquiredAt,
    required this.isInsideGeofence,
    required this.riskLevel,
    required this.actionRequired,
    required this.alertDispatched,
    required this.createdAt,
    this.conservationArea,
    this.externalId,
  });

  factory Hotspot.fromJson(Map<String, dynamic> json) =>
      _$HotspotFromJson(json);

  final String hotspotId;
  final double latitude;
  final double longitude;

  /// Suhu kecerahan api (Kelvin).
  final double brightness;

  /// Tingkat kepercayaan deteksi satelit (0-100).
  final double confidence;
  final String satelliteSource;
  final DateTime acquiredAt;
  final bool isInsideGeofence;
  final String? conservationArea;
  final RiskLevel riskLevel;

  /// Aksi yang disarankan backend (mis. `IMMEDIATE_GROUND_CHECK`).
  final String actionRequired;
  final bool alertDispatched;
  final DateTime createdAt;
  final String? externalId;

  Map<String, dynamic> toJson() => _$HotspotToJson(this);
}
