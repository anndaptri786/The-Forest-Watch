import '../../features/dispatch/domain/dispatch_task.dart';
import '../../features/home/domain/hotspot.dart';
import '../../features/sensors/domain/sensor_device.dart';

/// Event realtime dari `GET /ws/alerts` (Fase 2).
class AlertEvent {
  const AlertEvent({
    required this.type,
    required this.emittedAt,
    required this.data,
  });

  factory AlertEvent.fromEnvelope(Map<String, dynamic> json) {
    final raw = json['data'];
    return AlertEvent(
      type: json['event'] as String? ?? 'unknown',
      emittedAt: DateTime.tryParse(
            json['emitted_at'] as String? ?? '',
          )?.toLocal() ??
          DateTime.now(),
      data: raw is Map ? Map<String, dynamic>.from(raw) : const {},
    );
  }

  final String type;
  final DateTime emittedAt;
  final Map<String, dynamic> data;

  bool get isHotspot => type == 'hotspot.created';

  bool get isDispatch =>
      type == 'dispatch.created' || type == 'dispatch.updated';

  bool get isSensorAlert => type == 'sensor.alert';

  Hotspot? get hotspot {
    if (!isHotspot) return null;
    try {
      return Hotspot.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  DispatchTask? get dispatch {
    if (!isDispatch) return null;
    try {
      return DispatchTask.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  SensorAlert? get sensorAlert {
    if (!isSensorAlert) return null;
    final sensor = data['sensor'];
    if (sensor is! Map) return null;
    final reading = data['reading'];
    final reasons = (data['reasons'] as List?)?.cast<String>() ?? const [];
    try {
      return SensorAlert(
        sensor: SensorDevice.fromJson(Map<String, dynamic>.from(sensor)),
        reading: reading is Map
            ? SensorReading.fromJson(Map<String, dynamic>.from(reading))
            : null,
        reasons: reasons,
      );
    } catch (_) {
      return null;
    }
  }

  /// Data hotspot saat ini juga dipakai untuk payload report; disediakan
  /// mentah agar pemanggil bisa mengambil field apa pun.
  Map<String, dynamic> get raw => data;

  static const String connectionReady = 'connection.ready';
}

class SensorAlert {
  const SensorAlert({
    required this.sensor,
    required this.reading,
    required this.reasons,
  });

  final SensorDevice sensor;
  final SensorReading? reading;
  final List<String> reasons;
}
