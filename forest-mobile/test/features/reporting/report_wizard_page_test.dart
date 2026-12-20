import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/core/location/location_providers.dart';
import 'package:forest_watch/core/location/location_service.dart';
import 'package:forest_watch/features/reporting/data/reports_providers.dart';
import 'package:forest_watch/features/reporting/data/reports_repository.dart';
import 'package:forest_watch/features/reporting/domain/report_draft.dart';
import 'package:forest_watch/features/reporting/domain/report_result.dart';
import 'package:forest_watch/features/reporting/presentation/report_wizard_controller.dart';
import 'package:forest_watch/features/reporting/presentation/report_wizard_page.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeLocationService extends LocationService {
  @override
  Future<GeoPoint> currentPosition() async => GeoPoint(
        latitude: -2.53421,
        longitude: 111.45231,
        accuracyM: 5,
        capturedAt: DateTime.utc(2026, 10, 20, 12),
      );
}

class _FakeReportsRepository implements ReportsRepository {
  @override
  Future<ReportResult> submit(
    ReportDraft draft, {
    List<String> photoPaths = const [],
  }) async =>
      ReportResult(
        reportId: 'REP-20261020-0099',
        status: 'VERIFIED_ACTIVE_CONTROL',
        syncedAt: DateTime.utc(2026, 10, 20, 12),
        dashboardBroadcast: true,
      );
}

Widget _buildPage() {
  return ProviderScope(
    overrides: [
      locationServiceProvider.overrideWithValue(_FakeLocationService()),
      reportsRepositoryProvider.overrideWithValue(_FakeReportsRepository()),
    ],
    child: const MaterialApp(home: ReportWizardPage()),
  );
}

class _StubWizardController extends ReportWizardController {
  _StubWizardController(this._initial);

  final ReportWizardState _initial;

  @override
  ReportWizardState build() => _initial;

  @override
  Future<void> init({String? hotspotId}) async {}
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('langkah lokasi menampilkan koordinat GPS lalu lanjut ke form',
      (tester) async {
    await tester.pumpWidget(_buildPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Lokasi Kejadian'), findsOneWidget);
    expect(find.text('Titik GPS terdeteksi'), findsOneWidget);
    expect(find.textContaining('Akurasi ±5 m'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Deskripsi Lapangan'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Deskripsi *'), findsOneWidget);
  });

  testWidgets('form deskripsi kosong menampilkan pesan validasi',
      (tester) async {
    await tester.pumpWidget(_buildPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pump();

    expect(find.text('Deskripsi minimal 10 karakter.'), findsOneWidget);
  });

  testWidgets('urgensi belum dipilih → snackbar peringatan', (tester) async {
    await tester.pumpWidget(_buildPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deskripsi *'),
      'Asap tebal terlihat dari posko.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pump();

    expect(find.text('Pilih status urgensi lapangan.'), findsOneWidget);
  });

  testWidgets('status antrean offline menampilkan kartu laporan tersimpan',
      (tester) async {
    final state = ReportWizardState(
      step: 2,
      clientId: '12345678-abcd-efgh',
      queued: true,
      location: GeoPoint(
        latitude: -2.53421,
        longitude: 111.45231,
        accuracyM: 5,
        capturedAt: DateTime.utc(2026, 10, 20, 12),
      ),
      urgencyStatus: UrgencyStatus.terkendali,
      description: 'Api kecil dapat dipadamkan sendiri.',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportWizardProvider.overrideWith(() => _StubWizardController(state)),
        ],
        child: const MaterialApp(home: ReportWizardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan tersimpan'), findsOneWidget);
    expect(find.text('Lihat Riwayat Laporan'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Selesai'), findsOneWidget);
  });
}
