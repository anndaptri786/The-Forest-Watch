# The Forest Watch — Peta Infrastruktur Aplikasi

Dokumen inventaris lengkap dari **UI → state → jaringan → backend → data →
deployment**. Status: Fase 1 (MVP), Fase 2 (Robust Operations), dan Fase 3
(Smart Predictive) sudah terimplementasi di kode. Angka file per dokumen ini:
**92 file Dart** (mobile), **26 file Python** (backend), **16 file test** +
**2 integration test** Flutter.

> Catatan verifikasi: iterasi ini menghasilkan kode + dokumentasi tanpa
> menjalankan `flutter run/build/test` atau `uvicorn`, sesuai permintaan.
> Yang dijalankan hanya pemeriksaan sintaks (`python -m compileall`,
> `dart format --output=none`).

---

## 1. Arsitektur Tingkat Tinggi

```
┌──────────────────────────────────────────────────────────────────────┐
│                        ANDROID / iOS (Flutter)                       │
│                                                                      │
│  Presentation  Home · Incident · Report Wizard · Reports · Profile   │
│                Settings · Dispatch · Sensors · Prediction overlay    │
│        │                                                             │
│  State (Riverpod 3)  Notifier · FutureProvider · family · Stream     │
│        │                                                             │
│  Core        Dio + JWT · Hive/secure storage · SyncEngine/Outbox     │
│              NotificationService · AlertSocket (WebSocket)           │
│              Location · Camera/Watermark · Router (go_router)        │
└───────────────┬──────────────────────────────────────────────────────┘
                │ HTTPS REST (JSON, multipart)      │ WSS /ws/alerts
                ▼                                   ▼
┌──────────────────────────────────────────────────────────────────────┐
│                     FASTAPI MOCK CORE BACKEND                        │
│                                                                      │
│  Routers     auth · accounts · hotspots · reports · dashboard          │
│              simulate · alerts(WS) · dispatch · directory · sensors   │
│              · predictions                                           │
│        │                                                             │
│  Services    accounts/RBAC · auth/JWT · geofencing (Shapely) · risk  │
│              hotspot pipeline · dispatch state machine               │
│              sensor ingest · weather mock · spread prediction        │
│              alert bus (in-process pub/sub + ring buffer)            │
│        │                                                             │
│  Storage     JSON file stores (thread-safe, atomic write)            │
│              app/seed/*.json + conservation_areas.geojson            │
│              uploads/ (foto laporan) · data/ (runtime)               │
└──────────────────────────────────────────────────────────────────────┘
```

Tidak ada database eksternal, message broker, FCM/APNs, atau layanan cloud.
Semua dependensi eksternal aplikasi: REST + WebSocket ke backend, tile peta
OpenStreetMap, dan GPS/kamera perangkat.

---

## 2. Teknologi & Versi

### Mobile (`forest-mobile/`)

| Kategori | Teknologi | Versi (pubspec) |
|---|---|---|
| Framework | Flutter / Dart | SDK proyek (Dart 3.x) |
| State | flutter_riverpod | ^3.4.3 |
| Routing | go_router | ^18.1.0 |
| HTTP | dio | ^5.11.1 |
| WebSocket | web_socket_channel | ^3.0.3 |
| Penyimpanan lokal | hive_ce + hive_ce_flutter | ^2.22.0 / ^2.5.0 |
| Token aman | flutter_secure_storage | ^11.2.0 |
| Notifikasi | flutter_local_notifications | ^22.3.2 |
| Peta | flutter_map + latlong2 | ^8.3.2 / ^0.10.1 |
| Kamera | camera | ^0.12.1 |
| Lokasi | geolocator | ^14.0.1 |
| Izin runtime | permission_handler | ^12.0.3 |
| Konektivitas | connectivity_plus | ^7.3.2 |
| Gambar/Watermark | image | ^4.12.0 |
| Format tanggal | intl (locale `id_ID`) | ^0.20.3 |
| Logging | logger | ^2.8.0 |
| Lain-lain | path_provider, uuid, json_annotation | — |

### Backend (`forest-backend/`)

| Komponen | Versi minimum |
|---|---|
| Python | 3.14 (terverifikasi di mesin pengembang) |
| FastAPI | ≥0.115 |
| Uvicorn | ≥0.32 |
| Pydantic | ≥2.10 |
| Shapely | ≥2.0.6 (geofencing + elips prediksi) |
| PyJWT | ≥2.9 |
| python-multipart | ≥0.0.12 (upload foto) |

Service version: **1.1.0**. Judul OpenAPI: *The Forest Watch — Mock Core
Backend*.

---

## 3. Topologi Runtime & Konfigurasi

### Alur jaringan

```
Emulator Android  ──10.0.2.2:8081──┐
Device fisik      ──IP-LAN:8081────┤── uvicorn 0.0.0.0:8081
iOS Simulator     ──localhost:8081─┘
```

- **Android cleartext HTTP** diaktifkan (`usesCleartextTraffic="true"`) untuk
  demo LAN. Produksi wajib HTTPS.
- Base URL dapat diubah runtime di **Pengaturan → Server**, tersimpan di Hive
  dan langsung memicu ulang `dioProvider` + `alertSocketProvider`.
- `--dart-define=API_BASE_URL=...` mengalahkan default platform.
- `adb reverse tcp:8081 tcp:8081` memungkinkan device USB memakai
  `http://127.0.0.1:8081`.

### Variabel/konstanta konfigurasi penting

