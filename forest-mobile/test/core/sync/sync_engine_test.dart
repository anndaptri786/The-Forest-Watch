import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/core/network/api_exception.dart';
import 'package:forest_watch/core/sync/sync_engine.dart';
import 'package:forest_watch/core/sync/sync_status.dart';
import 'package:forest_watch/features/reporting/data/reports_repository.dart';
import 'package:forest_watch/features/reporting/domain/report_draft.dart';
import 'package:forest_watch/features/reporting/domain/report_result.dart';
import 'package:forest_watch/features/reports/domain/stored_report.dart';

import '../../support/in_memory_outbox.dart';

class _ScriptedRepository implements ReportsRepository {
  _ScriptedRepository([Iterable<Object?>? outcomes])
      : _outcomes = [...?outcomes];

  final List<Object?> _outcomes;
  final List<String> submittedClientIds = [];

  int get calls => submittedClientIds.length;

  @override
  Future<ReportResult> submit(
    ReportDraft draft, {
    List<String> photoPaths = const [],
  }) async {
    submittedClientIds.add(draft.clientId);
    if (_outcomes.isEmpty) return _success(draft.clientId);
    final outcome = _outcomes.removeAt(0);
    if (outcome is Exception) throw outcome;
    return outcome as ReportResult;
  }

  ReportResult _success(String clientId) => ReportResult(
        reportId: 'REP-20261020-0099',
        status: 'VERIFIED_ACTIVE_FIRE',
        syncedAt: DateTime.utc(2026, 10, 20, 12),
        dashboardBroadcast: true,
      );
}

ReportDraft _draft(String clientId) => ReportDraft(
      clientId: clientId,
      latitude: -2.53421,
      longitude: 111.45231,
      urgencyStatus: UrgencyStatus.terkendali,
      description: 'Asap tipis terlihat dari posko.',
      gpsAccuracyM: 5,
    );

StoredReport _pending(
  String clientId, {
  DateTime? createdAt,
  SyncStatus status = SyncStatus.pending,
  DateTime? nextAttemptAt,
}) {
  final time = createdAt ?? DateTime.now();
  return StoredReport(
    clientId: clientId,
    draft: _draft(clientId),
    photoPaths: const ['/tmp/foto.jpg'],
    createdAt: time,
    updatedAt: time,
    status: status,
    nextAttemptAt: nextAttemptAt,
  );
}

