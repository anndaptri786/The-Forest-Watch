import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/network/server_status.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/sensor_device.dart';
import 'sensors_api.dart';
import 'sensors_repository.dart';

final sensorsApiProvider = Provider<SensorsApi>(
  (ref) => SensorsApi(ref.watch(dioProvider)),
);

final sensorsRepositoryProvider = Provider<SensorsRepository>(
  (ref) => SensorsRepository(
    api: ref.watch(sensorsApiProvider),
    cache: ref.watch(localCacheProvider),
  ),
);

final sensorsProvider = FutureProvider<List<SensorDevice>>((ref) {
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref
      .watch(sensorsRepositoryProvider)
      .fetchSensors(forceCache: offline);
});

final sensorDetailProvider = FutureProvider.family<SensorDevice, String>(
  (ref, sensorId) {
    final offline = ref.watch(serverStatusProvider).isOffline;
    return ref
        .watch(sensorsRepositoryProvider)
        .fetchDetail(sensorId, forceCache: offline);
  },
);

final sensorReadingsProvider =
    FutureProvider.family<List<SensorReading>, String>(
  (ref, sensorId) {
    final offline = ref.watch(serverStatusProvider).isOffline;
    return ref
        .watch(sensorsRepositoryProvider)
        .fetchReadings(sensorId, forceCache: offline);
  },
);

/// Jumlah menara berstatus ALERT (untuk badge beranda).
final sensorAlertCountProvider = Provider<int>((ref) {
  final sensors = ref.watch(sensorsProvider).value ?? const [];
  return sensors.where((sensor) => sensor.status == SensorStatus.alert).length;
});