| Lokasi | Nama | Nilai default |
|---|---|---|
| `app_config.dart` | `apiPrefix` | `/api/v1` |
| `app_config.dart` | `connectTimeout` / `receiveTimeout` / `sendTimeout` | 10s / 20s / 60s |
| `config.py` | `JWT_SECRET` | `forest-watch-dev-secret-change-me` |
| `config.py` | `JWT_ALGORITHM` / `JWT_EXPIRE_HOURS` | HS256 / 12 jam |
| `config.py` | `DISPATCH_DEADLINE_MINUTES` | CRITICAL 30, WARNING 120, LOW 240 |
| `config.py` | `SENSOR_TEMP_ALERT_C` | 60.0 °C |
| `config.py` | `SENSOR_PM25_ALERT_UGM3` | 150.0 µg/m³ |
| `config.py` | `SENSOR_SMOKE_ALERT_INDEX` | 80.0 |
| `config.py` | `SENSOR_OFFLINE_AFTER_MINUTES` | 120 menit |
| `config.py` | `SENSOR_INGEST_KEY` | `forest-watch-iot-dev-key` |
| `config.py` | `MAX_PHOTOS_PER_REPORT` / `MAX_PHOTO_SIZE_MB` | 5 / 10 MB |
| `config.py` | `ALLOWED_PHOTO_TYPES` | JPEG/PNG |

---

## 4. Infrastruktur Mobile

### 4.1 Lapisan aplikasi

```
lib/
├── main.dart                  bootstrap: Hive, locale, NotificationService
├── app.dart                   MaterialApp.router + AlertLifecycle + SyncLifecycle
├── core/
│   ├── config/                AppConfig (URL, timeout, API prefix)
│   ├── network/               Dio, interceptor JWT, ApiException, connectivity
│   ├── storage/               Hive boxes, SettingsStore, TokenStorage, LocalData
│   ├── sync/                  SyncEngine, SyncLifecycle, status provider
│   ├── router/                go_router + redirect auth + semua rute
│   ├── notifications/         NotificationService + channel Android/iOS
│   ├── realtime/              AlertSocket, envelope parser, lifecycle
│   ├── location/              LocationService + provider
│   ├── camera/                PhotoCaptureService + WatermarkService
│   ├── theme/                 AppPalette (Light/Dark), AppTheme, clean_ui
│   └── utils/                 AppLogger, AppFormatters
└── features/                  auth, accounts, home, incidents, reporting,
                               reports, profile, settings, splash, alerts,
                               dispatch, sensors, prediction
```

Setiap fitur mengikuti pola **domain → data → presentation** (kecuali fitur
UI murni seperti incidents/profile/splash).

### 4.2 Entry point & app shell

| File | Tanggung jawab |
|---|---|
| `main.dart` | `WidgetsFlutterBinding`, logger, `Hive.initFlutter`, locale `id_ID`, buka box `settings`, inisialisasi notifikasi, `ProviderScope` override `settingsStoreProvider`. |
| `app.dart` | `MaterialApp.router` dengan `themeMode` persisten (terang/gelap), locale Indonesia, membungkus router dengan `ServerModeLifecycle`, `AlertLifecycle`, lalu `SyncLifecycle`. |
| `core/router/app_router.dart` | `routerProvider`; redirect: `unknown → /splash`, `unauthenticated → /login` atau `/register`, `authenticated` tidak boleh di splash/login/register. |
| `core/sync/sync_lifecycle.dart` | Memantau lifecycle aplikasi + konektivitas, memicu `SyncEngine`. |
| `core/realtime/alert_lifecycle.dart` | Stream WebSocket → notifikasi lokal + invalidasi provider; tap notifikasi → rute; resume → reconnect & refresh. |

### 4.3 Peta navigasi (UI → route → file)

| Layar / komponen | Route | File presentasi | Fungsi utama |
|---|---|---|---|
| Splash | `/splash` | `features/splash/presentation/splash_page.dart` | Restore sesi, animasi muat. |
| Login | `/login` | `features/auth/presentation/login_page.dart` | ID akun (nama biasa) + PIN, tautan Daftar, simpan token, error state. |
| Daftar akun | `/register` | `features/auth/presentation/register_page.dart` | Registrasi Operator/Ranger → status pending menunggu admin. |
| Kelola akun | `/accounts` | `features/accounts/presentation/accounts_page.dart` | Khusus admin: setujui/tolak pendaftar, ubah peran, reset PIN, nonaktifkan, buat akun. |
| Beranda | `/` | `features/home/presentation/home_page.dart` | Ringkasan dashboard, kartu hotspot, filter risiko, banner offline/pending/tugas, shortcut dispatch/sensor/riwayat/profil. |
| Detail insiden | `/incidents/:id` | `features/incidents/presentation/incident_detail_page.dart` | Data hotspot, koordinat, status alert, **overlay prediksi sebaran**, CTA laporan. |
| Wizard laporan | `/report/new?hotspotId=` | `features/reporting/presentation/report_wizard_page.dart` | Ground-check: urgensi, catatan, minimal 1 foto, submit online/offline. |
| Kamera | `/report/new/camera` | `features/reporting/presentation/camera_capture_page.dart` | Ambil foto, watermark koordinat + waktu + badge. |
| Riwayat laporan | `/reports` | `features/reports/presentation/reports_history_page.dart` | Outbox + riwayat server, status sinkron, retry/hapus. |
| Detail laporan | `/reports/:clientId` | `features/reports/presentation/report_detail_page.dart` | Foto, metadata, status kirim. |
| Tugas dispatch | `/dispatches` | `features/dispatch/presentation/dispatch_page.dart` | Filter Aktif/Selesai/Semua, badge prioritas, FAB admin. |
| Detail dispatch | `/dispatches/:id` | `features/dispatch/presentation/dispatch_detail_page.dart` | Linimasa status, deadline, aksi terima/tolak/jalan/selesai/batal. |
| Form dispatch (sheet) | — | `features/dispatch/presentation/create_dispatch_sheet.dart` | Admin pilih hotspot + ranger + catatan. |
| Sensor IoT | `/sensors` | `features/sensors/presentation/sensors_page.dart` | Ringkasan online/alert, kartu menara, bacaan terakhir. |
| Detail sensor | `/sensors/:id` | `features/sensors/presentation/sensor_detail_page.dart` | Grafik suhu & PM2.5, metrik RH/angin/asap, riwayat. |
| Profil | `/profile` | `features/profile/presentation/profile_page.dart` | Profil ranger, shortcut dispatch/sensor/pengaturan, logout. |
| Pengaturan | `/settings` | `features/settings/presentation/settings_page.dart` | **Mode gelap (terang/gelap persisten)**, server URL, notifikasi (on/off, ambang risiko, uji), status koneksi, hapus data lokal, logout. |

