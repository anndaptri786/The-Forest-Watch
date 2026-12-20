import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../utils/app_logger.dart';
import 'cache_keys.dart';
import 'hive_boxes.dart';
import 'local_cache_service.dart';

/// Mengimpor data contoh ke cache lokal saat instalasi pertama.
///
/// Data ini membuat aplikasi tetap bisa dibuka dalam Mode Lapangan sebelum
/// pernah terhubung ke server posko. Saat server online, data server akan
/// menimpa cache ini secara bertahap.
class SeedService {
  SeedService(this.cache);

  final LocalCacheService cache;

  static const int currentVersion = 1;
  static const String assetPath = 'assets/seed/demo_bundle.json';

  Future<void> ensureSeeded() async {
    try {
      final marker = await cache.read(
        HiveBoxes.metaCache,
        CacheKeys.seedVersion,
      );
      if (marker?.data == currentVersion) return;

      // Jangan timpa cache yang sudah berisi data dari server.
      final existing = await cache.read(
        HiveBoxes.hotspotsCache,
        CacheKeys.hotspotListAll,
      );
      if (existing != null) {
        await cache.write(
          HiveBoxes.metaCache,
          CacheKeys.seedVersion,
          currentVersion,
        );
        return;
      }

      final raw = await rootBundle.loadString(assetPath);
      final bundle = jsonDecode(raw);
      if (bundle is! Map) return;
      await _import(Map<String, dynamic>.from(bundle));
      await cache.write(
        HiveBoxes.metaCache,
        CacheKeys.seedVersion,
        currentVersion,
      );
    } catch (error, stack) {
      AppLogger.log.w('Seed import dilewati: $error\n$stack');
    }
  }

  Future<void> _import(Map<String, dynamic> bundle) async {
    final hotspots = _list(bundle['hotspots']);
    await cache.write(
      HiveBoxes.hotspotsCache,
      CacheKeys.hotspotListAll,
      hotspots,
    );
    for (final item in hotspots) {
      final id = item['hotspot_id'];
      if (id is String) {
        await cache.write(
          HiveBoxes.hotspotsCache,
          CacheKeys.hotspotDetail(id),
          item,
        );
      }
    }

    final dashboard = bundle['dashboard'];
    if (dashboard is Map) {
      await cache.write(
        HiveBoxes.dashboardCache,
        CacheKeys.dashboardSummary,
        Map<String, dynamic>.from(dashboard),
      );
    }

    final sensors = _list(bundle['sensors']);
    await cache.write(HiveBoxes.sensorCache, CacheKeys.sensorListAll, sensors);
    for (final item in sensors) {
      final id = item['sensor_id'];
      if (id is String) {
        await cache.write(
          HiveBoxes.sensorCache,
          CacheKeys.sensorDetail(id),
          item,
        );
      }
    }
    final readings = bundle['sensor_readings'];
    if (readings is Map) {
      for (final entry in readings.entries) {
        if (entry.value is List) {
          await cache.write(
            HiveBoxes.sensorCache,
            CacheKeys.sensorReadings('${entry.key}'),
            entry.value,
          );
        }
      }
    }

    final dispatches = _list(bundle['dispatches']);
    await cache.write(
      HiveBoxes.dispatchCache,
      CacheKeys.dispatchListAll,
      dispatches,
    );
    final byRanger = <String, List<Map<String, dynamic>>>{};
    for (final item in dispatches) {
      final id = item['dispatch_id'];
      if (id is String) {
        await cache.write(
          HiveBoxes.dispatchCache,
          CacheKeys.dispatchDetail(id),
          item,
        );
      }
      final rangerId = item['ranger_id'];
      if (rangerId is String) {
        byRanger.putIfAbsent(rangerId, () => []).add(item);
      }
    }
    for (final entry in byRanger.entries) {
      await cache.write(
        HiveBoxes.dispatchCache,
        CacheKeys.dispatchList(entry.key),
        entry.value,
      );
    }

    final predictions = bundle['predictions'];
    if (predictions is Map) {
      for (final entry in predictions.entries) {
        if (entry.value is Map) {
          await cache.write(
            HiveBoxes.predictionCache,
            CacheKeys.prediction('${entry.key}'),
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final rangers = _list(bundle['rangers']);
    await cache.write(
      HiveBoxes.dispatchCache,
      CacheKeys.rangerDirectory,
      rangers,
    );

    final profile = bundle['profile'];
    if (profile is Map) {
      final existingProfile = await cache.read(
        HiveBoxes.rangerProfile,
        CacheKeys.rangerProfile,
      );
      if (existingProfile == null) {
        await cache.write(
          HiveBoxes.rangerProfile,
          CacheKeys.rangerProfile,
          Map<String, dynamic>.from(profile),
        );
      }
    }
  }

  static List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
