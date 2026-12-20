# The Forest Watch — Aplikasi Mobile

Aplikasi Flutter untuk ranger hutan: menerima hotspot kebakaran, melakukan ground-check, dan mengirim laporan lapangan dengan foto berwatermark — **tetap berfungsi penuh saat offline**.

## Stack

| Komponen | Versi / Catatan |
|---|---|
| Flutter | 3.47.7 (stable) |
| State management | Riverpod 3 |
| Routing | go_router |
| HTTP | Dio |
| Penyimpanan lokal | Hive CE (`hive_ce`, `hive_ce_flutter`) |
| Lokasi | geolocator + permission_handler 12.x |
| Kamera | camera + `image` (watermark burned-in) |
| Konektivitas | connectivity_plus 7.x |
| Notifikasi | flutter_local_notifications (core library desugaring aktif) |

## Menjalankan

### Emulator Android

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
```

Base URL default build (HP fisik) adalah contoh IP LAN `http://192.168.1.10:8081`
dan dapat diubah dari halaman login / **Pengaturan → Base URL API**.
`10.0.2.2` adalah localhost host hanya untuk emulator Android.

### Device fisik

Via USB (mode pengembangan):

```powershell
adb reverse tcp:8081 tcp:8081
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8081
```

Atau bila HP dan PC berada di WiFi yang sama (mode hybrid, tanpa USB):

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8081
```

Base URL juga bisa diubah langsung dari **halaman login** atau
**Profil → Pengaturan Aplikasi** tanpa build ulang. Panduan hybrid lengkap:
[`../docs/HYBRID_MODE.md`](../docs/HYBRID_MODE.md) dan
[`../docs/APK_RELEASE.md`](../docs/APK_RELEASE.md).

### Flag development

| Flag | Efek |
|---|---|
| `FAKE_LOCATION=true` | Koordinat tetap (untuk demo/uji tanpa GPS) |
| `FAKE_CAMERA=true` | Kamera palsu menghasilkan foto uji berwatermark |
| `API_BASE_URL=...` | Menimpa base URL default |

Contoh build demo lengkap (GPS/kamera palsu):

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://127.0.0.1:8081 --dart-define=FAKE_LOCATION=true --dart-define=FAKE_CAMERA=true
```

## Build Release

Build APK hybrid **GPS dan kamera asli** (tanpa flag fake) untuk dibagikan
lewat Google Drive/Telegram — tanpa IP server yang dikunci:

```powershell
$env:GRADLE_USER_HOME='C:\Users\Ikanerss\.gradle'   # Windows: cache Gradle (opsional)
flutter build apk --release
```

Hasil: `build/app/outputs/flutter-apk/app-release.apk` (satu APK universal).
Bila ingin default base URL lain saat build:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.10:8081
```

Build lama untuk handoff USB (backend di `127.0.0.1` lewat `adb reverse`):

```powershell
flutter build apk --release --dart-define=API_BASE_URL=http://127.0.0.1:8081
```

> **Signing:** `android/app/build.gradle.kts` membaca `android/key.properties`
> dan keystore rilis. Bila file itu belum ada, build release memakai debug
> keystore + peringatan Gradle (hanya untuk uji lokal, jangan dibagikan).
> Langkah membuat keystore, distribusi APK, dan pengaturan server WiFi ada di
> [`../docs/APK_RELEASE.md`](../docs/APK_RELEASE.md).

## Arsitektur

```
lib/
├── core/
│   ├── config/        # AppConfig (nama app, base URL default, versi, flag fake)
│   ├── network/       # DioClient, ApiException, server_status, ServerModeLifecycle
│   ├── storage/       # HiveBoxes, LocalCacheService, CacheKeys, SeedService,
│   │                  # SettingsStore, LocalDataService
│   ├── sync/          # SyncEngine (outbox), SyncLifecycle, SyncStatus
│   ├── location/      # LocationService + provider
│   ├── camera/        # WatermarkService
│   ├── notifications/ # NotificationService (channel Android) + provider
│   ├── realtime/      # AlertSocket WebSocket, parser, AlertLifecycle
│   ├── router/        # AppRoutes + GoRouter (redirect berbasis sesi)
│   └── theme/         # AppPalette (Light/Dark), AppTheme, clean_ui
├── features/
│   ├── auth/          # F-01 login, daftar akun, sesi, profil & peran
│   ├── accounts/      # Kelola Akun (khusus admin): persetujuan, peran, PIN, status
│   ├── home/          # F-02 dashboard + daftar hotspot + banner offline/pending/tugas
│   ├── incidents/     # F-03 detail hotspot + overlay prediksi
│   ├── reporting/     # F-04/F-05/F-06 wizard + kamera + upload
│   ├── reports/       # F-07/F-08 outbox, riwayat, detail status
│   ├── alerts/        # preferensi notifikasi (on/off + ambang risiko)
│   ├── dispatch/      # Fase 2 daftar/detail/form tugas ground-check
│   ├── sensors/       # Fase 3 daftar/detail/grafik menara IoT
│   ├── prediction/    # Fase 3 kartu prediksi + peta sebaran
│   ├── profile/       # profil + shortcut dispatch/sensor/pengaturan
│   └── settings/      # F-09 pengaturan tema, server, notifikasi & data
└── main.dart          # inisialisasi Hive, seed demo, notifikasi, ProviderScope
```

### Tema terang / gelap

- Warna diambil dari `AppPalette` (`lib/core/theme/app_colors.dart`) melalui
  `context.palette`; light/dark memakai token yang sama dengan desain Clean.
- Tombol **Mode gelap** ada di **Pengaturan → Tampilan** dan tersimpan di Hive
  (`settings` box, key `dark_mode`, default terang). `themeModeProvider`
  menghubungkannya ke `MaterialApp.router`.

### Alur offline-first (F-07)

1. Wizard menyusun `ReportDraft` + foto (tersimpan permanen di `report_photos/`).
2. `SyncEngine.submitNow()` menulis `StoredReport` ke box Hive `outbox` (status `pending`), lalu mencoba kirim langsung.
3. Bila gagal sementara: status tetap `pending`, `attempts` bertambah, `nextAttemptAt` dihitung dengan backoff **10 dtk → 30 dtk → 2 mnt → 10 mnt** (maks 5 percobaan → `failed`).
4. Sinkronisasi otomatis dipicu saat: koneksi pulih, app kembali foreground, timer 30 dtk, pull-to-refresh, tombol "Sinkronkan", atau login.
5. `client_id` UUID dikirim ke server; replay aman (server merespons 200 dengan `report_id` yang sama → tidak ada duplikat).
6. `SyncLifecycle` global menangani trigger; halaman Riwayat menampilkan status & detail, dan menyediakan kirim ulang manual.

### Fase 2 & 3

- **Realtime**: `AlertSocket` terhubung ke `ws://<base>/ws/alerts?token=JWT`, reconnect backoff 2–60 dtk. `AlertLifecycle` mengubah event menjadi notifikasi lokal, menyegarkan provider, dan membuka rute saat notifikasi diketuk.
- **Dispatch**: `features/dispatch` (ranger: terima/tolak/jalan/selesai; admin: buat/batalkan). Laporan ground-check otomatis menutup tugas yang cocok di backend.
- **Sensor**: `features/sensors` menampilkan 6 menara contoh, status ALERT/OFFLINE/ONLINE, metrik terakhir, dan grafik tren tanpa dependency chart tambahan.
- **Prediksi**: `features/prediction` mengambil `/api/v1/predictions/{id}` dan menggambar polygon GeoJSON per horizon di `flutter_map` + tile OSM.

