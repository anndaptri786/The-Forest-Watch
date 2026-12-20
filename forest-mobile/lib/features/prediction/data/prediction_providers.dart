import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/network/server_status.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/spread_prediction.dart';
import 'prediction_api.dart';
import 'prediction_repository.dart';

final predictionApiProvider = Provider<PredictionApi>(
  (ref) => PredictionApi(ref.watch(dioProvider)),
);

final predictionRepositoryProvider = Provider<PredictionRepository>(
  (ref) => PredictionRepository(
    api: ref.watch(predictionApiProvider),
    cache: ref.watch(localCacheProvider),
  ),
);

final spreadPredictionProvider =
    FutureProvider.family<SpreadPrediction, String>(
  (ref, hotspotId) {
    final offline = ref.watch(serverStatusProvider).isOffline;
    return ref
        .watch(predictionRepositoryProvider)
        .forHotspot(hotspotId, forceCache: offline);
  },
);
