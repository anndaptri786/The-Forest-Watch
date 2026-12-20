import 'package:dio/dio.dart';

/// Error domain hasil normalisasi [DioException].
sealed class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  /// Menerjemahkan kegagalan Dio menjadi error yang ramah pengguna.
  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badCertificate:
        return const NetworkException();
      case DioExceptionType.cancel:
        return const RequestCancelledException();
      case DioExceptionType.badResponse:
        return _fromResponse(error);
      case DioExceptionType.unknown:
        return ApiUnknownException(error.message ?? error.toString());
    }
  }

  static ApiException _fromResponse(DioException error) {
    final status = error.response?.statusCode ?? 0;
    final detail = _extractDetail(error.response?.data);
    switch (status) {
      case 400:
        return BadRequestException(detail ?? 'Data yang dikirim tidak valid.');
      case 422:
        return ValidationException(detail ?? 'Data yang dikirim tidak valid.');
      case 401:
        return UnauthorizedException(detail);
      case 403:
        return ForbiddenException(detail);
      case 404:
        return NotFoundException(detail);
      case 409:
        return ConflictException(detail);
      default:
        if (status >= 500) {
          return ServerException(
            detail ?? 'Terjadi gangguan di server.',
            status,
          );
        }
        return ApiUnknownException(
          detail ?? 'Terjadi kesalahan tak terduga (HTTP $status).',
          status,
        );
    }
  }

  /// Backend FastAPI mengirim pesan di field `detail`.
  static String? _extractDetail(Object? data) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List) {
        final parts = <String>[];
        for (final item in detail) {
          if (item is Map && item['msg'] is String) {
            parts.add(item['msg'] as String);
          }
        }
        if (parts.isNotEmpty) return parts.join('; ');
      }
    }
    return null;
  }
}

class ApiTimeoutException extends ApiException {
  const ApiTimeoutException()
    : super('Koneksi ke server timeout. Periksa jaringan Anda.');
}

class NetworkException extends ApiException {
  const NetworkException()
    : super('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
}

class RequestCancelledException extends ApiException {
  const RequestCancelledException() : super('Permintaan dibatalkan.');
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([String? message])
    : super(
        message ?? 'Sesi berakhir. Silakan masuk kembali.',
        statusCode: 401,
      );
}

class ForbiddenException extends ApiException {
  const ForbiddenException([String? message])
    : super(
        message ?? 'Anda tidak memiliki akses untuk aksi ini.',
        statusCode: 403,
      );
}

class NotFoundException extends ApiException {
  const NotFoundException([String? message])
    : super(message ?? 'Data tidak ditemukan.', statusCode: 404);
}

class ConflictException extends ApiException {
  const ConflictException([String? message])
    : super(message ?? 'Terjadi konflik data.', statusCode: 409);
}

class BadRequestException extends ApiException {
  const BadRequestException([String? message])
    : super(message ?? 'Data yang dikirim tidak valid.', statusCode: 400);
}

class ValidationException extends ApiException {
  const ValidationException([String? message])
    : super(message ?? 'Data yang dikirim tidak valid.', statusCode: 422);
}

class ServerException extends ApiException {
  const ServerException([String? message, int? statusCode])
    : super(message ?? 'Terjadi gangguan di server.', statusCode: statusCode);
}

class ApiUnknownException extends ApiException {
  const ApiUnknownException([String? message, int? statusCode])
    : super(
        message ?? 'Terjadi kesalahan tak terduga.',
        statusCode: statusCode,
      );
}

/// Server tidak terjangkau dan belum ada salinan lokal untuk data ini.
class OfflineCacheMissException extends ApiException {
  const OfflineCacheMissException([String? message])
    : super(
        message ??
            'Server posko tidak terjangkau dan data ini belum pernah '
                'diunduh. Sinkronkan saat terhubung ke server.',
      );
}

/// True bila error layak dicoba ulang memakai cache lokal.
bool isOfflineFallbackError(Object error) =>
    error is NetworkException ||
    error is ApiTimeoutException ||
    error is ServerException ||
    error is ApiUnknownException;