**Widget pendukung penting**

- `features/home/presentation/risk_ui.dart` — label & warna risiko.
- `features/dispatch/presentation/dispatch_ui.dart` — warna/ikon status dispatch.
- `features/sensors/presentation/sensor_ui.dart` — warna/ikon status sensor.
- `features/sensors/presentation/sensor_chart.dart` — line chart `CustomPainter`
  (tanpa dependency chart eksternal), garis ambang putus-putus.
- `features/prediction/presentation/prediction_section.dart` — kartu prediksi,
  chip horizon, metrik luas/jarak/laju, cuaca, confidence.
- `features/prediction/presentation/spread_map.dart` — `flutter_map` + polygon
  GeoJSON + marker titik api.
- `features/reports/presentation/report_status_style.dart` — warna status sync.

### 4.4 Design system — "Clean" (Light & Dark)

Desain mengikuti bahasa **Clean** dari `figma-plugin/code.js`: bersih, tenang,
hierarki tipografi, ruang kosong, satu aksen hijau hutan, pemisah tipis, dan
kartu tanpa bayangan. Semua warna berasal dari `AppPalette` (ThemeExtension)
yang dibaca lewat `context.palette`; tidak ada warna statis di layar.

| Token `AppPalette` | Light | Dark |
|---|---|---|
| `pageBg` | `#EDEFEA` | `#080A09` |
| `surface` | `#FFFFFF` | `#151B17` |
| `surfaceAlt` | `#F0F2EE` | `#1C2420` |
| `text` | `#141A16` | `#F3F6F3` |
| `secondary` | `#5E6A61` | `#A3AEA6` |
| `sep` | `#E4E8E2` | `#242E28` |
| `brand` / `brandText` | `#1C6B3C` | `#8BE0A8` |
| `brandSoft` | `#E8F2EB` | `#14271B` |
| `critText` / `critFill` / `critSoft` | `#A3221B` / `#B3261E` / `#FBEAE8` | `#F2A09A` / `#C0392F` / `#2A1512` |
| `warnText` / `warnFill` / `warnSoft` | `#8A5A00` / `#C58A1A` / `#FCF3E2` | `#EAC46B` / `#D9A441` / `#2A2110` |
| `infoText` / `infoFill` / `infoSoft` | `#1F5FA8` / `#1F5FA8` / `#EAF1FA` | `#8CB8F0` / `#2F6DB5` / `#132030` |
| `okText` / `okFill` / `okSoft` | `#1C6B3C` / `#1C6B3C` / `#E8F2EB` | `#8BE0A8` / `#2E8B57` / `#14271B` |
| `heroSky` / `heroText` | `#E4EFE6` / `#12241A` | `#0F1D15` / `#F3F6F3` |
| `navBg` / `navInactive` | `#F7F8F5` / `#8B958D` | `#0D1110` / `#77837B` |

- `AppTheme.light` / `AppTheme.dark` membangun Material 3 dari `AppPalette`
  yang sama; `context.isDarkMode` tersedia untuk kondisi khusus.
- Toggle **Mode gelap** ada di bagian **Tampilan** halaman Pengaturan
  (`ValueKey('theme-mode-switch')`), tersimpan di box Hive `settings`
  (`dark_mode`, default terang), dan diterapkan lewat `themeModeProvider`.
- `core/theme/clean_ui.dart` menyediakan `CleanHero` (header vector tanpa
  outline), `CleanLogoTile`, `CleanBottomNav` (Beranda/Lapor/Tugas/Profil),
  `GroupLabel`, `SoftBadge`, `InitialsAvatar`.
- Status extensions (`RiskLevelUi`, `DispatchStatusUi`, `SensorStatusUi`,
  `SyncStatusStyle`) menerima `BuildContext` (`.color(context)`,
  `.softColor(context)`) agar otomatis mengikuti tema.
- Bahasa UI: **Indonesia**; format tanggal `id_ID` lewat `AppFormatters`
  (`dateId`, `timeId`, `dateTimeId`, `latitude`, `longitude`, `coordinate`).
- Ikon status konsisten: api (`local_fire_department`), dispatch
  (`assignment`), sensor (`sensors`), offline (`cloud_off`).

### 4.5 Modul fitur (domain/data/presentation)

| Fitur | Domain | Data | Presentasi |
|---|---|---|---|
| Auth | `AuthSession`, `RangerProfile` (json_serializable) | `AuthApi`, `AuthRepository`, `auth_providers`, `authControllerProvider` | Login, register, status `unknown/unauthenticated/authenticated`, helper peran (`RangerProfileRole`). |
| Accounts | `AccountRecord` | `AccountsApi`, `accounts_providers` | `accounts_page.dart` (khusus admin): filter status, setujui/tolak, ubah peran, reset PIN, nonaktifkan, buat akun. |
| Home/Hotspot | `Hotspot`, `DashboardSummary` | `HotspotsApi/Repository/Providers` (cache Hive + fallback offline) | Home, kartu ringkasan, filter. |
| Incidents | memakai `Hotspot` | `hotspotDetailProvider` (family) | Detail insiden + integrasi prediksi. |
| Reporting | `ReportDraft`, `ReportResult` | `ReportsApi/Repository/Providers` | Wizard 3 langkah, kamera, watermark. |
| Reports | `StoredReport` | `ReportOutbox` (Hive) + `reportsHistoryProvider` | Riwayat, detail, retry/hapus. |
| Alerts | `AlertPrefs` | `alertPrefsProvider` (settings) | Section notifikasi di Pengaturan. |
| Dispatch | `DispatchTask`, `DispatchStatus` | `DispatchApi/Repository/Providers` | Daftar, detail, buat/batalkan (admin/operator), aksi lapangan (ranger pemilik/admin). |
| Sensors | `SensorDevice`, `SensorReading`, `SensorStatus` | `SensorsApi/Repository/Providers` | Daftar, detail, chart. |
| Prediction | `SpreadPrediction`, `SpreadHorizon`, `WeatherSnapshot` | `PredictionApi/Providers` | Kartu prediksi + peta. |

