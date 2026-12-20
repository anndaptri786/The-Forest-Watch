import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:forest_watch/core/sync/sync_providers.dart';
import 'package:forest_watch/features/home/data/hotspots_providers.dart';
import 'package:forest_watch/features/home/domain/dashboard_summary.dart';
import 'package:forest_watch/features/home/domain/hotspot.dart';
import 'package:forest_watch/features/home/presentation/home_page.dart';
import 'package:forest_watch/features/reports/presentation/reports_history_providers.dart';
import 'package:intl/date_symbol_data_local.dart';

Hotspot _sampleHotspot() => Hotspot(
      hotspotId: 'HS-20261020-0089',
      latitude: -2.53421,
      longitude: 111.45231,
      brightness: 358.4,
      confidence: 85,
      satelliteSource: 'VIIRS-SNPP',
      acquiredAt: DateTime.utc(2026, 10, 20, 10, 15),
      isInsideGeofence: true,
      conservationArea: 'Taman Nasional Sebangau',
      riskLevel: RiskLevel.critical,
      actionRequired: 'IMMEDIATE_GROUND_CHECK',
      alertDispatched: true,
      createdAt: DateTime.utc(2026, 10, 20, 10, 16),
    );

DashboardSummary _sampleSummary() => DashboardSummary(
      totalHotspots: 12,
      criticalAlerts: 5,
      warningAlerts: 3,
      lowMonitoring: 4,
      totalReports: 2,
      reportsToday: 2,
      activeRangers: 1,
      pendingGroundChecks: 3,
      lastUpdated: DateTime.utc(2026, 10, 20, 14, 37, 41),
    );

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  List<Override> baseOverrides({
    bool online = true,
    List<Hotspot>? hotspots,
    AsyncValue<int> pending = const AsyncData(0),
  }) =>
      [
        hotspotsProvider.overrideWith((ref) async => hotspots ?? [_sampleHotspot()]),
        dashboardSummaryProvider.overrideWith((ref) async => _sampleSummary()),
        pendingReportsCountProvider.overrideWithValue(pending),
        connectivityStatusProvider.overrideWith(
          (ref) => Stream.value(online),
        ),
      ];

  testWidgets('HomePage menampilkan ringkasan & daftar hotspot', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Pemantauan'), findsOneWidget);
    expect(find.text('HS-20261020-0089'), findsOneWidget);
    expect(
      find.textContaining('Taman Nasional Sebangau'),
      findsOneWidget,
    );
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Lapor'), findsOneWidget);
    expect(find.textContaining('Mode offline'), findsNothing);
  });

  testWidgets('HomePage menampilkan keadaan kosong', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(hotspots: const []),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada hotspot untuk filter ini.'), findsOneWidget);
  });

  testWidgets('HomePage menampilkan banner laporan menunggu sinkronisasi',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(
          hotspots: const [],
          pending: const AsyncData(2),
        ),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 laporan menunggu sinkronisasi'), findsOneWidget);
    expect(find.text('Sinkronkan'), findsOneWidget);
  });

  testWidgets('HomePage menampilkan indikator mode offline', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides(online: false, hotspots: const []),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode offline'), findsOneWidget);
  });
}
