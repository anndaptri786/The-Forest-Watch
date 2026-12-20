import 'package:hive_ce/hive.dart';

import '../config/app_config.dart';

/// Kontrak penyimpanan preferensi — memudahkan pengujian dengan
/// implementasi in-memory tanpa Hive.
abstract interface class SettingsStoreBase {
  String get baseUrl;
  bool get isDefaultBaseUrl;
  Future<void> saveBaseUrl(String value);
  Future<void> resetBaseUrl();
  Stream<void> watch();

  bool get notificationsEnabled;
  Future<void> saveNotificationsEnabled(bool value);

  /// Batas risiko minimum untuk notifikasi: `CRITICAL`, `WARNING`, atau `LOW`.
  String get notifyMinRisk;
  Future<void> saveNotifyMinRisk(String value);

  /// True bila ranger memilih tema gelap; default tema terang.
  bool get darkMode;
  Future<void> saveDarkMode(bool value);
}

/// Preferensi aplikasi yang tersimpan di box Hive `settings` (F-09).
class SettingsStore implements SettingsStoreBase {
  SettingsStore(this._box);

  final Box<dynamic> _box;

  static const String _baseUrlKey = 'api_base_url';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _notifyMinRiskKey = 'notify_min_risk';
  static const String _darkModeKey = 'dark_mode';

  /// Nilai batas risiko yang valid untuk preferensi notifikasi.
  static const Set<String> notifyRiskValues = {'CRITICAL', 'WARNING', 'LOW'};

  /// Base URL API yang dipakai seluruh permintaan.
  ///
  /// Bila belum pernah diubah ranger, gunakan default dari [AppConfig]
  /// (`--dart-define=API_BASE_URL` atau `10.0.2.2` di emulator Android).
  @override
  String get baseUrl {
    final stored = _box.get(_baseUrlKey);
    if (stored is String && stored.trim().isNotEmpty) return stored.trim();
    return AppConfig.apiBaseUrl;
  }

  /// True bila ranger belum mengubah base URL (masih memakai default).
  @override
  bool get isDefaultBaseUrl => _box.get(_baseUrlKey) == null;

  @override
  Future<void> saveBaseUrl(String value) =>
      _box.put(_baseUrlKey, normalizeBaseUrl(value));

  @override
  Future<void> resetBaseUrl() => _box.delete(_baseUrlKey);

  @override
  Stream<void> watch() => _box.watch();

  @override
  bool get notificationsEnabled =>
      _box.get(_notificationsEnabledKey) as bool? ?? true;

  @override
  Future<void> saveNotificationsEnabled(bool value) =>
      _box.put(_notificationsEnabledKey, value);

  @override
  String get notifyMinRisk {
    final stored = _box.get(_notifyMinRiskKey);
    if (stored is String && notifyRiskValues.contains(stored)) return stored;
    return 'CRITICAL';
  }

  @override
  Future<void> saveNotifyMinRisk(String value) {
    if (!notifyRiskValues.contains(value)) return Future<void>.value();
    return _box.put(_notifyMinRiskKey, value);
  }

  @override
  bool get darkMode => _box.get(_darkModeKey) as bool? ?? false;

  @override
  Future<void> saveDarkMode(bool value) => _box.put(_darkModeKey, value);

  /// Validasi URL server; mengembalikan pesan error atau null bila valid.
  static String? validateBaseUrl(String input) {
    final value = input.trim();
    if (value.isEmpty) return 'URL server tidak boleh kosong.';
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasScheme ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Gunakan URL lengkap, mis. http://192.168.1.10:8081';
    }
    return null;
  }

  /// Membuang spasi dan garis miring di akhir URL.
  static String normalizeBaseUrl(String input) {
    var value = input.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
