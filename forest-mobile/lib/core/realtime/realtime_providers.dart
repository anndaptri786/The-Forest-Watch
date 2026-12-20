import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../storage/settings_providers.dart';
import '../storage/storage_providers.dart';
import 'alert_event.dart';
import 'alert_socket.dart';

/// Soket realtime; dibuat ulang saat sesi login atau base URL berubah.
final alertSocketProvider = Provider<AlertSocket>((ref) {
  final auth = ref.watch(
    authControllerProvider.select(
      (state) => (state.status, state.isLocalOnly),
    ),
  );
  final socket = AlertSocket(
    baseUrl: ref.watch(baseUrlControllerProvider),
    tokenProvider: () => ref.read(tokenStorageProvider).readToken(),
  );
  ref.onDispose(socket.dispose);
  if (auth.$1 == AuthStatus.authenticated && !auth.$2) {
    unawaited(socket.connect());
  }
  return socket;
});

/// Event realtime untuk seluruh aplikasi (notifikasi, refresh data).
final realtimeAlertsProvider = StreamProvider<AlertEvent>((ref) {
  final auth = ref.watch(
    authControllerProvider.select(
      (state) => (state.status, state.isLocalOnly),
    ),
  );
  if (auth.$1 != AuthStatus.authenticated || auth.$2) {
    return const Stream.empty();
  }
  return ref.watch(alertSocketProvider).events;
});
