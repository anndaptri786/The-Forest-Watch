import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'settings_store.dart';

/// Wajib dioverride pada `ProviderScope` setelah box `settings` dibuka
/// (lihat `main.dart`).
final settingsStoreProvider = Provider<SettingsStoreBase>((ref) {
  throw UnimplementedError(
    'settingsStoreProvider harus dioverride di ProviderScope.',
  );
});

/// Base URL API aktif (F-09). Perubahan langsung memicu ulang [dioProvider].
class BaseUrlController extends Notifier<String> {
  @override
  String build() => ref.watch(settingsStoreProvider).baseUrl;

  Future<void> update(String value) async {
    final store = ref.read(settingsStoreProvider);
    await store.saveBaseUrl(value);
    state = store.baseUrl;
  }

  Future<void> resetToDefault() async {
    final store = ref.read(settingsStoreProvider);
    await store.resetBaseUrl();
    state = store.baseUrl;
  }
}

final baseUrlControllerProvider =
    NotifierProvider<BaseUrlController, String>(BaseUrlController.new);

/// Base URL aman dibaca walau `settingsStoreProvider` belum dioverride
/// (mis. halaman login pada widget test).
final effectiveBaseUrlProvider = Provider<String>((ref) {
  try {
    return ref.watch(baseUrlControllerProvider);
  } catch (_) {
    // Termasuk ProviderException saat store belum dioverride pada test.
    return AppConfig.apiBaseUrl;
  }
});

/// Mode tema aktif (terang/gelap) yang tersimpan di box `settings`.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    try {
      return ref.watch(settingsStoreProvider).darkMode
          ? ThemeMode.dark
          : ThemeMode.light;
    } catch (_) {
      // Store belum dioverride (mis. widget test): tetap aman.
      return ThemeMode.light;
    }
  }

  Future<void> setDark(bool value) async {
    final store = ref.read(settingsStoreProvider);
    await store.saveDarkMode(value);
    state = store.darkMode ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() => setDark(state != ThemeMode.dark);
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

/// True bila tema gelap sedang aktif (aman bila store belum tersedia).
final isDarkModeProvider = Provider<bool>((ref) {
  try {
    return ref.watch(themeModeProvider) == ThemeMode.dark;
  } catch (_) {
    return false;
  }
});