### Mode hybrid (server posko + lapangan)

- **Health check**: `ServerStatusNotifier` memanggil `GET /api/v1/health` tiap 20 dtk (timeout 3 dtk) dan saat app kembali foreground; `ServerModeLifecycle` menyegarkan provider + mengirim outbox/antrean saat server kembali online.
- **Cache Hive**: `LocalCacheService` menyimpan data API mentah + `cached_at` di box `hotspots_cache`, `dashboard_cache`, `dispatch_cache`, `sensor_cache`, `prediction_cache`, `ranger_profile`, `meta_cache`. Repository mencoba server dulu, lalu fallback ke cache saat error jaringan/timeout (`OfflineCacheMissException` bila belum ada).
- **Mode Lapangan**: `SeedService` mengimpor `assets/seed/demo_bundle.json` saat instalasi pertama (hotspot, sensor + 24 bacaan, dispatch, prediksi, profil contoh). Halaman login menampilkan **Masuk Mode Lapangan (offline)** bila profil tersedia; `AuthState.isLocalOnly` menandai sesi tanpa token. Profil dari token tersimpan dipulihkan dari cache lebih dulu, lalu divalidasi ulang saat server online.
- **Antrean dispatch**: aksi yang gagal saat offline disimpan di `dispatch_queue` dengan `client_action_id`; UI langsung menampilkan status optimistis. `DispatchSyncService` mengirim ulang saat online; server menyimpan `processed_action_ids` (idempoten) dan menang bila terjadi konflik (409).
- **Banner**: beranda menampilkan **Mode offline — data lokal terakhir ...** (dengan waktu sinkron) atau **Mode Lapangan — server posko terdeteksi** untuk login; Pengaturan menampilkan status **Server posko** (Terhubung / Tidak terjangkau) dan tombol **Periksa**.

## Testing

```powershell
flutter analyze
flutter test
```

Cakupan: `SyncEngine` (FIFO, backoff, idempotensi, pemulihan status `syncing`), `ReportOutbox`, `SettingsStore`, `BaseUrlController`, controller wizard, halaman Home/Riwayat/Detail/Pengaturan.

Integration test (`integration_test/`) membutuhkan backend berjalan dan device; pada sebagian perangkat `flutter test integration_test` dapat macet setelah instalasi, sehingga verifikasi E2E dilakukan manual via `adb` (lihat `docs/DEVELOPMENT_PLAN.md` bagian troubleshooting).

## Troubleshooting

- **Build gagal karena Gradle cache**: set `$env:GRADLE_USER_HOME='C:\Users\Ikanerss\.gradle'` sebelum build.
- **`localhost` tidak bisa diakses dari HP**: jalankan `adb reverse tcp:8081 tcp:8081` atau pakai IP LAN PC.
- **App menampilkan layar hitam setelah integration test**: `flutter test integration_test` memasang APK instrumented; build ulang APK normal lalu `adb install -r`.
- **Permission kamera/lokasi ditolak permanen**: buka Pengaturan Android → Apps → The Forest Watch → izin.
- **`permission_handler_android` gagal resolve `android-37`**: jangan naikkan `permission_handler` di atas 12.x sampai upstream diperbaiki.
- **Data hilang setelah reinstall (vivo/iQOO)**: perilaku perangkat; login ulang dengan akun demo.

## iOS

Kode 100% cross-platform dan folder `ios/` sudah ada, tetapi build/verifikasi iOS membutuhkan macOS + Xcode. Sebelum rilis iOS: isi `NSCameraUsageDescription` dan `NSLocationWhenInUseUsageDescription` di `ios/Runner/Info.plist`, lalu arsipkan melalui Xcode.
