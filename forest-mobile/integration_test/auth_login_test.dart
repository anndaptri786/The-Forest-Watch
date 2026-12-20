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

/// End-to-end di device/emulator: splash → login → mock API → beranda.
///
/// Prasyarat: mock backend berjalan di host mesin.
/// Emulator menjangkau host via `http://10.0.2.2:8081`; HP fisik lewat
/// `adb reverse tcp:8081 tcp:8081` + `--dart-define=API_BASE_URL`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late final Box<dynamic> settingsBox;

  setUpAll(() async {
    // Bootstrap minimal seperti `main()` agar jalur test setara app nyata.
    AppLogger.init();
    await Hive.initFlutter();
    settingsBox = await Hive.openBox<dynamic>(HiveBoxes.settings);
    await initializeDateFormatting('id_ID');
  });

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('$finder tidak ditemukan dalam ${timeout.inSeconds} detik.');
  }

  Future<Finder> pumpUntilAny(
    WidgetTester tester,
    List<Finder> finders, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 250));
      for (final finder in finders) {
        if (finder.evaluate().isNotEmpty) return finder;
      }
    }
    fail('Tidak ada dari ${finders.length} finder yang muncul dalam '
        '${timeout.inSeconds} detik.');
  }

  testWidgets('login ranger end-to-end ke mock server', (tester) async {
    final loginButton = find.widgetWithText(FilledButton, 'Masuk');
    final homeFab = find.text('Lapor');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(SettingsStore(settingsBox)),
        ],
        child: const ForestWatchApp(),
      ),
    );

    // Splash memulihkan sesi: langsung ke beranda bila token masih valid,
    // atau tampilkan halaman login.
    final first = await pumpUntilAny(tester, [loginButton, homeFab]);

    if (first == loginButton) {
      await tester.enterText(
        find.byType(TextFormField).first,
        'Andi Putra',
      );
      await tester.enterText(find.byType(TextFormField).last, '456654');
      await tester.tap(loginButton);

      // Login sukses → router mengalihkan ke beranda (FAB 'Lapor').
      await pumpUntilFound(tester, homeFab);
    }

    expect(homeFab, findsOneWidget);
  });
}
