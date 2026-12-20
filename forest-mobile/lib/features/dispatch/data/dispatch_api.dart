import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/domain/ranger_profile.dart';
import '../../home/domain/hotspot.dart';
import '../domain/dispatch_task.dart';

/// Klien HTTP untuk tugas dispatch (Fase 2).
class DispatchApi {
  DispatchApi(this._dio);

  final Dio _dio;

  Future<List<DispatchTask>> list({
    DispatchStatus? status,
    String? rangerId,
    int limit = 50,
  }) {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/dispatches',
        queryParameters: {
          'limit': limit,
          if (status != null) 'status': status.wireName,
          if (rangerId != null && rangerId.isNotEmpty) 'ranger_id': rangerId,
        },
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((item) =>
              DispatchTask.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    });
  }

  Future<DispatchTask> detail(String dispatchId) {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/dispatches/$dispatchId',
      );
      return DispatchTask.fromJson(response.data!);
    });
  }

  Future<DispatchTask> action(
    String dispatchId,
    String action, {
    String? notes,
    String? reportId,
    String? clientActionId,
  }) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/dispatches/$dispatchId/$action',
        data: {
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (reportId != null && reportId.isNotEmpty) 'report_id': reportId,
          if (clientActionId != null && clientActionId.isNotEmpty)
            'client_action_id': clientActionId,
        },
      );
      return DispatchTask.fromJson(response.data!);
    });
  }

  Future<DispatchTask> create({
    required String hotspotId,
    String? rangerId,
    String? notes,
    RiskLevel? priority,
  }) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/dispatches',
        data: {
          'hotspot_id': hotspotId,
          if (rangerId != null && rangerId.isNotEmpty) 'ranger_id': rangerId,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (priority != null) 'priority': priority.name.toUpperCase(),
        },
      );
      return DispatchTask.fromJson(response.data!);
    });
  }

  Future<List<RangerProfile>> rangers() {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/rangers',
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((item) =>
              RangerProfile.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    });
  }
}
