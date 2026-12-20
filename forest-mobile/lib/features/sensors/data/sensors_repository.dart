import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/sensor_device.dart';
import 'sensors_api.dart';

/// Akses data menara sensor IoT dengan cache lokal.
class SensorsRepository {
  SensorsRepository({required this.api, required this.cache});

  final SensorsApi api;
  final LocalCacheService cache;

  Future<List<SensorDevice>> fetchSensors({bool forceCache = false}) async {
    if (forceCache) {
      final cached = await _cachedSensors();
      if (cached != null) return cached;
    }
    try {
      final items = await api.list();
      await cache.write(
        HiveBoxes.sensorCache,
        CacheKeys.sensorListAll,
        items.map((item) => item.toJson()).toList(),
      );
      return items;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedSensors();
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<List<SensorDevice>?> _cachedSensors() async {
    final entry = await cache.read(
      HiveBoxes.sensorCache,
      CacheKeys.sensorListAll,
    );
    final data = entry?.data;
    if (data is! List) return null;
    return data
        .whereType<Map>()
        .map((item) => SensorDevice.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<SensorDevice> fetchDetail(
    String sensorId, {
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cachedDetail(sensorId);
      if (cached != null) return cached;
    }
    try {
      final sensor = await api.detail(sensorId);
      await _writeDetail(sensor);
      return sensor;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedDetail(sensorId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<SensorDevice?> _cachedDetail(String sensorId) async {
    final entry = await cache.read(
      HiveBoxes.sensorCache,
      CacheKeys.sensorDetail(sensorId),
    );
    final data = entry?.data;
    if (data is! Map) return null;
    return SensorDevice.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<SensorReading>> fetchReadings(
    String sensorId, {
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cachedReadings(sensorId);
      if (cached != null) return cached;
    }
    try {
      final readings = await api.readings(sensorId);
      await cache.write(
        HiveBoxes.sensorCache,
        CacheKeys.sensorReadings(sensorId),
        readings.map((item) => item.toJson()).toList(),
      );
      return readings;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedReadings(sensorId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<List<SensorReading>?> _cachedReadings(String sensorId) async {
    final entry = await cache.read(
      HiveBoxes.sensorCache,
      CacheKeys.sensorReadings(sensorId),
    );
    final data = entry?.data;
    if (data is! List) return null;
    return data
        .whereType<Map>()
        .map((item) => SensorReading.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> _writeDetail(SensorDevice sensor) async {
    await cache.write(
      HiveBoxes.sensorCache,
      CacheKeys.sensorDetail(sensor.sensorId),
      sensor.toJson(),
    );
    final entry = await cache.read(
      HiveBoxes.sensorCache,
      CacheKeys.sensorListAll,
    );
    final data = entry?.data;
    if (data is! List) return;
    final updated = <SensorDevice>[];
    var changed = false;
    for (final item in data.whereType<Map>()) {
      final current =
          SensorDevice.fromJson(Map<String, dynamic>.from(item));
      if (current.sensorId == sensor.sensorId) {
        updated.add(sensor);
        changed = true;
      } else {
        updated.add(current);
      }
    }
    if (!changed) return;
    await cache.write(
      HiveBoxes.sensorCache,
      CacheKeys.sensorListAll,
      updated.map((item) => item.toJson()).toList(),
    );
  }
}
