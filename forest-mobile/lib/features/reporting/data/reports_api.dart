import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/report_draft.dart';
import '../domain/report_result.dart';

/// Klien HTTP untuk endpoint laporan ground-check.
class ReportsApi {
  ReportsApi(this._dio);

  final Dio _dio;

  /// Kirim laporan (multipart: field teks + foto bukti).
  Future<ReportResult> create(
    ReportDraft draft, {
    List<String> photoPaths = const [],
  }) {
    return mapApiErrors(() async {
      final photoFiles = <MultipartFile>[];
      for (final path in photoPaths) {
        final isPng = path.toLowerCase().endsWith('.png');
        photoFiles.add(
          await MultipartFile.fromFile(
            path,
            filename: path.split(RegExp(r'[\\/]')).last,
            contentType: DioMediaType('image', isPng ? 'png' : 'jpeg'),
          ),
        );
      }

      final data = FormData.fromMap({
        'client_id': draft.clientId,
        'latitude': draft.latitude,
        'longitude': draft.longitude,
        'urgency_status': draft.urgencyStatus.wireName,
        'description': draft.description,
        if (draft.hotspotId != null) 'hotspot_id': draft.hotspotId,
        if (draft.gpsAccuracyM != null) 'gps_accuracy_m': draft.gpsAccuracyM,
        if (draft.estimatedAreaM2 != null)
          'estimated_area_m2': draft.estimatedAreaM2,
        if ((draft.vegetationType ?? '').trim().isNotEmpty)
          'vegetation_type': draft.vegetationType!.trim(),
        if ((draft.windDirection ?? '').trim().isNotEmpty)
          'wind_direction': draft.windDirection!.trim(),
        if (draft.waterAccess != null)
          'water_access': draft.waterAccess!.wireName,
        if (photoFiles.isNotEmpty) 'photo_evidence': photoFiles,
      });

      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/reports',
        data: data,
      );
      return ReportResult.fromJson(response.data!);
    });
  }
}
