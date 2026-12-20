import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'hive_boxes.dart';

/// Satu nilai cache beserta waktu penulisannya.
class CacheEntry {
  const CacheEntry({required this.data, required this.cachedAt});

  final dynamic data;
  final DateTime cachedAt;
}

/// Cache JSON di atas Hive untuk mode hybrid (server + lapangan).
///
/// Semua nilai disimpan sebagai map `{data, cached_at}` sehingga data mentah
/// dari API bisa dipakai kembali tanpa adapter Hive tambahan.
class LocalCacheService {
  final Map<String, Future<Box<dynamic>>> _opening = {};

  Future<Box<dynamic>> _box(String name) {
    return _opening.putIfAbsent(name, () async {
      if (Hive.isBoxOpen(name)) return Hive.box<dynamic>(name);
      return Hive.openBox<dynamic>(name);
    });
  }

  Future<void> write(String boxName, String key, Object? data) async {
    final box = await _box(boxName);
    await box.put(key, <String, dynamic>{
      'data': data,
      'cached_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<CacheEntry?> read(String boxName, String key) async {
    final box = await _box(boxName);
    final value = box.get(key);
    if (value is! Map) return null;
    final cachedAt = DateTime.tryParse('${value['cached_at'] ?? ''}');
    return CacheEntry(
      data: value['data'],
      cachedAt: (cachedAt ?? DateTime.now()).toLocal(),
    );
  }

  Future<DateTime?> cachedAt(String boxName, String key) async {
    return (await read(boxName, key))?.cachedAt;
  }

  Future<void> delete(String boxName, String key) async {
    final box = await _box(boxName);
    await box.delete(key);
  }

  Future<List<String>> keys(String boxName) async {
    final box = await _box(boxName);
    return box.keys.whereType<String>().toList();
  }

  Future<DateTime?> latestCachedAt(Iterable<String> boxNames) async {
    DateTime? latest;
    for (final name in boxNames) {
      final box = await _box(name);
      for (final value in box.values) {
        if (value is! Map) continue;
        final parsed = DateTime.tryParse('${value['cached_at'] ?? ''}');
        if (parsed == null) continue;
        final local = parsed.toLocal();
        if (latest == null || local.isAfter(latest)) latest = local;
      }
    }
    return latest;
  }

  Future<void> clear(Iterable<String> boxNames) async {
    for (final name in boxNames) {
      final box = await _box(name);
      await box.clear();
    }
  }
}

final localCacheProvider =
    Provider<LocalCacheService>((ref) => LocalCacheService());

/// Waktu sinkronisasi cache terakhir (untuk banner mode lapangan).
final lastCacheSyncProvider = FutureProvider<DateTime?>((ref) async {
  try {
    return await ref.watch(localCacheProvider).latestCachedAt(const [
      HiveBoxes.hotspotsCache,
      HiveBoxes.dashboardCache,
      HiveBoxes.dispatchCache,
      HiveBoxes.sensorCache,
      HiveBoxes.predictionCache,
    ]);
  } catch (_) {
    return null;
  }
});