### 4.6 Infrastruktur core

| Komponen | File | Detail |
|---|---|---|
| HTTP client | `core/network/dio_client.dart` | `Dio` dengan base URL dinamis; interceptor menambahkan `Authorization: Bearer`; error dipetakan ke `ApiException` (`mapApiErrors`). |
| Timeout | `AppConfig` | connect 10s, receive 20s, send 60s (upload foto). |
| Konektivitas | `core/network/network_providers.dart` | `connectivity_plus` → status online/offline; dipakai banner & sync. |
| Token | `core/storage/token_storage.dart` | `flutter_secure_storage`, key `forest_watch.auth_token` (Keystore/Keychain). |
| Hive boxes | `core/storage/hive_boxes.dart` | `settings`, `ranger_profile`, `hotspots_cache`, `reports_cache`, `outbox`. |
| Settings | `core/storage/settings_store.dart` | Base URL, notifikasi on/off, ambang risiko; validasi & normalisasi URL. |
| Local data | `core/storage/local_data_service.dart` | Hapus outbox/cache/foto lokal (token tidak dihapus). |
| Sync engine | `core/sync/sync_engine.dart` | Kirim outbox berurutan, backoff, update status, hentikan saat offline; dedupe by `client_id`. |
| Sync lifecycle | `core/sync/sync_lifecycle.dart` | Trigger saat resume, reconnect, dan timer periodik. |
| Router | `core/router/app_router.dart` | 14 rute, guard auth, error page. |
| Notifikasi | `core/notifications/notification_service.dart` | Android channel `forest_watch_alerts`, `forest_watch_dispatch`, `forest_watch_sensors`; izin Android 13+/iOS; payload = route; tap stream + launch route. |
| Realtime socket | `core/realtime/alert_socket.dart` | `wss://…/ws/alerts?token=JWT`; reconnect backoff 2/5/10/20/30/60 detik; stream event. |
| Event parser | `core/realtime/alert_event.dart` | Envelope `{event, emitted_at, data}` → `Hotspot`, `DispatchTask`, `SensorAlert`. |
| Realtime provider | `core/realtime/realtime_providers.dart` | Socket dibuat ulang saat status auth/base URL berubah; stream hanya saat authenticated. |
| Lifecycle | `core/realtime/alert_lifecycle.dart` | Filter risiko → notifikasi; getaran + suara sistem untuk KRITIS; invalidasi provider; tap → `GoRouter.go`; simpan rute notifikasi sampai sesi siap. |
| Lokasi | `core/location/location_service.dart` | GPS presisi tinggi, izin runtime, timeout, fallback. |
| Kamera | `core/camera/photo_capture_service.dart` | Ambil foto via `camera`, simpan file. |
| Watermark | `core/camera/watermark_service.dart` | Tempel koordinat, waktu, badge, kawasan pada foto. |
| Logging | `core/utils/app_logger.dart` | `logger` + output debug. |

### 4.7 Alur data utama

**Login**
```
LoginPage → authController.signIn(badge, pin)
  → AuthApi POST /auth/login → token + profil
  → TokenStorage (secure) + Hive ranger_profile
  → router redirect ke "/" ; AlertSocket connect
```

**Hotspot realtime → notifikasi**
```
POST /api/v1/hotspots (satelit / simulate)
  → backend publish "hotspot.created"
  → AlertSocket stream → AlertLifecycle
  → cek AlertPrefs.allows(risk) → NotificationService.show(route=/incidents/{id})
  → invalidate hotspotsProvider + dashboardSummaryProvider
```

**Ground-check offline-first**
```
Wizard → ReportDraft (foto + watermark)
  → ReportOutbox.add(status=pending) [Hive]
  → SyncEngine (saat online/resume) POST /reports (multipart)
  → status syncing → synced / failed(backoff)
  → backend simpan file di uploads/, publish "report.created",
    auto-complete dispatch yang cocok
```

**Dispatch**
```
Hotspot CRITICAL baru (dalam geofence)
  → backend auto_dispatch → pilih ranger least-busy/terdekat
  → publish "dispatch.created"
  → ranger lihat notifikasi + badge → /dispatches/{id}
  → accept → en-route → submit laporan → COMPLETED
```

**Prediksi**
```
IncidentDetailPage → spreadPredictionProvider(id)
  → GET /api/v1/predictions/{id}
  → kartu ringkasan + SpreadMap (polygon per horizon)
```

### 4.8 Offline-first & sinkronisasi

- Daftar hotspot memakai cache Hive; saat jaringan gagal, UI menampilkan data
  cache + banner offline.
- Laporan **selalu** masuk outbox dulu; upload foto disimpan lokal sampai
  sukses. Retry manual dari riwayat + retry otomatis oleh `SyncEngine`.
- Status outbox: `draft → pending → syncing → synced | failed`.
- `client_id` (UUID) menjadi idempotency key di backend.
- Notifikasi & peta membutuhkan jaringan; data yang sudah dimuat tetap bisa
  dibaca offline.

### 4.9 Izin platform (Android)

| Izin | Alasan |
|---|---|
| `INTERNET` | REST/WebSocket/upload. |
| `CAMERA` | Foto ground-check. |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Geotag & watermark. |
| `POST_NOTIFICATIONS` | Notifikasi Android 13+. |

iOS memakai `Info.plist` (kamera/lokasi) dan izin notifikasi diminta runtime
lewat `DarwinInitializationSettings` + `requestPermissions` (belum diuji di
perangkat iOS).

