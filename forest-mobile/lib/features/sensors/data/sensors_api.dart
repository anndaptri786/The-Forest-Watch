import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/sensor_device.dart';

/// Klien HTTP untuk sensor IoT (Fase 3).
class SensorsApi {
  SensorsApi(this._dio);

  final Dio _dio;

  Future<List<SensorDevice>> list({SensorStatus? status}) {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/sensors',
        queryParameters: {
          if (status != null) 'status': status.name.toUpperCase(),
        },
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((item) =>
              SensorDevice.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    });
  }

  Future<SensorDevice> detail(String sensorId) {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/sensors/$sensorId',
      );
      return SensorDevice.fromJson(response.data!);
    });
  }

  Future<List<SensorReading>> readings(String sensorId, {int limit = 50}) {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/sensors/$sensorId/readings',
        queryParameters: {'limit': limit},
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((item) =>
              SensorReading.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    });
  }
}
