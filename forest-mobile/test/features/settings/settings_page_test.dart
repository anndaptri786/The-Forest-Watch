import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forest_watch/core/config/app_config.dart';
import 'package:forest_watch/core/storage/local_data_service.dart';
import 'package:forest_watch/core/storage/settings_providers.dart';
import 'package:forest_watch/core/storage/settings_store.dart';
import 'package:forest_watch/core/sync/sync_providers.dart';
import 'package:forest_watch/features/settings/presentation/settings_page.dart';

class _InMemorySettingsStore implements SettingsStoreBase {
  String? _value;
  bool _notificationsEnabled = true;
  String _notifyMinRisk = 'CRITICAL';
  bool _darkMode = false;

  @override
  String get baseUrl => _value ?? AppConfig.apiBaseUrl;

  @override
  bool get isDefaultBaseUrl => _value == null;

  @override
  bool get notificationsEnabled => _notificationsEnabled;

  @override
  String get notifyMinRisk => _notifyMinRisk;

  @override
  Future<void> saveNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
  }

  @override
  Future<void> saveNotifyMinRisk(String value) async {
    _notifyMinRisk = value;
  }

  @override
  bool get darkMode => _darkMode;

  @override
  Future<void> saveDarkMode(bool value) async {
    _darkMode = value;
  }

  @override
  Future<void> saveBaseUrl(String value) async {
    _value = SettingsStore.normalizeBaseUrl(value);
  }

  @override
  Future<void> resetBaseUrl() async {
    _value = null;
  }

  @override
  Stream<void> watch() => const Stream<void>.empty();
}

class _FakeLocalDataService extends LocalDataService {
  int calls = 0;

  @override
  Future<int> clearLocalData() async {
    calls += 1;
    return 3;
  }
}

void main() {
  Widget buildPage({
    LocalDataService? localData,
    Stream<bool>? online,
    SettingsStoreBase? store,
  }) {
    return ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(store ?? _InMemorySettingsStore()),
        localDataServiceProvider.overrideWithValue(
          localData ?? LocalDataService(),
        ),
        connectivityStatusProvider.overrideWith(
          (ref) => online ?? Stream.value(true),
        ),
      ],
      child: const MaterialApp(home: SettingsPage()),
    );
  }

  testWidgets('menampilkan base URL, versi, dan status koneksi',
      (tester) async {
    await tester.pumpWidget(buildPage());
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text(AppConfig.apiBaseUrl), findsOneWidget);
    expect(find.text('${AppConfig.appVersion}+${AppConfig.appBuild}'),
        findsOneWidget);
    expect(find.text('Online'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Hapus data lokal'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Hapus data lokal'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('mengubah base URL lewat dialog', (tester) async {
    final store = _InMemorySettingsStore();
    await tester.pumpWidget(buildPage(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Base URL API'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'http://192.168.1.9:8081/');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(store.baseUrl, 'http://192.168.1.9:8081');
    expect(find.text('http://192.168.1.9:8081'), findsOneWidget);
    expect(find.text('Base URL server diperbarui.'), findsOneWidget);
  });

  testWidgets('menolak URL tidak valid tanpa menutup dialog', (tester) async {
    final store = _InMemorySettingsStore();
    await tester.pumpWidget(buildPage(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Base URL API'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bukan-url');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('Gunakan URL lengkap, mis. http://192.168.1.10:8081'),
      findsOneWidget,
    );
    expect(store.isDefaultBaseUrl, isTrue);
  });

  testWidgets('hapus data lokal meminta konfirmasi', (tester) async {
    final fake = _FakeLocalDataService();
    await tester.pumpWidget(buildPage(localData: fake));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Hapus data lokal'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus data lokal'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus data'));
    await tester.pumpAndSettle();

    expect(fake.calls, 1);
    expect(find.text('Data lokal dibersihkan (3 item).'), findsOneWidget);
  });

  testWidgets('menampilkan status offline', (tester) async {
    await tester.pumpWidget(buildPage(online: Stream.value(false)));
    await tester.pumpAndSettle();

    expect(
      find.text('Offline — data disimpan dan dikirim otomatis.'),
      findsOneWidget,
    );
  });
}
