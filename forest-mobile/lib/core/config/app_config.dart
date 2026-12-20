import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Konfigurasi global aplikasi.
///
/// Base URL dapat dioverride saat menjalankan aplikasi, mis. untuk device fisik:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8081
abstract final class AppConfig {
  static const String appName = 'The Forest Watch';

  /// Versi aplikasi (selaras dengan `version` di pubspec.yaml).
  static const String appVersion = '1.0.0';
  static const String appBuild = '1';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Simulasi kamera untuk integration test (tanpa perangkat kamera).
  static const bool fakeCamera = bool.fromEnvironment('FAKE_CAMERA');

  /// Base URL default. Alamat server posko dapat diubah dari halaman login
  /// atau Pengaturan (tidak di-hardcode ke IP tertentu di APK).
  ///
  /// Default Android memakai contoh IP LAN posko; ganti sesuai IP PC server.
  /// Untuk emulator gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:8081`.
  static String get apiBaseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://localhost:8081';
    if (Platform.isAndroid) return 'http://192.168.1.10:8081';
    return 'http://localhost:8081';
  }

  /// Prefix versi API sesuai kontrak PRD.
  static const String apiPrefix = '/api/v1';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Upload foto bisa lambat di jaringan lapangan.
  static const Duration sendTimeout = Duration(seconds: 60);
}
