import '../../features/reporting/data/reports_repository.dart';
import '../../features/reporting/domain/report_draft.dart';
import '../../features/reports/data/report_outbox.dart';
import '../../features/reports/domain/stored_report.dart';
import '../network/api_exception.dart';
import 'sync_status.dart';

/// Mesin sinkronisasi outbox laporan (F-07).
///
/// Aturan:
/// - FIFO berdasarkan `createdAt` agar laporan lama terkirim lebih dulu.
/// - Idempotensi dijaga oleh `client_id` yang dibuat sekali saat laporan
///   disusun; pengiriman ulang tidak menghasilkan duplikat di server.
/// - Kegagalan sementara (jaringan/timeout/server) memakai backoff
///   10 detik → 30 detik → 2 menit → 10 menit, lalu FAILED setelah
///   [maxAttempts] kali dan perlu retry manual.
/// - Kegagalan validasi (422) langsung FAILED tanpa retry otomatis.
class SyncEngine {
  SyncEngine({required this.repository, required this.outbox});

  final ReportsRepository repository;
  final OutboxStore outbox;

  static const int maxAttempts = 5;

  static const List<Duration> retryBackoff = [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
  ];

  bool _running = false;

  bool get isRunning => _running;

  /// Backoff untuk percobaan ke-[attempts] (1-based).
  static Duration backoffFor(int attempts) =>
      retryBackoff[(attempts - 1).clamp(0, retryBackoff.length - 1)];

  /// Mengirim seluruh antrean yang jatuh tempo, berurutan (FIFO).
  ///
  /// [force] mengabaikan jadwal backoff — dipakai saat koneksi pulih atau
  /// pengguna menekan "Sinkronkan". Berhenti pada kegagalan sementara
  /// pertama agar urutan laporan terjaga dan server tidak dibanjiri
  /// percobaan ulang.
  Future<void> flush({bool force = false}) async {
    if (_running) return;
    _running = true;
    try {
      final now = DateTime.now();
      final queue = (await outbox.all())
          .where((report) =>
              report.status == SyncStatus.pending ||
              // Sisa status SYNCING (mis. aplikasi ditutup saat mengirim)
              // dianggap perlu dikirim ulang — aman berkat client_id.
              report.status == SyncStatus.syncing)
          .where((report) => force || report.isDue(now))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      for (final report in queue) {
        final shouldContinue = await _syncOne(report);
        if (!shouldContinue) break;
      }
    } finally {
      _running = false;
    }
  }

  /// Mengembalikan `false` jika antrean harus berhenti (gagal sementara).
  Future<bool> _syncOne(StoredReport report) async {
    final startedAt = DateTime.now();
    final original = report;

    await outbox.put(
      original.copyWith(status: SyncStatus.syncing, updatedAt: startedAt),
    );

    try {
      final result = await repository.submit(
        original.draft,
        photoPaths: original.photoPaths,
      );
      await outbox.put(
        original.copyWith(
          status: SyncStatus.synced,
          attempts: original.attempts + 1,
          updatedAt: DateTime.now(),
          clearError: true,
          clearNextAttempt: true,
          serverReportId: result.reportId,
          serverStatus: result.status,
          serverSyncedAt: result.syncedAt,
          serverDashboardBroadcast: result.dashboardBroadcast,
        ),
      );
      return true;
    } on ValidationException catch (error) {
      await outbox.put(
        original.copyWith(
          status: SyncStatus.failed,
          attempts: original.attempts + 1,
          lastError: error.message,
          updatedAt: DateTime.now(),
          clearNextAttempt: true,
        ),
      );
      // Validasi tidak akan berubah dengan retry; lanjut ke laporan berikutnya.
      return true;
    } on ApiException catch (error) {
      await _recordTransientFailure(original, error.message);
      return false;
    } catch (error) {
      await _recordTransientFailure(original, error.toString());
      return false;
    }
  }

  Future<void> _recordTransientFailure(
    StoredReport original,
    String message,
  ) async {
    final attempts = original.attempts + 1;
    final exhausted = attempts >= maxAttempts;
    await outbox.put(
      original.copyWith(
        status: exhausted ? SyncStatus.failed : SyncStatus.pending,
        attempts: attempts,
        lastError: message,
        updatedAt: DateTime.now(),
        nextAttemptAt: exhausted
            ? null
            : DateTime.now().add(backoffFor(attempts)),
        clearNextAttempt: exhausted,
      ),
    );
  }

  /// Menyimpan laporan baru ke outbox lalu mencoba mengirim segera.
  ///
  /// Laporan selalu tersimpan lebih dulu (local-first), sehingga submit
  /// tetap berhasil saat perangkat offline.
  Future<StoredReport> submitNow(
    ReportDraft draft, {
    required List<String> photoPaths,
  }) async {
    final now = DateTime.now();
    final report = StoredReport(
      clientId: draft.clientId,
      draft: draft,
      photoPaths: photoPaths,
      createdAt: now,
      updatedAt: now,
    );
    await outbox.put(report);
    await flush();
    return outbox.get(draft.clientId) ?? report;
  }

  /// Retry manual untuk laporan gagal (atau yang masih menunggu).
  Future<StoredReport?> retry(String clientId) async {
    final report = outbox.get(clientId);
    if (report == null) return null;
    await outbox.put(
      report.copyWith(
        status: SyncStatus.pending,
        attempts: 0,
        clearError: true,
        clearNextAttempt: true,
        updatedAt: DateTime.now(),
      ),
    );
    await flush();
    return outbox.get(clientId);
  }

  /// Retry semua laporan gagal sekaligus.
  Future<void> retryAllFailed() async {
    final reports = await outbox.all();
    final failed =
        reports.where((report) => report.status == SyncStatus.failed);
    for (final report in failed) {
      await outbox.put(
        report.copyWith(
          status: SyncStatus.pending,
          attempts: 0,
          clearError: true,
          clearNextAttempt: true,
          updatedAt: DateTime.now(),
        ),
      );
    }
    await flush();
  }
}
