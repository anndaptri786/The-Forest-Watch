import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/spread_prediction.dart';
import 'prediction_api.dart';

/// Prediksi sebaran api: server-first, lalu hasil terakhir di cache.
class PredictionRepository {
  PredictionRepository({required this.api, required this.cache});

  final PredictionApi api;
  final LocalCacheService cache;

  Future<SpreadPrediction> forHotspot(
    String hotspotId, {
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cached(hotspotId);
      if (cached != null) return cached;
    }
    try {
      final prediction = await api.forHotspot(hotspotId);
      await cache.write(
        HiveBoxes.predictionCache,
        CacheKeys.prediction(hotspotId),
        prediction.toJson(),
      );
      return prediction;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cached(hotspotId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<SpreadPrediction?> _cached(String hotspotId) async {
    final entry = await cache.read(
      HiveBoxes.predictionCache,
      CacheKeys.prediction(hotspotId),
    );
    final data = entry?.data;
    if (data is! Map) return null;
    return SpreadPrediction.fromJson(Map<String, dynamic>.from(data));
  }
}
