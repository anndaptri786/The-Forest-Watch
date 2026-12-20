import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/settings_providers.dart';
import '../storage/storage_providers.dart';
import '../utils/app_logger.dart';
import 'dio_client.dart';

/// Dio utama menuju mock API. Base URL mengikuti pengaturan ranger (F-09)
/// dan otomatis dibuat ulang ketika URL diubah.
final dioProvider = Provider<Dio>((ref) {
  return DioClient.create(
    baseUrl: ref.watch(baseUrlControllerProvider),
    tokenProvider: () => ref.read(tokenStorageProvider).readToken(),
    logger: kDebugMode ? AppLogger.log : null,
  );
});
