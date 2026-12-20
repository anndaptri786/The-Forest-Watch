import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/dispatch/data/dispatch_providers.dart';
import '../../features/dispatch/data/dispatch_sync.dart';
import '../network/server_status.dart';
import 'sync_providers.dart';

/// Pemicu sinkronisasi otomatis outbox (F-07):
/// - saat aplikasi pertama dibuka (setelah login),
/// - saat kembali ke foreground,
/// - saat konektivitas pulih,
/// - tepat setelah login berhasil.
class SyncLifecycle extends ConsumerStatefulWidget {
  const SyncLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncLifecycle> createState() => _SyncLifecycleState();
}

class _SyncLifecycleState extends ConsumerState<SyncLifecycle>
    with WidgetsBindingObserver {
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _flush());
    // Retry berkala selama aplikasi di foreground — memastikan laporan
    // terkirim walau tidak ada event konektivitas/lifecycle baru.
    _retryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _flush(),
    );
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _flush(force: true);
    }
  }

  bool get _authenticated {
    final auth = ref.read(authControllerProvider);
    return auth.status == AuthStatus.authenticated && !auth.isLocalOnly;
  }

  Future<void> _flush({bool force = false}) async {
    if (!_authenticated || ref.read(serverStatusProvider).isOffline) return;
    try {
      final engine = await ref.read(syncEngineProvider.future);
      await engine.flush(force: force);
    } catch (_) {
      // Sinkronisasi latar belakang tidak boleh mengganggu UI; kegagalan
      // sudah dicatat di outbox untuk retry berikutnya.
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
    ref.listen(connectivityStatusProvider, (previous, next) {
      if (next.value == true) _flush(force: true);
    });
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated) _flush(force: true);
    });
    return widget.child;
  }
}
