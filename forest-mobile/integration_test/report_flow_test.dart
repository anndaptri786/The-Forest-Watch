import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:forest_watch/app.dart';
import 'package:forest_watch/core/storage/hive_boxes.dart';
import 'package:forest_watch/core/storage/settings_providers.dart';
import 'package:forest_watch/core/storage/settings_store.dart';
import 'package:forest_watch/core/utils/app_logger.dart';

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out menunggu $finder');
}

Future<void> _pumpUntilAny(
  WidgetTester tester,
  List<Finder> finders, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
    for (final finder in finders) {
      if (finder.evaluate().isNotEmpty) return;
    }
  }
  throw TestFailure('Timed out menunggu salah satu dari $finders');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late final Box<dynamic> settingsBox;

  setUpAll(() async {
    AppLogger.init();
    await Hive.initFlutter();
    settingsBox = await Hive.openBox<dynamic>(HiveBoxes.settings);
    await initializeDateFormatting('id_ID');
  });

  testWidgets('wizard laporan ground-check end-to-end dengan foto',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(SettingsStore(settingsBox)),
        ],
        child: const ForestWatchApp(),
      ),
    );

    final loginButton = find.widgetWithText(FilledButton, 'Masuk');
    final homeFab = find.text('Lapor');
    await _pumpUntilAny(tester, [loginButton, homeFab]);

    if (loginButton.evaluate().isNotEmpty) {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'ID Lencana'),
        'Andi Putra',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'PIN'),
        '456654',
      );
      await tester.tap(loginButton);
      await _pumpUntil(tester, homeFab);
    }

    // Buka wizard dari FAB Beranda.
    await tester.tap(homeFab);
    await _pumpUntil(tester, find.text('Lokasi Kejadian'));
    await _pumpUntil(tester, find.text('Titik GPS terdeteksi'));

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await _pumpUntil(tester, find.text('Deskripsi Lapangan'));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deskripsi *'),
      'Asap tebal terlihat dari pos jaga, api membakar semak di tepi sungai.',
    );

    // Tutup fokus keyboard & settle sebelum scroll.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // Tile urgensi berada di bawah — pastikan benar-benar terlihat lalu tap
    // dengan verifikasi (posisi bisa bergeser setelah animasi scroll).
    final urgency = find.text('Darurat Evakuasi');
    await tester.scrollUntilVisible(
      urgency,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    var selected = false;
    for (var attempt = 0; attempt < 4 && !selected; attempt++) {
      await tester.ensureVisible(urgency);
      await tester.pumpAndSettle();
      await tester.tap(urgency, warnIfMissed: false);
      await tester.pumpAndSettle();
      selected =
          find.byIcon(Icons.radio_button_checked).evaluate().isNotEmpty;
      if (!selected) {
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -120),
        );
        await tester.pumpAndSettle();
      }
    }
    expect(
      selected,
      isTrue,
      reason: 'Tile urgensi Darurat Evakuasi belum terseleksi.',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await _pumpUntil(tester, find.text('Konfirmasi Laporan'));

    // M6: tambahkan foto lewat pipeline FAKE_CAMERA (watermark nyata).
    final addPhoto = find.text('Ambil Foto');
    await tester.scrollUntilVisible(
      addPhoto,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(addPhoto, warnIfMissed: false);
    await _pumpUntil(tester, find.text('1/5'));

    // Kembali ke atas agar kartu hasil (di atas) pasti terbangun.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 800));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(FilledButton, 'Kirim Laporan'));
    await _pumpUntil(
      tester,
      find.textContaining('Laporan terkirim'),
      timeout: const Duration(seconds: 60),
    );
    expect(find.textContaining('REP-'), findsOneWidget);
  });
}