### 4.10 Penyimpanan di perangkat

| Media | Isi | Sifat |
|---|---|---|
| `flutter_secure_storage` | JWT | Rahasia, Keystore/Keychain. |
| Hive `settings` | base URL, notifikasi, ambang risiko | Persisten. |
| Hive `ranger_profile` | Profil terakhir | Cache offline. |
| Hive `hotspots_cache` | Daftar hotspot | Cache offline. |
| Hive `reports_cache` | Riwayat laporan | Cache offline. |
| Hive `outbox` | Laporan + path foto pending | Antrian sinkron. |
| Dokumen app `report_photos/` | File foto | Dihapus setelah sukses / clear data. |

---

## 5. Infrastruktur Backend

### 5.1 Wiring aplikasi

| File | Isi |
|---|---|
| `app/main.py` | `init_stores()`, `sensor_service.ensure_runtime_seed()`, buat `uploads/`, lifespan `alert_bus.bind_loop()`, CORS `*`, mount `/uploads`, health `/`, daftar 10 router. |
| `app/config.py` | Path, JWT, batas foto, deadline dispatch, ambang sensor, versi. |
| `app/schemas.py` | Semua model Pydantic request/response + enum. |
| `app/services/store.py` | `JsonListStore` thread-safe, atomic write, ID harian, singleton store. |

### 5.2 Router & endpoint

Semua REST di bawah `/api/v1`, kecuali health `/`, WebSocket `/ws/alerts`,
dan static `/uploads/*`.

#### Auth & kesehatan

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| GET | `/` | publik | Health + versi + status storage. |
| POST | `/api/v1/auth/login` | publik | ID akun (nama biasa, case-insensitive) + PIN → JWT + profil (hanya akun aktif). |
| POST | `/api/v1/auth/register` | publik | Daftar Operator/Ranger → 201 status `pending`. |
| GET | `/api/v1/auth/me` | JWT | Profil akun terkini (peran/status live dari store). |
| GET | `/api/v1/accounts?status=` | admin | Daftar akun (pending/active/inactive). |
| POST | `/api/v1/accounts` | admin | Buat akun langsung (aktif). |
| POST | `/api/v1/accounts/{id}/approve` | admin | Setujui pendaftar. |
| POST | `/api/v1/accounts/{id}/reject` | admin | Tolak pendaftar → `inactive`. |
| POST | `/api/v1/accounts/{id}/deactivate` | admin | Nonaktifkan akun (admin utama ditolak 403). |
| POST | `/api/v1/accounts/{id}/reset-pin` | admin | Reset PIN akun. |
| PATCH | `/api/v1/accounts/{id}` | admin | Ubah peran `operator`/`ranger`. |

#### Hotspot & dashboard

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| GET | `/api/v1/hotspots?limit=&risk=&date=` | JWT | Daftar hotspot (filter). |
| POST | `/api/v1/hotspots` | publik (ingest) | Pipeline satelit: geofence → risk matrix → simpan → publish + auto-dispatch. |
| GET | `/api/v1/hotspots/{id}` | JWT | Detail hotspot. |
| GET | `/api/v1/dashboard/summary` | JWT | Agregat risiko/laporan/ranger. |
| GET | `/api/v1/dashboard/ops` | admin/operator | Counter dispatch & sensor (Fase 2/3). |

#### Laporan ground-check

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| POST | `/api/v1/reports` | admin/ranger | Multipart: metadata + 1–5 foto; idempotent `client_id`; simpan `uploads/`; publish; auto-complete dispatch. Operator ditolak 403. |
| GET | `/api/v1/reports` | JWT | Riwayat (ranger: miliknya; admin/operator: semua). |
| GET | `/api/v1/reports/{id}` | JWT | Detail laporan. |

#### Realtime (Fase 2)

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| WS | `/ws/alerts?token=<JWT>` | JWT query | Stream envelope realtime; kirim `connection.ready` saat connect. |
| GET | `/api/v1/alerts?limit=&since=` | JWT | Replay ring buffer 100 event terakhir. |

Event: `hotspot.created`, `dispatch.created`, `dispatch.updated`,
`sensor.alert`, `report.created`, `connection.ready`.

#### Dispatch (Fase 2)

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| GET | `/api/v1/dispatches?status=&ranger_id=&limit=` | JWT | Ranger hanya melihat miliknya; admin/operator semua. |
| GET | `/api/v1/dispatches/{id}` | ranger pemilik/admin/operator | Detail. |
| POST | `/api/v1/dispatches` | admin/operator | Dispatch manual (opsional ranger, prioritas, deadline). |
| POST | `/api/v1/dispatches/{id}/accept` | ranger pemilik/admin | `PENDING → ACCEPTED`. |
| POST | `/api/v1/dispatches/{id}/decline` | ranger pemilik/admin | `PENDING → DECLINED`. |
| POST | `/api/v1/dispatches/{id}/en-route` | ranger pemilik/admin | `ACCEPTED → EN_ROUTE`. |
| POST | `/api/v1/dispatches/{id}/complete` | ranger pemilik/admin | `ACCEPTED/EN_ROUTE → COMPLETED`. |
| POST | `/api/v1/dispatches/{id}/cancel` | admin/operator | Batalkan tugas aktif. |
| GET | `/api/v1/rangers` | admin/operator | Direktori ranger aktif. |

#### Sensor IoT (Fase 3)

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| GET | `/api/v1/sensors?status=` | JWT | Registry + status + bacaan terakhir. |
| GET | `/api/v1/sensors/{id}` | JWT | Detail menara. |
| GET | `/api/v1/sensors/{id}/readings?limit=` | JWT | Riwayat telemetri. |
| POST | `/api/v1/sensors/readings` | header `X-Sensor-Key` | Ingest firmware; evaluasi ambang; publish alert. |

#### Prediksi (Fase 3)

| Method | Path | Akses | Fungsi |
|---|---|---|---|
| GET | `/api/v1/predictions/{hotspot_id}` | JWT | Polygon sebaran 30/60/120/180/360 menit + cuaca + confidence. |

