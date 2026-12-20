import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/dispatch/data/dispatch_providers.dart';
import '../../features/dispatch/data/dispatch_sync.dart';
import '../../features/home/data/hotspots_providers.dart';
import '../../features/prediction/data/prediction_providers.dart';
import '../../features/sensors/data/sensors_providers.dart';
import '../storage/local_cache_service.dart';
import '../sync/sync_providers.dart';
import 'server_status.dart';

/// Menjalankan health check berkala dan menyegarkan data saat server kembali.
class ServerModeLifecycle extends ConsumerStatefulWidget {
  const ServerModeLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ServerModeLifecycle> createState() =>
      _ServerModeLifecycleState();
}

class _ServerModeLifecycleState extends ConsumerState<ServerModeLifecycle>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _check(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    await ref.read(serverStatusProvider.notifier).checkNow();
  }

  Future<void> _onServerOnline() async {
    final auth = ref.read(authControllerProvider);
    if (!auth.isAuthenticated || auth.isLocalOnly) return;

    await ref.read(authControllerProvider.notifier).refreshProfile();
    if (!mounted) return;
    if (ref.read(authControllerProvider).status != AuthStatus.authenticated) {
      return;
    }

    ref.invalidate(hotspotsProvider);
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(dispatchListProvider);
    ref.invalidate(dispatchDetailProvider);
    ref.invalidate(sensorsProvider);
    ref.invalidate(sensorDetailProvider);
    ref.invalidate(sensorReadingsProvider);
    ref.invalidate(spreadPredictionProvider);
    ref.invalidate(lastCacheSyncProvider);

    try {
      final engine = await ref.read(syncEngineProvider.future);
      await engine.flush(force: true);
    } catch (_) {
      // Best-effort; outbox tetap menyimpan laporan bila gagal.
    }
    try {
      final dispatchSync = await ref.read(dispatchSyncProvider.future);
      final sent = await dispatchSync.flush();
      if (sent > 0) {
        ref.invalidate(dispatchListProvider);
        ref.invalidate(dispatchDetailProvider);
      }
    } catch (_) {
      // Antrean aksi dispatch tetap tersimpan untuk percobaan berikutnya.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(serverStatusProvider, (previous, next) {
      if (next.mode == ServerMode.online &&
          previous?.mode != ServerMode.online) {
        unawaited(_onServerOnline());
      }
      if (next.mode == ServerMode.offline &&
          previous?.mode != ServerMode.offline) {
        // Segarkan waktu sinkron terakhir untuk banner Mode Lapangan.
        ref.invalidate(lastCacheSyncProvider);
      }
    });
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated &&
          !next.isLocalOnly &&
          previous?.status != AuthStatus.authenticated &&
          ref.read(serverStatusProvider).isOnline) {
        unawaited(_onServerOnline());
      }
    });
    return widget.child;
  }
}
