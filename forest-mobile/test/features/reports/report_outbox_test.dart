import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:forest_watch/core/sync/sync_status.dart';
import 'package:forest_watch/features/reporting/domain/report_draft.dart';
import 'package:forest_watch/features/reports/data/report_outbox.dart';
import 'package:forest_watch/features/reports/domain/stored_report.dart';

StoredReport _report(
  String clientId, {
  required DateTime createdAt,
  SyncStatus status = SyncStatus.pending,
}) =>
    StoredReport(
      clientId: clientId,
      draft: ReportDraft(
        clientId: clientId,
        latitude: -2.53421,
        longitude: 111.45231,
        gpsAccuracyM: 4,
        urgencyStatus: UrgencyStatus.butuhBantuan,
        description: 'Api menyebar ke semak.',
        hotspotId: 'HS-20261020-0090',
        estimatedAreaM2: 150,
        vegetationType: 'Semak',
        windDirection: 'timur',
        waterAccess: WaterAccess.far,
      ),
      photoPaths: const ['/data/foto_1.jpg', '/data/foto_2.jpg'],
      createdAt: createdAt,
      updatedAt: createdAt,
      status: status,
    );

void main() {
  late Directory tempDir;
  late ReportOutbox outbox;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('forest_watch_hive_');
    Hive.init(tempDir.path);
    final box = await Hive.openBox<dynamic>('outbox');
    outbox = ReportOutbox(box);
  });

  setUp(() async {
    await outbox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('put + get mempertahankan seluruh field laporan', () async {
    final report = _report(
      'client-1',
      createdAt: DateTime(2026, 10, 20, 10, 30),
      status: SyncStatus.synced,
    ).copyWith(
      attempts: 2,
      serverReportId: 'REP-20261020-0016',
      serverStatus: 'VERIFIED_ACTIVE_FIRE',
      serverSyncedAt: DateTime(2026, 10, 20, 10, 35),
      serverDashboardBroadcast: true,
      clearError: true,
    );
    await outbox.put(report);

    final stored = outbox.get('client-1');

    expect(stored, isNotNull);
    expect(stored!.clientId, 'client-1');
    expect(stored.status, SyncStatus.synced);
    expect(stored.attempts, 2);
    expect(stored.photoPaths, ['/data/foto_1.jpg', '/data/foto_2.jpg']);
    expect(stored.draft.hotspotId, 'HS-20261020-0090');
    expect(stored.draft.urgencyStatus, UrgencyStatus.butuhBantuan);
    expect(stored.draft.waterAccess, WaterAccess.far);
    expect(stored.serverReportId, 'REP-20261020-0016');
    expect(stored.serverStatus, 'VERIFIED_ACTIVE_FIRE');
    expect(stored.serverDashboardBroadcast, isTrue);
    expect(stored.serverSyncedAt, DateTime(2026, 10, 20, 10, 35));
  });

  test('get mengembalikan null untuk client_id tak dikenal', () {
    expect(outbox.get('tidak-ada'), isNull);
  });

  test('all mengurutkan laporan terbaru lebih dulu', () async {
    final base = DateTime(2026, 10, 20, 8);
    await outbox.put(_report('lama', createdAt: base));
    await outbox.put(
      _report('baru', createdAt: base.add(const Duration(minutes: 5))),
    );

    final reports = await outbox.all();

    expect(reports.map((report) => report.clientId), ['baru', 'lama']);
  });

  test('delete & clear menghapus laporan', () async {
    await outbox.put(_report('a', createdAt: DateTime(2026, 10, 20, 8)));
    await outbox.put(_report('b', createdAt: DateTime(2026, 10, 20, 9)));

    await outbox.delete('a');
    expect(outbox.get('a'), isNull);
    expect(await outbox.all(), hasLength(1));

    await outbox.clear();
    expect(await outbox.all(), isEmpty);
  });

  test('watch memancarkan event saat laporan disimpan', () async {
    final future = outbox.watch().first;
    await outbox.put(_report('client-1', createdAt: DateTime(2026, 10, 20, 8)));
    await future.timeout(const Duration(seconds: 2));
  });
}