#### Dev tools

| Method | Path | Fungsi |
|---|---|---|
| POST | `/api/v1/simulate/hotspot` | **admin** — hotspot sintetis (default CRITICAL) → WebSocket + auto-dispatch. |
| POST | `/api/v1/simulate/sensor-alert` | **admin** — bacaan alert sintetis (default `IOT-SBG-04`) → `sensor.alert`. |

### 5.3 Service layer

| Service | File | Tanggung jawab |
|---|---|---|
| Accounts | `services/accounts.py` | Store `accounts.json`; validasi ID nama biasa (case-insensitive), hash PIN PBKDF2-SHA256 120k + salt; register/approve/reject/deactivate/reset-pin/change-role; guard akun admin utama; status live. |
| Auth | `services/auth.py` | Login via `accounts` (401/403 sesuai status), JWT HS256 dengan peran live dari store, `get_current_ranger`, `require_role`, `list_rangers`. |
| Geofencing | `services/geofencing.py` | Load GeoJSON, `shapely` Point-in-Polygon, nama kawasan. |
| Risk matrix | `services/risk.py` | CRITICAL/WARNING/LOW + `action_required`. |
| Hotspot pipeline | `services/hotspot_service.py` | Idempotent ingest `external_id`, geofence, risk, persist. |
| Dispatch | `services/dispatch.py` | State machine, deadine per prioritas, haversine, least-busy/nearest, auto-dispatch, auto-complete dari laporan, counter ops. |
| Sensor | `services/sensors.py` | Registry, seri sintetis 6 jam, status efektif/offline, threshold, ingest, counter. |
| Cuaca mock | `services/weather.py` | Deterministik per hotspot + tanggal; arah angin Indonesia. |
| Prediksi sebaran | `services/spread_prediction.py` | Model elips Shapely, 5 horizon, area/head/laju, GeoJSON, ringkasan. |
| Alert bus | `services/alert_bus.py` | Pub/sub in-process, ring buffer 100, thread-safe publish, bind event loop. |
| Store | `services/store.py` | JSON list store + seed + ID harian + atomic write. |

### 5.4 Data & seed

| File | Isi |
|---|---|
| `app/seed/accounts.json` | 5 akun aktif: Admin, Anton Setia, operator001, Andi Putra, ranger001 (PIN di-hash + salt). |
| `app/seed/hotspots.json` | Hotspot contoh (CRITICAL/WARNING/LOW). |
| `app/seed/reports.json` | Laporan ground-check contoh. |
| `app/seed/dispatches.json` | 3 dispatch: COMPLETED, PENDING, EN_ROUTE. |
| `app/seed/sensors.json` | 6 menara `IOT-SBG-01..06` di Sebangau. |
| `app/seed/conservation_areas.geojson` | 3 kawasan: TN Sebangau, HL Bukit Raya, CA Sungai Katingan. |
| `data/` (runtime) | Salinan seed + data baru; dibuat otomatis saat boot. |
| `uploads/` | Foto laporan; disajikan di `/uploads/<file>`. |

Store runtime: `accounts.json`, `hotspots.json`, `reports.json`, `dispatches.json`,
`sensors.json`, `sensor_readings.json`. Reset = hapus `data/` + `uploads/`.

### 5.5 Autentikasi & peran (RBAC)

- Login: `badge_id` (ID akun berupa nama biasa, case-insensitive) + `pin` → JWT
  (12 jam) + profil. PIN diverifikasi PBKDF2-HMAC-SHA256 (120.000 iterasi + salt).
- Tiga peran:
  - `admin` — tepat satu akun (`Admin`), superuser termasuk aksi lapangan;
    tidak dapat didaftarkan/dinonaktifkan/diubah peran/di-reset PIN via API.
  - `operator` — Pusdalops: lihat semua tugas/laporan, buat & batalkan dispatch,
    kelola direktori, dashboard operasi; tanpa aksi lapangan/laporan lapangan.
  - `ranger` — petugas lapangan: hanya tugas/laporan miliknya, buat laporan,
    aksi dispatch miliknya, lihat data.
- Registrasi mandiri (`operator`/`ranger`) selalu mulai `pending`; login 403
  `Akun menunggu persetujuan admin.` sampai disetujui. Akun nonaktif → 403
  `Akun dinonaktifkan.`. Akun tidak pernah dihapus (hanya `inactive`).
- Otorisasi membaca akun terkini dari store pada setiap permintaan (bukan sekadar
  klaim JWT), sehingga ubah peran/nonaktif langsung berlaku.
- Ingest sensor memakai shared key header, bukan JWT.
- WebSocket memakai `?token=` karena keterbatasan header handshake.
- Tidak ada refresh token, rate limiting, atau revocation list.

### 5.6 Model prediksi sebaran

**Elliptical Heuristic Spread v1.0.0** — bukan ML terlatih:

1. Ambil brightness & confidence hotspot.
2. Hitung laju dasar, faktor kelembapan, angin, hujan.
3. Arah sebar = arah angin + 180° (api menjalar berlawanan arah angin datang).
4. Bangun elips Shapely (head/back/flank), rotasi sesuai bearing.
5. Konversi meter → derajat (koreksi cos(latitude)), keluarkan GeoJSON.
6. Ulangi untuk horizon 30/60/120/180/360 menit; hitung luas & jarak head.
7. Ringkasan bahasa Indonesia + confidence 0.35–0.92.

Kontrak API stabil sehingga model ML/remote service bisa menggantikan
`predict()` tanpa mengubah Flutter.

---

## 6. Kontrak Data Utama

### Hotspot (ringkas)
`hotspot_id`, `latitude`, `longitude`, `brightness`, `confidence`,
`satellite_source`, `acquired_at`, `is_inside_geofence`,
`conservation_area`, `risk_level`, `action_required`, `alert_dispatched`,
`created_at`, `external_id`.

