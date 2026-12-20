import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/dashboard_summary.dart';
import '../domain/hotspot.dart';
import 'hotspots_api.dart';

/// Akses data hotspot & ringkasan dashboard dengan fallback cache lokal.
class HotspotsRepository {
  HotspotsRepository({required this.api, required this.cache});

  final HotspotsApi api;
  final LocalCacheService cache;

  Future<List<Hotspot>> fetchHotspots({
    RiskLevel? risk,
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cachedHotspots(risk);
      if (cached != null) return cached;
    }
    try {
      final items = await api.list(limit: 50, risk: risk);
      await _writeList(risk, items);
      return items;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedHotspots(risk);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<List<Hotspot>?> _cachedHotspots(RiskLevel? risk) async {
    final entry = await cache.read(
          HiveBoxes.hotspotsCache,
          CacheKeys.hotspotList(risk?.name),
        ) ??
        await cache.read(HiveBoxes.hotspotsCache, CacheKeys.hotspotListAll);
    if (entry == null) return null;
    final items = _parseList(entry.data);
    if (risk == null) return items;
    return items.where((item) => item.riskLevel == risk).toList();
  }

  Future<Hotspot> fetchDetail(
    String hotspotId, {
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cachedDetail(hotspotId);
      if (cached != null) return cached;
    }
    try {
      final hotspot = await api.detail(hotspotId);
      await cache.write(
        HiveBoxes.hotspotsCache,
        CacheKeys.hotspotDetail(hotspotId),
        hotspot.toJson(),
      );
      return hotspot;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedDetail(hotspotId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<Hotspot?> _cachedDetail(String hotspotId) async {
    final entry = await cache.read(
      HiveBoxes.hotspotsCache,
      CacheKeys.hotspotDetail(hotspotId),
    );
    final json = entry?.data;
    if (json is! Map) return null;
    return Hotspot.fromJson(Map<String, dynamic>.from(json));
  }

  Future<DashboardSummary> fetchSummary({bool forceCache = false}) async {
    if (forceCache) {
      final cached = await _cachedSummary();
      if (cached != null) return cached;
    }
    try {
      final summary = await api.summary();
      await cache.write(
        HiveBoxes.dashboardCache,
        CacheKeys.dashboardSummary,
        summary.toJson(),
      );
      return summary;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedSummary();
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<DashboardSummary?> _cachedSummary() async {
    final entry = await cache.read(
      HiveBoxes.dashboardCache,
      CacheKeys.dashboardSummary,
    );
    final json = entry?.data;
    if (json is! Map) return null;
    return DashboardSummary.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> _writeList(RiskLevel? risk, List<Hotspot> items) async {
    final json = items.map((item) => item.toJson()).toList();
    await cache.write(
      HiveBoxes.hotspotsCache,
      CacheKeys.hotspotList(risk?.name),
      json,
    );
    if (risk == null) return;
    // Daftar terfilter tetap menyimpan salinan semua item yang pernah dilihat
    // agar mode lapangan tidak kosong ketika filter berganti.
    final all = await cache.read(
      HiveBoxes.hotspotsCache,
      CacheKeys.hotspotListAll,
    );
    final merged = <String, Hotspot>{
      for (final item in _parseList(all?.data)) item.hotspotId: item,
      for (final item in items) item.hotspotId: item,
    }.values.toList();
    await cache.write(
      HiveBoxes.hotspotsCache,
      CacheKeys.hotspotListAll,
      merged.map((item) => item.toJson()).toList(),
    );
  }

  List<Hotspot> _parseList(Object? data) {
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Hotspot.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