void main() {
  group('SyncEngine.submitNow', () {
    test('sukses → tersimpan SYNCED dengan id laporan server', () async {
      final outbox = InMemoryOutbox();
      final repository = _ScriptedRepository();
      final engine = SyncEngine(repository: repository, outbox: outbox);

      final stored = await engine.submitNow(
        _draft('client-1'),
        photoPaths: const ['/tmp/foto.jpg'],
      );

      expect(stored.status, SyncStatus.synced);
      expect(stored.serverReportId, 'REP-20261020-0099');
      expect(stored.serverStatus, 'VERIFIED_ACTIVE_FIRE');
      expect(stored.serverDashboardBroadcast, isTrue);
      expect(stored.attempts, 1);
      expect(repository.submittedClientIds, ['client-1']);
      expect((await outbox.all()), hasLength(1));
    });

    test('gagal jaringan → PENDING dengan backoff 10 detik', () async {
      final outbox = InMemoryOutbox();
      final repository = _ScriptedRepository([const NetworkException()]);
      final engine = SyncEngine(repository: repository, outbox: outbox);

      final stored = await engine.submitNow(
        _draft('client-1'),
        photoPaths: const ['/tmp/foto.jpg'],
      );

      expect(stored.status, SyncStatus.pending);
      expect(stored.attempts, 1);
      expect(stored.lastError, contains('Tidak dapat terhubung'));
      expect(stored.nextAttemptAt, isNotNull);
      final delay = stored.nextAttemptAt!.difference(DateTime.now());
      expect(delay.inSeconds, inInclusiveRange(5, 10));
    });

    test('gagal 422 → FAILED permanen tanpa retry otomatis', () async {
      final outbox = InMemoryOutbox();
      final repository =
          _ScriptedRepository([const ValidationException('Foto wajib')]);
      final engine = SyncEngine(repository: repository, outbox: outbox);

      final stored = await engine.submitNow(
        _draft('client-1'),
        photoPaths: const [],
      );

      expect(stored.status, SyncStatus.failed);
      expect(stored.lastError, 'Foto wajib');
      expect(stored.nextAttemptAt, isNull);
      expect(stored.attempts, 1);
    });
  });

  test('backoff: 10s → 30s → 2m → 10m (maksimum 10m)', () {
    expect(SyncEngine.backoffFor(1), const Duration(seconds: 10));
    expect(SyncEngine.backoffFor(2), const Duration(seconds: 30));
    expect(SyncEngine.backoffFor(3), const Duration(minutes: 2));
    expect(SyncEngine.backoffFor(4), const Duration(minutes: 10));
    expect(SyncEngine.backoffFor(9), const Duration(minutes: 10));
  });

  test('FIFO: kegagalan sementara menghentikan antrean', () async {
    final outbox = InMemoryOutbox();
    final base = DateTime.now();
    await outbox.put(_pending('client-1', createdAt: base));
    await outbox.put(
      _pending('client-2', createdAt: base.add(const Duration(seconds: 1))),
    );
    final repository = _ScriptedRepository([const NetworkException()]);
    final engine = SyncEngine(repository: repository, outbox: outbox);

    await engine.flush();

    expect(repository.submittedClientIds, ['client-1']);
    expect(outbox.get('client-1')!.status, SyncStatus.pending);
    expect(outbox.get('client-2')!.status, SyncStatus.pending);
    expect(outbox.get('client-2')!.attempts, 0);
  });

  test('laporan yang belum jatuh tempo dilewati', () async {
    final outbox = InMemoryOutbox();
    await outbox.put(
      _pending(
        'client-1',
        nextAttemptAt: DateTime.now().add(const Duration(minutes: 5)),
      ),
    );
    final repository = _ScriptedRepository();
    final engine = SyncEngine(repository: repository, outbox: outbox);

    await engine.flush();

    expect(repository.calls, 0);
  });

  test('flush(force: true) mengabaikan jadwal backoff', () async {
    final outbox = InMemoryOutbox();
    await outbox.put(
      _pending(
        'client-1',
        nextAttemptAt: DateTime.now().add(const Duration(minutes: 5)),
      ),
    );
    final repository = _ScriptedRepository();
    final engine = SyncEngine(repository: repository, outbox: outbox);

    await engine.flush(force: true);

    expect(repository.calls, 1);
    expect(outbox.get('client-1')!.status, SyncStatus.synced);
  });

  test('retry reset attempts lalu kirim ulang dengan client_id sama',
      () async {
    final outbox = InMemoryOutbox();
    final repository = _ScriptedRepository([const NetworkException()]);
    final engine = SyncEngine(repository: repository, outbox: outbox);
    await engine.submitNow(_draft('client-1'), photoPaths: const []);

    final retried = await engine.retry('client-1');

    expect(retried!.status, SyncStatus.synced);
    expect(retried.attempts, 1);
    expect(repository.submittedClientIds, ['client-1', 'client-1']);
  });

  test('5 kegagalan berturut-turut → FAILED, retry manual berhasil',
      () async {
    final outbox = InMemoryOutbox();
    final repository = _ScriptedRepository(
      List.generate(5, (_) => const NetworkException()),
    );
    final engine = SyncEngine(repository: repository, outbox: outbox);
    await engine.submitNow(_draft('client-1'), photoPaths: const []);

    for (var i = 2; i <= SyncEngine.maxAttempts; i++) {
      final current = outbox.get('client-1')!;
      await outbox.put(current.copyWith(clearNextAttempt: true));
      await engine.flush();
    }

    var stored = outbox.get('client-1')!;
    expect(stored.status, SyncStatus.failed);
    expect(stored.attempts, SyncEngine.maxAttempts);
    expect(stored.nextAttemptAt, isNull);

    final retried = await engine.retry('client-1');
    stored = retried!;
    expect(stored.status, SyncStatus.synced);
    expect(repository.calls, SyncEngine.maxAttempts + 1);
    expect(repository.submittedClientIds.toSet(), {'client-1'});
  });

  test('sisa status SYNCING dipulihkan dan dikirim ulang', () async {
    final outbox = InMemoryOutbox();
    await outbox.put(_pending('client-1', status: SyncStatus.syncing));
    final repository = _ScriptedRepository();
    final engine = SyncEngine(repository: repository, outbox: outbox);

    await engine.flush();

    expect(repository.submittedClientIds, ['client-1']);
    expect(outbox.get('client-1')!.status, SyncStatus.synced);
  });
}