### Dispatch
`dispatch_id`, `hotspot_id`, koordinat, `conservation_area`, `priority`,
`ranger_id/name`, `squad_number`, `status`, `assigned_at`, `accepted_at`,
`started_at`, `completed_at`, `closed_at`, `deadline_at`,
`distance_from_base_km`, `report_id`, `notes`, `source`, `created_at`.

### Sensor
`SensorDevice`: `sensor_id`, `name`, koordinat, `conservation_area`,
`status`, `battery_pct`, `last_seen`, `firmware`, `latest_reading`.
`SensorReading`: `sensor_id`, `recorded_at`, `received_at`, `temperature_c`,
`humidity_pct`, `pm25_ugm3`, `wind_speed_kmh`, `smoke_index`, `battery_pct`.

### Prediksi
`hotspot_id`, `generated_at`, `model_name/version`, `confidence`, `weather`,
`summary`, `horizons[]` (`minutes`, `label`, `area_ha`, `head_distance_m`,
`spread_rate_m_per_min`, `polygon` GeoJSON), `spread_bearing_deg`,
`spread_direction_label`.

### Envelope realtime
```json
{
  "event": "dispatch.created",
  "emitted_at": "2026-12-16T03:20:11Z",
  "data": { "...": "payload sesuai event" }
}
```

---

## 7. Keamanan & Kesiapan Produksi

| Area | Kondisi sekarang | Rekomendasi produksi |
|---|---|---|
| Transport | HTTP cleartext (demo LAN) | HTTPS/WSS + certificate pinning. |
| JWT | Secret hard-coded, 12 jam, tanpa refresh | Secret manager, refresh/rotation, revoke. |
| PIN | Plain di seed JSON | Hash (Argon2/bcrypt), lockout, audit. |
| Sensor key | Shared dev key | Per-device key + rotasi + mTLS. |
| Otorisasi | Cek role sederhana | RBAC granular + audit log. |
| Storage | JSON file, single worker | PostgreSQL/PostGIS + migration. |
| Realtime | Bus in-process | Redis/NATS + multi-worker. |
| Push | Notifikasi lokal saja | FCM/APNs untuk background/killed app. |
| Upload | Validasi tipe/ukuran dasar | Antivirus, object storage, signed URL. |
| Peta | OSM tile publik | Tile provider ber-SLA / self-host. |
| Logging | Logger lokal | Centralized logging + metrics. |

---

## 8. Testing & Tooling

| Jenis | Lokasi | Cakupan |
|---|---|---|
| Unit/widget Flutter | `forest-mobile/test/` (16 file) | Auth, home, hotspot, report draft/wizard, outbox, history, settings, sync engine, formatters, watermark, network. |
| Integration Flutter | `forest-mobile/integration_test/` | `auth_login_test.dart`, `report_flow_test.dart`. |
| Smoke backend | `forest-backend/scripts/smoke_test.ps1` | End-to-end endpoint Fase 1 (perlu server berjalan). |
| Static check iterasi ini | — | `python -m compileall`, `dart format --output=none`. |

**Gap:** belum ada unit/widget test baru untuk dispatch, sensor, prediksi,
WebSocket client, dan notifikasi. Perlu ditambahkan sebelum dianggap
production-ready.

---

## 9. Deployment / Runbook Singkat

### Backend

```powershell
cd forest-backend
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8081
```

- Swagger: `http://127.0.0.1:8081/docs`
- Reset data: hapus `data/` & `uploads/`, restart.
- Satu worker saja (alert bus in-process).

### Mobile

```bash
cd forest-mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8081
```

- Emulator Android default: `http://10.0.2.2:8081`.
- Device USB: `adb reverse tcp:8081 tcp:8081` lalu URL `http://127.0.0.1:8081`.
- Build release masih memakai debug keystore (lihat `android/app/build.gradle.kts`).

### Demo realtime end-to-end

1. Login ranger di aplikasi, aktifkan notifikasi di Pengaturan.
2. Dari Swagger/curl: `POST /api/v1/simulate/hotspot` (default CRITICAL).
3. Ranger menerima notifikasi hotspot + tugas dispatch otomatis.
4. Buka detail tugas → terima → mulai perjalanan → buat laporan.
5. Laporan masuk → dispatch otomatis COMPLETED.
6. `POST /api/v1/simulate/sensor-alert` → notifikasi sensor.
7. Buka detail insiden → lihat overlay prediksi sebaran.

---

## 10. Batasan & Pekerjaan Lanjutan

1. **Push background**: WebSocket hanya hidup saat proses aplikasi aktif.
   Notifikasi saat app killed butuh FCM/APNs + backend push service.
2. **Replay saat resume**: `/api/v1/alerts?since=` tersedia di backend tetapi
   belum dipakai klien; belum ada catch-up event setelah koneksi putus.
3. **Prediksi**: model heuristik + cuaca mock; belum ML/BMKG/IoT-driven.
4. **Sensor**: data sintetis; firmware/ingest nyata belum diuji.
5. **Test**: belum ada test otomatis untuk modul Fase 2/3.
6. **iOS**: belum diverifikasi; APNs belum dikonfigurasi.
7. **Skala**: JSON store + bus in-process + satu uvicorn worker.
8. **Keamanan**: lihat checklist di bagian 7.

---

## 11. Indeks File Baru Fase 2 & 3

### Backend

```
app/routers/alerts.py            app/services/alert_bus.py
app/routers/dispatch.py          app/services/dispatch.py
app/routers/directory.py         app/services/sensors.py
app/routers/sensors.py           app/services/spread_prediction.py
app/routers/predictions.py       app/services/weather.py
app/seed/dispatches.json         app/seed/sensors.json
```

Diubah: `main.py`, `config.py`, `schemas.py`, `services/store.py`,
`services/auth.py`, `routers/hotspots.py`, `routers/reports.py`,
`routers/dashboard.py`, `routers/simulate.py`, `seed/rangers.json` (diganti `seed/accounts.json`)
(legacy dihapus; diganti `seed/accounts.json`).

