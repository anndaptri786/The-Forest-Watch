import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/settings_providers.dart';

/// Mode koneksi ke server posko berdasarkan health check.
enum ServerMode { checking, online, offline }

class ServerStatus {
  const ServerStatus({
    required this.mode,
    required this.baseUrl,
    this.checkedAt,
  });

  final ServerMode mode;
  final String baseUrl;
  final DateTime? checkedAt;

  bool get isOnline => mode == ServerMode.online;
  bool get isOffline => mode == ServerMode.offline;

  ServerStatus copyWith({
    ServerMode? mode,
    String? baseUrl,
    DateTime? checkedAt,
  }) {
    return ServerStatus(
      mode: mode ?? this.mode,
      baseUrl: baseUrl ?? this.baseUrl,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }
}

/// Memeriksa kesehatan server (`GET /api/v1/health`) tanpa mengganggu UI.
///
/// Pengecekan periodik dijalankan oleh [ServerModeLifecycle] agar provider ini
/// tetap murni dan mudah di-override pada widget test.
class ServerStatusNotifier extends Notifier<ServerStatus> {
  bool _checking = false;

  @override
  ServerStatus build() {
    final baseUrl = ref.watch(effectiveBaseUrlProvider);
    return ServerStatus(mode: ServerMode.checking, baseUrl: baseUrl);
  }

  Future<bool> checkNow() async {
    if (_checking) return state.isOnline;
    _checking = true;
    final baseUrl = ref.read(effectiveBaseUrlProvider);
    if (!ref.mounted) return false;
    // Mode sebelumnya dipertahankan selama probing agar tidak memicu
    // transisi online berulang setiap siklus health check.
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
        sendTimeout: const Duration(seconds: 3),
        headers: const {'Accept': 'application/json'},
      ),
    );
    try {
      final response = await dio.get<dynamic>(
        '${AppConfig.apiPrefix}/health',
      );
      if (!ref.mounted) return false;
      final online = response.statusCode == 200;
      state = ServerStatus(
        mode: online ? ServerMode.online : ServerMode.offline,
        baseUrl: baseUrl,
        checkedAt: DateTime.now(),
      );
      return online;
    } catch (_) {
      if (!ref.mounted) return false;
      state = ServerStatus(
        mode: ServerMode.offline,
        baseUrl: baseUrl,
        checkedAt: DateTime.now(),
      );
      return false;
    } finally {
      dio.close(force: true);
      _checking = false;
    }
  }
}

final serverStatusProvider =
    NotifierProvider<ServerStatusNotifier, ServerStatus>(
  ServerStatusNotifier.new,
);
