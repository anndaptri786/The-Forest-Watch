# The Forest Watch — Rencana Pengembangan Aplikasi Mobile (Ranger App)

> Panduan eksekusi pengembangan `forest-mobile`. Disusun berdasarkan `PRD_The_Forest_Watch_v1.0.docx` (v1.0, Okt 2026) dan keputusan perencanaan 20 Oktober 2026.

---

## 1. Keputusan Perencanaan (Locked)

| # | Keputusan | Nilai | Alasan |
|---|---|---|---|
| D1 | Strategi backend | **Mock API server dulu** | Backend asli belum ada. Mock dibangun dengan FastAPI (stack backend PRD) agar meniru kontrak API Section 5 secara setia dan bisa berevolusi menjadi backend asli. |
| D2 | Platform target | **Android + iOS** | Flutter cross-platform. Verifikasi build lokal di Android; build iOS membutuhkan macOS (ditunda, kode tetap 100% cross-platform). |
| D3 | Scope awal | **MVP penuh offline-first** | Sesuai Section 4.2 PRD (Hive/Isar + auto-sync). Menghindari rework besar di Fase 2 roadmap. |
| D4 | State management | **Riverpod** | Compile-safe, testable, cocok untuk DI + arsitektur offline-first. |

## 2. Status Environment (Terverifikasi 20 Okt 2026)

| Komponen | Status | Detail |
|---|---|---|
| Python | ✅ 3.14.0 | Untuk mock API (PRD mensyaratkan 3.11+) |
| Java JDK | ✅ 21 LTS | `JAVA_HOME=C:\Program Files\Java\jdk-21.0.11` |
| Android SDK | ✅ | `%LOCALAPPDATA%\Android\Sdk`, ANDROID_HOME ter-set |
| Android Studio | ✅ | `C:\Program Files\Android\Android Studio` |
| adb | ✅ v37.0.0 | platform-tools tersedia |
| Git | ✅ 2.51.1 | |
| Node.js / npm | ✅ v24.15.0 | Tooling pendukung |
| **Flutter SDK** | ✅ 3.47.7 stable | `C:\src\flutter`; `C:\src\flutter\bin` sudah di PATH user (terminal baru melihatnya) |
| Gradle | ✅ via wrapper proyek | ⚠️ `GRADLE_USER_HOME` user-level diubah ke `C:\Users\Ikanerss\.gradle` (lihat catatan troubleshooting) |

### Catatan troubleshooting (20 Okt 2026)

