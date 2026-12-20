import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/spread_prediction.dart';

/// Klien HTTP prediksi sebaran api (Fase 3).
class PredictionApi {
  PredictionApi(this._dio);

  final Dio _dio;

  Future<SpreadPrediction> forHotspot(String hotspotId) {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/predictions/$hotspotId',
      );
      return SpreadPrediction.fromJson(response.data!);
    });
  }
}
