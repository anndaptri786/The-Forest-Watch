/// Titik polygon prediksi (urutan: longitude, latitude di GeoJSON).
class SpreadPoint {
  const SpreadPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  List<double> toJson() => [longitude, latitude];
}

/// Cuaca yang dipakai model prediksi.
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.windSpeedKmh,
    required this.windDirectionDeg,
    required this.windDirectionLabel,
    required this.humidityPct,
    required this.temperatureC,
    required this.rainfallMm,
  });

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) =>
      WeatherSnapshot(
        windSpeedKmh: (json['wind_speed_kmh'] as num?)?.toDouble() ?? 0,
        windDirectionDeg:
            (json['wind_direction_deg'] as num?)?.toDouble() ?? 0,
        windDirectionLabel:
            json['wind_direction_label'] as String? ?? '-',
        humidityPct: (json['humidity_pct'] as num?)?.toDouble() ?? 0,
        temperatureC: (json['temperature_c'] as num?)?.toDouble() ?? 0,
        rainfallMm: (json['rainfall_mm'] as num?)?.toDouble() ?? 0,
      );

  final double windSpeedKmh;
  final double windDirectionDeg;
  final String windDirectionLabel;
  final double humidityPct;
  final double temperatureC;
  final double rainfallMm;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'wind_speed_kmh': windSpeedKmh,
        'wind_direction_deg': windDirectionDeg,
        'wind_direction_label': windDirectionLabel,
        'humidity_pct': humidityPct,
        'temperature_c': temperatureC,
        'rainfall_mm': rainfallMm,
      };
}

/// Satu cincin waktu prediksi (mis. 2 jam).
class SpreadHorizon {
  const SpreadHorizon({
    required this.minutes,
    required this.label,
    required this.areaHa,
    required this.headDistanceM,
    required this.spreadRateMPerMin,
    required this.points,
  });

  factory SpreadHorizon.fromJson(Map<String, dynamic> json) {
    final geometry = json['polygon'];
    List<dynamic>? coordinates;
    if (geometry is Map) {
      final raw = geometry['coordinates'];
      if (raw is List && raw.isNotEmpty && raw.first is List) {
        coordinates = List<dynamic>.from(raw.first as List);
      }
    }
    final points = <SpreadPoint>[];
    if (coordinates != null) {
      for (final point in coordinates) {
        if (point is List && point.length >= 2) {
          points.add(
            SpreadPoint(
              longitude: (point[0] as num).toDouble(),
              latitude: (point[1] as num).toDouble(),
            ),
          );
        }
      }
    }
    return SpreadHorizon(
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? '',
      areaHa: (json['area_ha'] as num?)?.toDouble() ?? 0,
      headDistanceM: (json['head_distance_m'] as num?)?.toDouble() ?? 0,
      spreadRateMPerMin:
          (json['spread_rate_m_per_min'] as num?)?.toDouble() ?? 0,
      points: points,
    );
  }

  final int minutes;
  final String label;
  final double areaHa;
  final double headDistanceM;
  final double spreadRateMPerMin;
  final List<SpreadPoint> points;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'minutes': minutes,
        'label': label,
        'area_ha': areaHa,
        'head_distance_m': headDistanceM,
        'spread_rate_m_per_min': spreadRateMPerMin,
        'polygon': <String, dynamic>{
          'type': 'Polygon',
          'coordinates': <dynamic>[
            <dynamic>[for (final point in points) point.toJson()],
          ],
        },
      };
}

/// Hasil prediksi sebaran api untuk satu hotspot.
class SpreadPrediction {
  const SpreadPrediction({
    required this.hotspotId,
    required this.generatedAt,
    required this.modelName,
    required this.modelVersion,
    required this.confidence,
    required this.weather,
    required this.summary,
    required this.horizons,
    required this.spreadBearingDeg,
    required this.spreadDirectionLabel,
  });

  factory SpreadPrediction.fromJson(Map<String, dynamic> json) {
    final horizons = (json['horizons'] as List?) ?? const [];
    return SpreadPrediction(
      hotspotId: json['hotspot_id'] as String? ?? '',
      generatedAt: DateTime.tryParse(
            json['generated_at'] as String? ?? '',
          )?.toLocal() ??
          DateTime.now(),
      modelName: json['model_name'] as String? ?? '',
      modelVersion: json['model_version'] as String? ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      weather: WeatherSnapshot.fromJson(
        (json['weather'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      summary: json['summary'] as String? ?? '',
      horizons: horizons
          .whereType<Map>()
          .map((item) =>
              SpreadHorizon.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      spreadBearingDeg:
          (json['spread_bearing_deg'] as num?)?.toDouble() ?? 0,
      spreadDirectionLabel:
          json['spread_direction_label'] as String? ?? '-',
    );
  }

  final String hotspotId;
  final DateTime generatedAt;
  final String modelName;
  final String modelVersion;
  final double confidence;
  final WeatherSnapshot weather;
  final String summary;
  final List<SpreadHorizon> horizons;
  final double spreadBearingDeg;
  final String spreadDirectionLabel;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'hotspot_id': hotspotId,
        'generated_at': generatedAt.toUtc().toIso8601String(),
        'model_name': modelName,
        'model_version': modelVersion,
        'confidence': confidence,
        'weather': weather.toJson(),
        'summary': summary,
        'horizons': <dynamic>[for (final horizon in horizons) horizon.toJson()],
        'spread_bearing_deg': spreadBearingDeg,
        'spread_direction_label': spreadDirectionLabel,
      };

  SpreadHorizon? horizonFor(int minutes) {
    for (final horizon in horizons) {
      if (horizon.minutes == minutes) return horizon;
    }
    return horizons.isEmpty ? null : horizons.last;
  }
}
