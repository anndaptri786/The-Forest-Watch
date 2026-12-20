/// Status menara sensor IoT (Fase 3).
enum SensorStatus { online, offline, alert }

extension SensorStatusInfo on SensorStatus {
  String get label => switch (this) {
        SensorStatus.online => 'Online',
        SensorStatus.offline => 'Offline',
        SensorStatus.alert => 'Alert',
      };

  static SensorStatus fromWire(String? value) => switch (value) {
        'ALERT' => SensorStatus.alert,
        'OFFLINE' => SensorStatus.offline,
        _ => SensorStatus.online,
      };
}

/// Satu pembacaan telemetri dari menara.
class SensorReading {
  const SensorReading({
    required this.sensorId,
    required this.recordedAt,
    required this.temperatureC,
    required this.humidityPct,
    required this.pm25Ugm3,
    required this.windSpeedKmh,
    required this.batteryPct,
    this.smokeIndex,
  });

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    DateTime parse(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() ?? DateTime.now() : DateTime.now();
    return SensorReading(
      sensorId: json['sensor_id'] as String? ?? '',
      recordedAt: parse(json['recorded_at']),
      temperatureC: (json['temperature_c'] as num?)?.toDouble() ?? 0,
      humidityPct: (json['humidity_pct'] as num?)?.toDouble() ?? 0,
      pm25Ugm3: (json['pm25_ugm3'] as num?)?.toDouble() ?? 0,
      windSpeedKmh: (json['wind_speed_kmh'] as num?)?.toDouble() ?? 0,
      smokeIndex: (json['smoke_index'] as num?)?.toDouble(),
      batteryPct: (json['battery_pct'] as num?)?.toDouble() ?? 0,
    );
  }


  Map<String, dynamic> toJson() => <String, dynamic>{
        'sensor_id': sensorId,
        'recorded_at': recordedAt.toUtc().toIso8601String(),
        'temperature_c': temperatureC,
        'humidity_pct': humidityPct,
        'pm25_ugm3': pm25Ugm3,
        'wind_speed_kmh': windSpeedKmh,
        'smoke_index': smokeIndex,
        'battery_pct': batteryPct,
      };

  final String sensorId;
  final DateTime recordedAt;
  final double temperatureC;
  final double humidityPct;
  final double pm25Ugm3;
  final double windSpeedKmh;
  final double? smokeIndex;
  final double batteryPct;
}

/// Menara sensor IoT beserta status & pembacaan terakhir.
class SensorDevice {
  const SensorDevice({
    required this.sensorId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.conservationArea,
    required this.status,
    this.batteryPct,
    this.lastSeen,
    this.firmware,
    this.latestReading,
  });

  factory SensorDevice.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;
    final latest = json['latest_reading'];
    return SensorDevice(
      sensorId: json['sensor_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      conservationArea: json['conservation_area'] as String? ?? '',
      status: SensorStatusInfo.fromWire(json['status'] as String?),
      batteryPct: (json['battery_pct'] as num?)?.toDouble(),
      lastSeen: parse(json['last_seen']),
      firmware: json['firmware'] as String?,
      latestReading: latest is Map
          ? SensorReading.fromJson(Map<String, dynamic>.from(latest))
          : null,
    );
  }


  Map<String, dynamic> toJson() => <String, dynamic>{
        'sensor_id': sensorId,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'conservation_area': conservationArea,
        'status': status.name.toUpperCase(),
        'battery_pct': batteryPct,
        'last_seen': lastSeen?.toUtc().toIso8601String(),
        'firmware': firmware,
        'latest_reading': latestReading?.toJson(),
      };

  final String sensorId;
  final String name;
  final double latitude;
  final double longitude;
  final String conservationArea;
  final SensorStatus status;
  final double? batteryPct;
  final DateTime? lastSeen;
  final String? firmware;
  final SensorReading? latestReading;
}
