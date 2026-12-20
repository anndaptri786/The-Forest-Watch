import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../domain/stored_report.dart';

/// Daftar laporan lokal (outbox + riwayat), diperbarui real-time setiap
/// kali box Hive berubah (F-08).
final reportsHistoryProvider =
    StreamProvider<List<StoredReport>>((ref) async* {
  final outbox = await ref.watch(reportOutboxProvider.future);
  yield await outbox.all();
  await for (final _ in outbox.watch()) {
    yield await outbox.all();
  }
});

/// Jumlah laporan yang belum terkirim (badge di Beranda).
final pendingReportsCountProvider = Provider<AsyncValue<int>>((ref) {
  return ref.watch(reportsHistoryProvider).whenData(
        (reports) => reports.where((report) => report.awaitingSync).length,
      );
});
