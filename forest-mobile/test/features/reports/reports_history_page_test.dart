import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:forest_watch/core/sync/sync_status.dart';
import 'package:forest_watch/features/reporting/domain/report_draft.dart';
import 'package:forest_watch/features/reports/domain/stored_report.dart';
import 'package:forest_watch/features/reports/presentation/report_detail_page.dart';
import 'package:forest_watch/features/reports/presentation/reports_history_page.dart';
import 'package:forest_watch/features/reports/presentation/reports_history_providers.dart';

StoredReport _report(
  String clientId, {
  SyncStatus status = SyncStatus.pending,
  String description = 'Asap tebal terlihat dari posko.',
  String? lastError,
}) {
  final time = DateTime(2026, 10, 20, 10, 30);
  return StoredReport(
    clientId: clientId,
    draft: ReportDraft(
      clientId: clientId,
      latitude: -2.53421,
      longitude: 111.45231,
      gpsAccuracyM: 5,
      urgencyStatus: UrgencyStatus.daruratEvakuasi,
      description: description,
      hotspotId: 'HS-20261020-0090',
    ),
    photoPaths: const [],
    createdAt: time,
    updatedAt: time,
    status: status,
    attempts: status == SyncStatus.failed ? 1 : 0,
    lastError: lastError,
    serverReportId:
        status == SyncStatus.synced ? 'REP-20261020-0099' : null,
    serverStatus: status == SyncStatus.synced ? 'VERIFIED_ACTIVE_FIRE' : null,
    serverSyncedAt: status == SyncStatus.synced ? time : null,
  );
}

Widget _wrap(Widget child, List<StoredReport> reports) => ProviderScope(
      overrides: [
        reportsHistoryProvider
            .overrideWith((ref) => Stream.value(reports)),
      ],
      child: MaterialApp(home: child),
    );

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('riwayat menampilkan laporan + filter status', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ReportsHistoryPage(),
        [
          _report(
            'client-synced',
            status: SyncStatus.synced,
            description: 'Api berhasil dipadamkan.',
          ),
          _report(
            'client-failed',
            status: SyncStatus.failed,
            description: 'Butuh bantuan regu.',
            lastError: 'Tidak dapat terhubung ke server.',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Laporan'), findsOneWidget);
    expect(find.text('Semua (2)'), findsOneWidget);
    expect(find.text('Menunggu (0)'), findsOneWidget);
    expect(find.text('Terkirim (1)'), findsOneWidget);
    expect(find.text('Gagal (1)'), findsOneWidget);
    expect(find.text('Tersinkron'), findsOneWidget);
    expect(find.text('Gagal terkirim'), findsOneWidget);

    await tester.tap(find.text('Gagal (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal terkirim'), findsOneWidget);
    expect(find.text('Tersinkron'), findsNothing);
    expect(find.text('Butuh bantuan regu.'), findsOneWidget);
  });

  testWidgets('riwayat kosong menampilkan panduan', (tester) async {
    await tester.pumpWidget(_wrap(const ReportsHistoryPage(), []));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada laporan'), findsOneWidget);
    expect(
      find.textContaining('termasuk laporan yang dibuat saat offline'),
      findsOneWidget,
    );
  });

  testWidgets('detail laporan gagal menampilkan error + tombol kirim ulang',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ReportDetailPage(clientId: 'client-failed'),
        [
          _report(
            'client-failed',
            status: SyncStatus.failed,
            lastError: 'Tidak dapat terhubung ke server.',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(find.text('Data Lapangan'), findsOneWidget);
    expect(find.text('Darurat Evakuasi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kirim Ulang Laporan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kirim Ulang Laporan'), findsOneWidget);
    expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
  });
}
