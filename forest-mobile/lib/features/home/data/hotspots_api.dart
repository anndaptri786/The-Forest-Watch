import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/dashboard_summary.dart';
import '../domain/hotspot.dart';

/// Klien HTTP untuk endpoint hotspot & ringkasan dashboard.
class HotspotsApi {
  HotspotsApi(this._dio);

  final Dio _dio;

  Future<List<Hotspot>> list({int limit = 50, RiskLevel? risk}) {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/hotspots',
        queryParameters: {
          'limit': limit,
          if (risk != null) 'risk': risk.name.toUpperCase(),
        },
      );
      final items = response.data ?? const [];
      return items
          .map((item) => Hotspot.fromJson(item as Map<String, dynamic>))
          .toList();
    });
  }

  Future<Hotspot> detail(String hotspotId) {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/hotspots/$hotspotId',
      );
      return Hotspot.fromJson(response.data!);
    });
  }

  Future<DashboardSummary> summary() {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/dashboard/summary',
      );
      return DashboardSummary.fromJson(response.data!);
    });
  }
}
