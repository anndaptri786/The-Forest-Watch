import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/reporting/data/reports_providers.dart';
import '../../features/reports/data/report_outbox.dart';
import 'sync_engine.dart';

/// Outbox Hive (F-07) — dibuka sekali, dipakai bersama oleh wizard,
/// riwayat laporan, dan mesin sinkronisasi.
final reportOutboxProvider = FutureProvider<ReportOutbox>(
  (ref) => ReportOutbox.open(),
);

/// Mesin sinkronisasi laporan dengan repository API.
final syncEngineProvider = FutureProvider<SyncEngine>((ref) async {
  final outbox = await ref.watch(reportOutboxProvider.future);
  return SyncEngine(
    repository: ref.watch(reportsRepositoryProvider),
    outbox: outbox,
  );
});

/// Status konektivitas perangkat; `true` berarti ada jaringan.
///
/// Emisi pertama berasal dari pengecekan langsung agar banner offline
/// langsung benar saat aplikasi dibuka.
final connectivityStatusProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final initial = await connectivity.checkConnectivity();
  yield initial.any((result) => result != ConnectivityResult.none);
  yield* connectivity.onConnectivityChanged
      .map((results) => results.any((result) => result != ConnectivityResult.none));
});