### RBAC & akun

```
backend: app/services/accounts.py, app/routers/accounts.py,
         app/seed/accounts.json
mobile:  lib/features/accounts/**, lib/features/auth/presentation/register_page.dart
```

### Mobile

```
lib/core/notifications/notification_service.dart
lib/core/notifications/notification_providers.dart
lib/core/realtime/alert_event.dart
lib/core/realtime/alert_socket.dart
lib/core/realtime/realtime_providers.dart
lib/core/realtime/alert_lifecycle.dart
lib/features/alerts/presentation/alert_prefs.dart
lib/features/dispatch/domain/dispatch_task.dart
lib/features/dispatch/data/dispatch_api.dart
lib/features/dispatch/data/dispatch_repository.dart
lib/features/dispatch/data/dispatch_providers.dart
lib/features/dispatch/presentation/dispatch_ui.dart
lib/features/dispatch/presentation/dispatch_page.dart
lib/features/dispatch/presentation/dispatch_detail_page.dart
lib/features/dispatch/presentation/create_dispatch_sheet.dart
lib/features/sensors/domain/sensor_device.dart
lib/features/sensors/data/sensors_api.dart
lib/features/sensors/data/sensors_repository.dart
lib/features/sensors/data/sensors_providers.dart
lib/features/sensors/presentation/sensor_ui.dart
lib/features/sensors/presentation/sensor_chart.dart
lib/features/sensors/presentation/sensors_page.dart
lib/features/sensors/presentation/sensor_detail_page.dart
lib/features/prediction/domain/spread_prediction.dart
lib/features/prediction/data/prediction_api.dart
lib/features/prediction/data/prediction_providers.dart
lib/features/prediction/presentation/prediction_section.dart
lib/features/prediction/presentation/spread_map.dart
```

Diubah: `main.dart`, `app.dart`, `core/router/app_router.dart`,
`core/storage/settings_store.dart`, `features/home/presentation/home_page.dart`,
`features/incidents/presentation/incident_detail_page.dart`,
`features/settings/presentation/settings_page.dart`,
`features/profile/presentation/profile_page.dart`, `pubspec.yaml`,
`android/app/src/main/AndroidManifest.xml`,
`test/features/settings/settings_page_test.dart`.

---

## 8. Hybrid MVP — Server Posko + Mode Lapangan

Ditambahkan setelah Fase 2/3 untuk memenuhi kebutuhan distribusi APK tanpa USB
dan operasi offline. Detail perilaku ada di [`HYBRID_MODE.md`](HYBRID_MODE.md);
langkah operasional ada di [`APK_RELEASE.md`](APK_RELEASE.md).

### Backend

- `GET /api/v1/health` (tanpa auth) → health check ringan untuk mobile.
- `DispatchActionRequest.client_action_id` opsional (8–64 karakter).
- `services/dispatch.py`: `transition(..., client_action_id)` mencatat ID ke
  `processed_action_ids` (maks. 50); `find_applied_action()` untuk replay.
- `routers/dispatch.py`: accept/decline/en-route/complete/cancel menerima body
  opsional dan mengembalikan record tersimpan bila `client_action_id` sudah
  pernah diterapkan (idempoten).

### Mobile — lapisan baru

| File | Peran |
|---|---|
| `core/storage/local_cache_service.dart` | Cache Hive `{data, cached_at}`, `latestCachedAt()`; `lastCacheSyncProvider` |
| `core/storage/cache_keys.dart` | Kunci cache terpusat (hotspot, dashboard, dispatch, sensor, prediksi, profil, seed) |
| `core/storage/seed_service.dart` | Impor `assets/seed/demo_bundle.json` saat instalasi pertama |
| `core/network/server_status.dart` | `ServerMode` (checking/online/offline), `ServerStatusNotifier`, `serverStatusProvider` |
| `core/network/server_mode_lifecycle.dart` | Health check 20 dtk + resume; refresh data & flush saat server online |
| `features/dispatch/data/dispatch_queue.dart` | Antrean aksi dispatch offline di Hive |
| `features/dispatch/data/dispatch_sync.dart` | Kirim ulang antrean dispatch (`client_action_id`, konflik server menang) |

### Mobile — file diubah

- `main.dart`: inisialisasi `LocalCacheService`, seed demo, override provider.
- `core/storage/hive_boxes.dart`: box `dispatch_cache`, `dispatch_queue`,
  `sensor_cache`, `prediction_cache`, `dashboard_cache`, `meta_cache`.
- `core/storage/local_data_service.dart`: hapus data ikut membersihkan box baru
  + profil ranger.
- `core/network/api_exception.dart`: `OfflineCacheMissException`,
  `isOfflineFallbackError()`.
- Repository `HotspotsRepository`, `DispatchRepository`, `SensorsRepository`,
  `PredictionRepository` (baru) + provider terkait: fallback cache dan
  `forceCache` saat server offline.
- `auth_repository.dart` / `auth_controller.dart` / `auth_providers.dart`:
  profil cache, `restoreSession` cache-first, `enterOfflineMode()`,
  `refreshProfile()`, `AuthState.isLocalOnly`.
- `login_page.dart`: kartu Server posko + dialog "Atur", tombol Masuk Mode
  Lapangan.
- `home_page.dart`: banner offline dengan waktu sinkron, banner Mode Lapangan.
- `settings_page.dart`: kartu status **Server posko** + tombol Periksa;
  re-check setelah ubah Base URL.
- `profile_page.dart`, `app.dart`, `sync_lifecycle.dart`,
  `realtime_providers.dart`, `dispatch_detail_page.dart`.
- `app_config.dart`: default Android `http://192.168.1.10:8081`; versi 1.0.0+1.
- `android/app/build.gradle.kts`: `signingConfigs.release` dari
  `android/key.properties` (fallback debug dengan peringatan).
- `pubspec.yaml`: assets `assets/seed/`, versi 1.0.0+1.
