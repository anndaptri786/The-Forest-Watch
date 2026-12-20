import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import '../config/app_config.dart';
import 'api_exception.dart';

typedef TokenProvider = Future<String?> Function();

/// Factory [Dio] dengan konfigurasi standar aplikasi.
abstract final class DioClient {
  static Dio create({
    required String baseUrl,
    TokenProvider? tokenProvider,
    Logger? logger,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: const {'Accept': 'application/json'},
      ),
    );

    if (tokenProvider != null) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final token = await tokenProvider();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          },
        ),
      );
    }

    if (logger != null) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (obj) => logger.d(obj),
        ),
      );
    }

    return dio;
  }
}

/// Menjalankan [run] sambil menormalisasi [DioException] menjadi [ApiException].
Future<T> mapApiErrors<T>(Future<T> Function() run) async {
  try {
    return await run();
  } on DioException catch (error) {
    throw ApiException.fromDio(error);
  }
}
