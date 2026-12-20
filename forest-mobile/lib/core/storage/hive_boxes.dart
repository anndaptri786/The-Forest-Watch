/// Nama-nama box Hive yang dipakai aplikasi.
///
/// Box dibuka lazily oleh fitur masing-masing; adapter tipe data
/// didaftarkan pada milestone terkait (M3+).
abstract final class HiveBoxes {
  /// Preferensi aplikasi (mis. onboarding, pilihan tema).
  static const String settings = 'settings';

  /// Profil ranger hasil login terakhir (F-01), untuk dipakai saat offline.
  static const String rangerProfile = 'ranger_profile';

  /// Cache daftar hotspot untuk mode offline (F-02).
  static const String hotspotsCache = 'hotspots_cache';

  /// Cache tugas dispatch, direktori ranger, dan antrean aksi offline.
  static const String dispatchCache = 'dispatch_cache';
  static const String dispatchQueue = 'dispatch_queue';

  /// Cache menara sensor & riwayat pembacaan (Fase 3).
  static const String sensorCache = 'sensor_cache';

  /// Cache hasil prediksi sebaran api (Fase 3).
  static const String predictionCache = 'prediction_cache';

  /// Cache ringkasan dashboard.
  static const String dashboardCache = 'dashboard_cache';

  /// Metadata internal (versi seed, dll.).
  static const String metaCache = 'meta_cache';

  /// Cache riwayat laporan (F-08).
  static const String reportsCache = 'reports_cache';

  /// Antrian laporan menunggu sinkronisasi (F-07 outbox).
  static const String outbox = 'outbox';
}