- **Build Android gagal total: "Unresolved reference 'plugins'/'id'/'run'/'require'" + `NoSuchMethodError: Settings_gradle.<init>`** → akar masalah: env var `GRADLE_USER_HOME` (level User, bawaan instalasi Gradle via Scoop) menunjuk ke `C:\Users\Ikanerss\scoop\apps\gradle\current\.gradle` yang isinya campuran cache 4 versi Gradle (8.9/9.3.1/9.4.1/9.5.0) → cache kompilasi script Kotlin stale/korup. **FIX: `GRADLE_USER_HOME` user-level diubah ke `C:\Users\Ikanerss\.gradle`** (home bersih; dist wrapper gradle-9.3.1 disalin agar tidak unduh ulang). Terbukti dengan proyek minimal → BUILD SUCCESSFUL.
- **Diuji & terbantah**: spasi di path proyek (`C:\CODE\Mobile App\...`) BUKAN penyebab (error identik saat proyek disalin ke path tanpa spasi).
- Skrip PowerShell wajib ASCII-only di mesin ini (PS 5.1 membaca file non-ASCII sebagai ANSI → parse error).
- **Build Android gagal: "Android sdkmanager did not install NDK 28.2.13676358"** → plugin Gradle Flutter (`forceNdkDownload`, FlutterPluginUtils.kt) memanggil auto-install paket SDK dengan format klasik `pkg;versi`, sedangkan cmdline-tools "latest" di mesin ini kini berisi **Android CLI baru** (bukan sdkmanager klasik) yang memakai format `pkg/versi` → auto-install gagal ("Package ndk not found. Package 28.2.13676358 not found."). **FIX: pra-install manual via Android CLI**: `android.exe sdk install "ndk/28.2.13676358"` + `android.exe sdk install "platforms/android-36"`. NDK 28.2.13676358 = pin default Flutter 3.47.7 (FlutterExtension.kt `ndkVersion`); platform android-36 dibutuhkan untuk `compileSdk 36` (SDK awalnya hanya punya android-34 & android-36.1). Setelah terpasang, `forceNdkDownload` otomatis skip (versi NDK sudah terdeteksi) — verifikasi via build sukses.
- **Build Android gagal: "Failed to find target with hash string 'android-37'"** (plugin `permission_handler_android` 14.x) → **regresi upstream [issue #1556](https://github.com/baseflow/flutter-permission-handler/issues/1556)**: 14.0.0 menaikkan compileSdk 35→37, padahal AGP max 36 & platform `android-37` klasik tidak pernah dipublikasikan (repo hanya punya `android-37.0`). **FIX: pin `permission_handler: ^12.0.3`** di pubspec.yaml (menarik `permission_handler_android` 13.x, compileSdk 35). Kembalikan ke versi terbaru setelah upstream memperbaiki.
- **Build Android gagal: "Dependency ':flutter_local_notifications' requires core library desugaring to be enabled"** → **FIX: aktifkan core library desugaring** di `android/app/build.gradle.kts`: `isCoreLibraryDesugaringEnabled = true` (dalam `compileOptions`) + `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5") }`.
- **Emulator QA**: hypervisor driver tidak ada → **FIX: install AEHD 2.2.0** elevated (`extras/google/Android_Emulator_Hypervisor_Driver/silent_install.bat`; service `aehd` RUNNING; `emulator -accel-check` → "accel: 0, AEHD (version 2.2) is installed and usable"). CATATAN: image `google_apis` API 36 **macet pre-adbd** di mesin ini (kombinasi AEHD + AMD Ryzen 3 3250U; adbd tidak pernah naik >40 menit) → pakai image ringan **`system-images;android-34;aosp_atd;x86_64`** (ATD = image untuk automated testing): AVD `forest_watch_atd`, boot headless `-no-window -gpu swiftshader_indirect` siap <1 menit. AVD `forest_watch` (API 36) disimpan tapi tidak dipakai.
- **Screenshot adb via redirection PowerShell korup** (PNG tampak hitam walau aplikasi normal) → cara benar: `adb shell screencap -p /sdcard/x.png` lalu `adb pull` (PowerShell `>` merusak byte biner).
- **APK untuk HP fisik** butuh `--dart-define=API_BASE_URL=http://127.0.0.1:8081` (default `http://10.0.2.2:8081` hanya untuk emulator) + `adb reverse tcp:8081 tcp:8081` agar HP mengakses backend mock via kabel USB.
- **Engine Flutter 3.47.7 wajib Impeller**: percobaan `--ez enable-software-rendering true` crash `FATAL ... Impeller does not support software rendering`. Jangan pakai flag itu (bukan solusi).
- **`flutter test integration_test/...` menimpa `app-debug.apk` dengan build instrumented**: setelah test (apalagi jika di-kill), APK terpasang = entrypoint test tanpa harness → launch normal menghasilkan **layar hitam** (bukan bug app). FIX: rebuild APK normal + `adb install -r`. Di HP vivo test juga pernah **stall pasca-install** (2×, log berhenti di "Installing ... 5.3s") → verifikasi E2E dilakukan manual via adb.
- **Uji offline sejati saat memakai `adb reverse`**: reverse tetap meneruskan `127.0.0.1:8081` lewat USB walau WiFi/data HP dimatikan. Untuk menguji airplane-mode, lepas dulu reverse (`adb reverse --remove tcp:8081`), baru matikan WiFi/data; pasang kembali reverse + nyalakan WiFi untuk memicu auto-sync.
- **APK release**: konfigurasi `android/app/build.gradle.kts` masih memakai debug keystore (bawaan template Flutter) — cukup untuk demo, ganti sebelum distribusi. Build handoff real (GPS/kamera asli) dengan `$env:GRADLE_USER_HOME='C:\Users\Ikanerss\.gradle'; flutter build apk --release --dart-define=API_BASE_URL=http://127.0.0.1:8081`. `AndroidManifest.xml` utama memakai `android:usesCleartextTraffic="true"` agar build release bisa mengakses backend HTTP lokal (USB/LAN); hapus sebelum produksi.
- **Tap manual di device**: koordinat dari screenshot 900x2000 tidak presisi → pakai `adb shell uiautomator dump` + parse `bounds="[x1,y1][x2,y2]"`. Hati-hati: `content-desc` kartu bisa ter-merge dengan teks tombol (regex pertama bisa menangkap kartu, bukan tombol).

## 3. Struktur Proyek

```
The_Forest_Watch/
├── PRD_The_Forest_Watch_v1.0.docx
├── docs/
│   └── DEVELOPMENT_PLAN.md          # dokumen ini
├── forest-backend/                  # Mock API (FastAPI) — cikal bakal backend asli
│   ├── app/
│   │   ├── main.py                  # entry, CORS, static /uploads
│   │   ├── routers/                 # auth, hotspots, reports, dashboard, simulate
│   │   ├── services/                # geofencing (Shapely), risk matrix, auth/JWT
│   │   ├── schemas/                 # Pydantic v2 models
│   │   └── seed/
│   │       ├── conservation_areas.geojson   # poligon kawasan contoh
│   │       ├── hotspots.json        # data dummy
│   │       └── accounts.json        # akun demo (admin/operator/ranger) + hash PIN
│   ├── uploads/                     # foto laporan yang diterima server
│   ├── requirements.txt
│   └── README.md
└── forest-mobile/                   # Flutter app (fokus utama)
    └── lib/                         # lihat Section 5
```

## 4. Mock API Server — Spesifikasi

**Stack:** FastAPI + Uvicorn + Pydantic v2 + Shapely (geofencing asli, bukan stub) + PyJWT + python-multipart.

| Method & Endpoint | Fungsi | Catatan |
|---|---|---|
| GET `/` | Health check | Sesuai PRD, 200 OK |
| POST `/api/v1/auth/login` | Login ranger → JWT | Tambahan (NFR PRD: JWT + RBAC). Input: `badge_id` + PIN dummy |
| GET `/api/v1/auth/me` | Profil ranger dari token | Sumber identitas otomatis pada laporan |
| GET `/api/v1/hotspots?limit=&risk=&date=` | Riwayat hotspot + filter | Sesuai PRD |
| POST `/api/v1/hotspots` | Ingest satelit → geofencing + risk matrix | Sesuai PRD; idempotent via `external_id` |
| GET `/api/v1/hotspots/{id}` | Detail hotspot | |
| POST `/api/v1/reports` | Terima laporan multipart (fields + `photo_evidence[]`) | Sesuai PRD; **idempotent via `client_id`** (kunci anti-duplikat sync) |
| GET `/api/v1/reports?ranger_id=` | Riwayat laporan server | |
| GET `/api/v1/dashboard/summary` | Statistik agregat | Sesuai PRD |
| POST `/api/v1/simulate/hotspot` | Generate hotspot acak (dalam/luar geofence) | Alat uji alert & geofencing di mobile |

- **Persistensi:** file JSON + folder `uploads/` (zero-dependency, mudah di-reset/diinspeksi).
- **Bind `0.0.0.0:8081`** agar dapat diakses device fisik via IP LAN.
- **Base URL di mobile:** emulator Android → `http://10.0.2.2:8081`; device fisik → `http://<IP-LAN>:8081`.
- **Geofencing:** Shapely Point-in-Polygon terhadap `conservation_areas.geojson`.
- **Risk matrix:** implementasi persis Section 4.1B PRD (CRITICAL >350K DAN ≥80%; WARNING >320K ATAU ≥60%; LOW lainnya).

## 5. Arsitektur Mobile App

**Prinsip: offline-first** — semua operasi tulis diselesaikan lokal dulu; network hanya jalur sinkronisasi.

```
lib/
├── main.dart                        # bootstrap: Hive init, ProviderScope, router
├── app.dart                         # MaterialApp.router + theme + locale ID
├── core/
│   ├── config/                      # AppConfig (base URL per environment), constants
│   ├── network/                     # DioClient + AuthInterceptor + error mapping
│   ├── storage/                     # Hive boxes: reports, outbox, hotspots cache, session
│   ├── sync/                        # SyncEngine, OutboxWorker, ConnectivityWatcher
│   ├── theme/                       # design tokens, komponen dasar (badge risiko, chip status)
│   ├── router/                      # go_router + guard auth
│   └── utils/                       # watermark painter, formatter, geo utils, logger
└── features/
    ├── auth/           # F-01: login, session, identitas ranger
    ├── home/           # F-02: insiden terdekat + banner status sinkronisasi
    ├── incidents/      # F-03: list & detail hotspot + peta
    ├── reporting/      # F-04: form ground-check (wizard)
    ├── camera/         # F-05: kamera in-app + watermark
    ├── reports/        # F-08: riwayat laporan + status sync + retry
    ├── profile/        # identitas ranger
    └── settings/       # F-09: server URL, cache, logout
```

Layer per fitur: `presentation/` (widget + Riverpod provider) → `domain/` (model + use-case) → `data/` (repository + datasource lokal/remote).

### Dependensi utama (final saat M2)

| Paket | Fungsi |
|---|---|
| `flutter_riverpod` | State management + DI |
| `go_router` | Navigasi + auth guard |
| `dio` | HTTP client + multipart upload |
| `hive_ce` + `hive_ce_flutter` | Local DB (Hive community edition, maintained) |
| `flutter_secure_storage` | Penyimpanan JWT |
| `geolocator` | GPS presisi tinggi + stream akurasi |
| `camera` | Kamera in-app (bukan galeri) |
| `permission_handler` | Izin kamera & lokasi |
| `connectivity_plus` | Deteksi transisi online/offline |
| `image` | Kompresi + komposisi watermark |
| `path_provider` | Direktori penyimpanan foto lokal |
| `flutter_map` + `latlong2` | Peta OSM (tanpa API key) |
| `uuid` | `client_id` laporan (idempotency) |
| `intl` | Format tanggal/waktu lokal |
| `json_serializable` + `build_runner` | Serialisasi model |
| `flutter_local_notifications` | Notifikasi lokal alert (persiapan Fase 2) |
| `logger` | Logging terstruktur |

## 6. Fitur MVP — Breakdown & Acceptance Criteria

### F-01 Autentikasi & Identitas Ranger
- Login `badge_id` + PIN → JWT di secure storage; auto-logout saat 401.
- Profil ranger (nama, badge, regu, posko induk) dicache lokal untuk dipakai offline.
- **AC:** App dibuka tanpa jaringan dengan sesi valid → tetap masuk ke Home.

### F-02 Dashboard Insiden Terdekat
- Daftar hotspot dari API (cache lokal), diurutkan berdasarkan jarak dari posisi ranger; badge risiko berwarna (CRITICAL merah / WARNING kuning / LOW abu-abu).
- Banner status sinkronisasi (jumlah laporan menunggu kirim).
- **AC:** Menampilkan jarak, arah, risk level, waktu kejadian; pull-to-refresh; tetap tampil dari cache saat offline.

### F-03 Detail Hotspot + Peta
- Peta OSM dengan pin hotspot + posisi ranger; data satelit (brightness K, confidence %, sumber, waktu akuisisi); hasil geofencing (status + nama kawasan).
- Tombol "Buat Laporan Ground Check" → membuka F-04 dengan `hotspot_id` + koordinat terisi.
- **AC:** Posisi pin akurat; indikator `is_inside_geofence` jelas secara visual.

### F-04 Form Laporan Ground-Check (wizard 3 langkah)
- **Langkah 1 — Detail:** estimasi luas (angka + satuan m²/hektar), jenis vegetasi, arah angin (kompas 8 arah), akses sumber air (chip: <100 m / 100–500 m / >500 m), catatan bebas.
- **Langkah 2 — Foto:** 1–5 foto wajib via kamera in-app (galeri diblokir), thumbnail + hapus.
- **Langkah 3 — Review:** ringkasan + koordinat + status urgensi; submit → tersimpan lokal (status `PENDING`) + masuk outbox.
- Status urgensi: `TERKENDALI` / `BUTUH_BANTUAN` / `DARURAT_EVAKUASI` (segmented control, warna tegas).
- **AC:** Submit berhasil 100% tanpa jaringan; draft auto-save — tidak ada data hilang saat app ditutup paksa di tengah form.

### F-05 Kamera In-App + Watermark
- Preview kamera → capture → watermark **dibakar permanen** ke gambar: header "THE FOREST WATCH", timestamp (WIB), lat/lon 6 desimal, akurasi GPS, badge ID ranger, `client_id`.
- Kompresi: sisi terpanjang maks 1920 px, JPEG q80.
- **AC:** Watermark permanen pada file hasil (bukan overlay UI); foto tersimpan lokal sebelum upload.

### F-06 GPS Geotagging Presisi
- Ambil posisi high-accuracy; tampilkan akurasi live (meter); lock koordinat saat capture/submit; simpan metadata akurasi di laporan.
- Peringatan konfirmasi jika akurasi > 50 m; blokir keras jika izin lokasi ditolak.
- **AC:** Koordinat 6 desimal; akurasi tersimpan; QA dengan mock location emulator berjalan.

### F-07 Offline Queue & Auto-Sync (inti offline-first)
- Alur submit: tulis Hive (reports + outbox) → salin foto ke direktori dokumen app → worker upload saat online.
- Worker: FIFO, multipart (`client_id` sebagai idempotency key), retry backoff (10 s → 30 s → 2 m → 10 m), maksimum N percobaan → status `FAILED` + tombol retry manual.
- Trigger sync: koneksi pulih, app kembali foreground, pull-to-refresh, dan tombol manual.
- **AC:** Skenario uji airplane-mode end-to-end: buat 3 laporan offline → aktifkan koneksi → semua tersinkron tanpa duplikat (server dedupe via `client_id`) → status berubah `SYNCED` dengan `report_id` server.

### F-08 Riwayat Laporan + Status Sync
- List semua laporan lokal dengan chip status: `DRAFT` / `PENDING` / `SYNCING` / `SYNCED` / `FAILED`.
- Detail laporan: semua field + foto ber-watermark + `report_id` server + `synced_at`.
- **AC:** Filter by status; retry manual untuk `FAILED`; badge counter di Home.

### F-09 Pengaturan
- Konfigurasi base URL server (mock/device fisik), info versi, logout, hapus data lokal (dengan konfirmasi).
- **AC:** Base URL tersimpan dan dipakai seluruh request.

## 7. Milestone & Urutan Eksekusi

| # | Milestone | Deliverable | Status |
|---|---|---|---|
| M0 | Environment | Flutter SDK stable terinstall, `flutter doctor` hijau, emulator/device siap | ✅ SELESAI 20 Okt 2026 (Android toolchain hijau; sisa warning kosmetik: duplikat adb scoop vs SDK; VS tidak terinstall = diabaikan) |
| M1 | Mock API | Server FastAPI jalan; semua endpoint + auth + seeder terverifikasi | ✅ SELESAI 20 Okt 2026 (smoke test 12/12 lulus) |
| M2 | Fondasi App | Proyek Flutter, struktur folder, tema, router, DioClient, Hive, DI | ✅ SELESAI 20 Okt 2026 (scaffold + tema + router + DioClient + Hive; analyze bersih; test 4/4; build APK debug SUKSES — fix: pin permission_handler 12.x + core library desugaring) |
| M3 | Auth | F-01 selesai | ✅ SELESAI 20 Okt 2026 — login API nyata + restore token + profil ranger; diuji E2E di HP fisik vivo I2213 (adb reverse + dart-define); unit test 11/11; integration test 1/1 lulus di device |
| M4 | Incidents | F-02 + F-03 selesai (dengan cache offline) | ✅ SELESAI 20 Okt 2026 — daftar hotspot + filter risiko + pull-refresh + ringkasan dashboard + detail insiden; unit 16/16 lulus; verifikasi visual di HP fisik vivo I2213. Catatan: cache persisten offline menyusul di M7 (offline sync) |
| M5 | Reporting | F-04 + F-06 selesai (form + GPS) | ✅ SELESAI 20 Okt 2026 — wizard 3 langkah (lokasi GPS + link hotspot, detail lapangan, konfirmasi), pesan 422 foto dibuat ramah; unit test 27/27; verifikasi visual di HP fisik. Pengiriman penuh dengan foto di M6 |
| M6 | Camera | F-05 selesai (kamera + watermark) | ✅ SELESAI 20 Okt 2026 — kamera in-app + watermark burned-in (The Forest Watch, tanggal/waktu, koordinat) + integrasi wizard; upload multipart terverifikasi di server (REP-20261020-0016, photo_01.jpg 46 KB, VERIFIED_ACTIVE_FIRE); E2E manual HP fisik; unit test 31/31 |
| M7 | Offline Sync | F-07 + F-08 selesai (queue engine + riwayat) | ✅ SELESAI 21 Okt 2026 — outbox Hive lokal-first, SyncEngine FIFO + backoff 10s/30s/2m/10m (maks 5 percobaan → FAILED + retry manual), idempotensi `client_id`, trigger koneksi pulih/foreground/timer 30 dtk/pull-refresh/tombol manual; halaman Riwayat (filter status + detail + foto) & badge/banner Home; AC airplane-mode terverifikasi di HP fisik: 3 laporan offline → auto-sync jadi REP-20261020-0017/0018/0019 tanpa duplikat, foto 46 KB tersimpan; unit/widget test 52/52 |
| M8 | Polish | F-09 + empty/error states + UX pass | ✅ SELESAI 21 Okt 2026 — halaman Pengaturan: base URL API persisten (dipakai semua request lewat `dioProvider`), validasi + reset default, uji koneksi server (HTTP 200), status koneksi; info versi 0.1.0+1 & ranger aktif; hapus data lokal dengan konfirmasi; logout; banner mode offline di Home + pull-refresh menyinkronkan antrean; unit/widget test 65/65; verifikasi UI di HP fisik |
| M9 | QA & Rilis | Unit/widget test, APK release, README + dokumentasi | ✅ SELESAI 21 Okt 2026 — `flutter analyze` bersih, `flutter test` **65/65 lulus**; APK release **real 59,8 MB** dibangun tanpa `FAKE_LOCATION`/`FAKE_CAMERA` (GPS + kamera asli) dengan `--dart-define=API_BASE_URL=http://127.0.0.1:8081`, dipasang ulang di HP fisik vivo I2213 dan smoke test berhasil: Home (ringkasan + daftar hotspot), Riwayat (3 laporan `Tersinkron`), Pengaturan (server Online, versi 0.1.0+1, ranger aktif Budi Santoso); paket handoff macOS `handoff/The_Forest_Watch_Handoff_Mac.zip` berisi APK, source backend tanpa `.venv`/`data`, dan tutorial; README root + `forest-mobile/README.md` + `docs/TUTORIAL_MACOS.md` diperbarui. Catatan rilis: APK masih ditandatangani debug keystore template — ganti keystore produksi sebelum distribusi |

### Fase 2 & 3 — Implementasi Lanjutan

Ditambahkan setelah M9 (lihat `docs/INFRASTRUCTURE.md` untuk inventaris lengkap):

- **Fase 2**: WebSocket `/ws/alerts` + bus in-process, notifikasi lokal Android/iOS (channel hotspot/dispatch/sensor), preferensi ambang risiko, haptic/suara sistem untuk KRITIS, dispatch otomatis (CRITICAL dalam geofence, least-busy/nearest) + dispatch manual admin, state machine tugas, auto-complete dari laporan, `GET /dashboard/ops`.
- **Fase 3**: registry 6 menara sensor + ingest dengan `X-Sensor-Key`, ambang suhu/PM2.5/asap, alert realtime, halaman daftar/detail + grafik tren, model **Elliptical Heuristic Spread v1.0.0** (5 horizon, GeoJSON) dan overlay peta di detail insiden.
- **UI baru**: `/dispatches`, `/dispatches/:id`, `/sensors`, `/sensors/:id`; section notifikasi di Pengaturan; shortcut di Home/Profil.
- **Belum diverifikasi**: build/test perangkat untuk modul baru, APNs/iOS, push background, model ML nyata.

### Hybrid MVP — Server Posko + Mode Lapangan

Ditambahkan untuk distribusi APK tanpa USB sesuai keputusan pemilihan model
hybrid (aplikasi tetap standalone saat offline, otomatis memakai server saat
PC posko menyala di WiFi yang sama; distribusi tim kecil/privat):

- **Cache Hive + fallback**: `LocalCacheService` (`{data, cached_at}`) untuk
  hotspot, dashboard, dispatch, sensor, prediksi, profil; repository memakai
  cache saat server tidak terjangkau (`forceCache` ketika health check
  offline).
- **Deteksi server**: `ServerStatusNotifier` memanggil `GET /api/v1/health`
  tiap 20 dtk + saat resume; `ServerModeLifecycle` menyegarkan data dan
  mengirim ulang outbox/antrean saat `offline → online`.
- **Mode Lapangan**: `SeedService` mengimpor `assets/seed/demo_bundle.json`
  (hotspot, sensor + bacaan, dispatch, prediksi, profil contoh) saat instalasi
  pertama; login cache-first; tombol **Masuk Mode Lapangan** di halaman login;
  banner mode di Home.
- **Antrean dispatch idempoten**: `dispatch_queue` + `client_action_id`;
  backend mencatat `processed_action_ids` dan mengembalikan record saat replay;
  status optimistis di cache; konflik 409 → server menang.
- **Signing & rilis**: `signingConfigs.release` dari `android/key.properties`,
  versi `1.0.0+1`, default base URL Android contoh IP LAN
  `http://192.168.1.10:8081` (dapat diubah dari login/Pengaturan).
- **Dokumentasi**: `docs/HYBRID_MODE.md`, `docs/APK_RELEASE.md`, pembaruan
  README root/mobile/backend dan `docs/INFRASTRUCTURE.md` bagian 8.
- **Verifikasi iterasi**: `flutter analyze` bersih ("No issues found!"),
  backend import + OpenAPI 25 path (termasuk `/api/v1/health`) + uji idempotensi
  `complete` (replay mengembalikan status & `completed_at` sama) + konflik 409.
  Build APK, `flutter test`, dan uji perangkat belum dijalankan pada iterasi
  ini.

## 8. Strategi Testing

- **Unit:** SyncEngine (transisi status, backoff, idempotency), watermark generator, validasi form, serialisasi model.
- **Widget:** alur wizard laporan, list riwayat dengan berbagai status, state offline banner.
- **Integration lokal:** e2e laporan → mock API → verifikasi file terupload & dedupe `client_id`.
- **QA manual device:** izin kamera/lokasi, akurasi GPS nyata, validasi watermark pada foto asli, uji airplane-mode.

## 9. Risiko & Mitigasi

| Risiko | Mitigasi |
|---|---|
| Flutter belum terinstall; first build lambat (unduh Gradle + dependencies) | Milestone 0 khusus; jalankan `flutter precache`; ekspektasi waktu pada build pertama |
| Build iOS butuh macOS | Kode 100% cross-platform sejak awal; verifikasi iOS ditunda hingga tersedia mesin macOS |
| Hive klasik tidak lagi dimaintain | Gunakan `hive_ce` (community edition) |
| Foto besar membebani sync | Kompresi q80 / maks 1920 px; upload per file; retry granular |
| Emulator tidak bisa akses `localhost` host | Dokumentasi base URL: `10.0.2.2` (emulator) vs IP LAN (device fisik) |
| Data hilang saat app crash di tengah form | Draft auto-save ke Hive setiap perubahan |

## 10. Konvensi

- **Git:** repo di root proyek, conventional commits, satu branch per milestone (`feat/m1-mock-api`, dst).
- **Dart:** `flutter_lints`, `dart format` sebelum commit.
- **Bahasa:** UI berbahasa Indonesia; kode & komentar berbahasa Inggris.
- **Domain constants:** enum Dart ↔ string API yang konsisten untuk risk level, urgency, dan sync status.
