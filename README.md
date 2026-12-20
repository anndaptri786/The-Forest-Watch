# The Forest Watch

Aplikasi mobile **ranger** untuk pelaporan *ground-check* titik panas (hotspot) kebakaran hutan di Kalimantan. Dibangun dengan **Flutter** (Android + iOS) dan backend mock **FastAPI** yang meniru kontrak API PRD v1.0.

Fokus MVP: **offline-first** — laporan dibuat 100% tanpa sinyal, disimpan di perangkat, lalu terkirim otomatis saat koneksi pulih, dengan foto bukti berwatermark dan idempotensi anti-duplikat.

> **Tutorial paling gampang (Windows & macOS):**
> buka **[`docs/TUTORIAL_WINDOWS_MAC.md`](docs/TUTORIAL_WINDOWS_MAC.md)**.
> Satu file berisi dua panduan lengkap: **Bagian A Windows** dan
> **Bagian B macOS** — dari pasang Python, menyalakan server, memasang APK,
> sampai login di HP.

## Tampilan

| Beranda | Riwayat Laporan | Pengaturan |
|---|---|---|
| ![Beranda](docs/screenshots/home.png) | ![Riwayat](docs/screenshots/riwayat-tersinkron.png) | ![Pengaturan](docs/screenshots/pengaturan.png) |

## Status

Seluruh milestone M0–M9 selesai dan terverifikasi (unit/widget test 65/65, E2E di HP fisik vivo I2213). **Fase 2 (Robust Operations)** dan **Fase 3 (Smart Predictive)** sudah terimplementasi di kode; build/test untuk modul baru belum dijalankan pada iterasi dokumentasi ini. **Hybrid MVP** (server posko WiFi + Mode Lapangan offline + seed + antrean dispatch + signing rilis) juga sudah terimplementasi; lihat [`docs/HYBRID_MODE.md`](docs/HYBRID_MODE.md) dan [`docs/APK_RELEASE.md`](docs/APK_RELEASE.md).

| Milestone | Hasil |
|---|---|
| M0 Environment | Flutter 3.47.7, Android toolchain hijau |
| M1 Mock API | FastAPI + seeder + smoke test 12/12 |
| M2 Fondasi App | Tema, router, Dio, Hive, DI |
| M3 Auth (F-01) | Login/JWT/restore sesi + profil ranger |
| M4 Incidents (F-02/F-03) | Dashboard, daftar + filter hotspot, detail |
| M5 Reporting (F-04/F-06) | Wizard 3 langkah + GPS + validasi |
| M6 Camera (F-05) | Kamera in-app + watermark + upload multipart |
| M7 Offline Sync (F-07/F-08) | Outbox Hive, retry backoff, riwayat + status |
| M8 Polish (F-09) | Pengaturan, base URL, offline banner, hapus data |
| M9 QA & Rilis | Analyze bersih, 65/65 test, APK release real |
| Fase 2 — Robust Ops | WebSocket realtime + notifikasi lokal, dispatch otomatis/manual, audio-haptic darurat, counter dashboard |
| Fase 3 — Smart Predictive | Sensor IoT (registry/ingest/alert) + prediksi sebaran elips + overlay peta |
| Hybrid MVP | Cache Hive + fallback offline, health check server 20 dtk, Mode Lapangan + seed, antrean aksi dispatch idempoten, halaman login/pengaturan hybrid, signing rilis |

Detail rencana & catatan teknis: [`docs/DEVELOPMENT_PLAN.md`](docs/DEVELOPMENT_PLAN.md). Peta infrastruktur UI→backend: [`docs/INFRASTRUCTURE.md`](docs/INFRASTRUCTURE.md). Panduan hybrid & distribusi APK: [`docs/HYBRID_MODE.md`](docs/HYBRID_MODE.md), [`docs/APK_RELEASE.md`](docs/APK_RELEASE.md).

## Struktur Proyek

```
The_Forest_Watch/
├── docs/TUTORIAL_WINDOWS_MAC.md # tutorial lengkap Windows + macOS (satu file)
├── Mulai_Server_Windows.bat    # peluncur server sekali klik (Windows)
├── Mulai_Server_Mac.command    # peluncur server sekali klik (macOS)
├── Izinkan_Firewall_Windows.bat # buka port 8081 untuk HP (Windows, sekali klik)
├── scripts/start_server.py     # peluncur lintas platform (venv, dependensi, info IP)
├── dist/The_Forest_Watch-1.0.0.apk  # APK siap dibagikan
├── docs/DEVELOPMENT_PLAN.md   # rencana, status milestone, troubleshooting
├── docs/INFRASTRUCTURE.md      # inventaris UI → backend (Fase 1–3)
├── docs/HYBRID_MODE.md         # arsitektur hybrid server + lapangan
├── docs/APK_RELEASE.md         # setup server LAN, signing, distribusi APK tanpa USB
├── figma-plugin/              # plugin generator UI Figma (Clean · 19 layar · 3 peran · Light/Dark)
├── forest-backend/            # mock API FastAPI (port 8081)
│   ├── app/                   # routers, services, seed
│   ├── scripts/smoke_test.ps1 # 12 test end-to-end API
│   └── README.md              # kontrak API lengkap
└── forest-mobile/             # aplikasi Flutter
    ├── lib/core/              # config, network, storage, sync, router, theme,
    │                          # notifications, realtime, location, camera
    ├── assets/seed/           # demo_bundle.json untuk Mode Lapangan pertama
    ├── lib/features/          # auth, home, incidents, reporting, reports,
    │                          # profile, settings, alerts, dispatch, sensors,
    │                          # prediction
    ├── test/                  # unit + widget test
    └── README.md              # panduan app: arsitektur, build, test
```

## Quick Start

### 1. Backend mock

```powershell
cd forest-backend
python -m venv .venv                                    # sekali saja
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8081
```

Swagger UI: <http://127.0.0.1:8081/docs>

### 2. Aplikasi (device fisik via USB)

```powershell
adb reverse tcp:8081 tcp:8081
cd forest-mobile
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8081
```

Emulator Android: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081` (default APK hybrid adalah contoh IP LAN `http://192.168.1.10:8081` yang dapat diubah dari halaman login/Pengaturan). Build & opsi lainnya ada di [`forest-mobile/README.md`](forest-mobile/README.md).

### 3. APK hybrid tanpa USB

1. Di PC server (WiFi yang sama): jalankan Uvicorn dengan `--host 0.0.0.0 --port 8081` dan buka firewall port 8081.
2. Build APK: `cd forest-mobile && flutter build apk --release` (keystore rilis opsional untuk uji lokal; lihat panduan).
3. Bagikan `build/app/outputs/flutter-apk/app-release.apk` lewat Google Drive/Telegram; di HP izinkan **Install unknown apps** lalu pasang.
4. Di halaman login HP, atur **Server posko** ke `http://<IP-LAN-PC>:8081`, masuk, lalu aplikasi otomatis memakai server saat WiFi posko aktif dan Mode Lapangan saat tidak.

Langkah lengkap (termasuk keystore, firewall, uji coba, troubleshooting): [`docs/APK_RELEASE.md`](docs/APK_RELEASE.md).

### Akun Demo

ID akun berupa nama biasa (tidak peka huruf besar/kecil). Semua akun seed berstatus aktif.

| ID Akun | PIN | Nama | Peran |
|---|---|---|---|
| `Admin` | `123456` | Admin | Admin Pusdalops (superuser, tepat 1 akun) |
| `Anton Setia` | `321123` | Anton Setia | Operator Pusdalops |
| `operator001` | `321321` | operator001 | Operator Pusdalops (dummy) |
| `Andi Putra` | `456654` | Andi Putra | Ranger, REGU-ALPHA-02 |
| `ranger001` | `456456` | ranger001 | Ranger, REGU-BRAVO-01 (dummy) |

Alur akun: pendaftaran mandiri hanya untuk peran **Operator** atau **Ranger** dan
berstatus **pending** sampai disetujui Admin di menu **Profil → Kelola Akun**.
Akun tidak pernah dihapus (hanya dinonaktifkan); Admin tidak dapat dinonaktifkan,
diubah perannya, atau di-reset PIN-nya lewat API. Peran dan status dibaca langsung
dari penyimpanan pada setiap permintaan.

## Fitur

- **F-01 Autentikasi** — login ID akun (nama biasa, tidak peka huruf besar/kecil) + PIN, daftar akun Operator/Ranger (pending sampai disetujui), token JWT di secure storage, sesi dipulihkan saat app dibuka.
- **Kelola Akun (Admin)** — menu Profil → Kelola Akun: setujui/tolak pendaftar, ubah peran, reset PIN, nonaktifkan akun, buat akun; navigasi bawah mengikuti peran (island mengambang 4 tab untuk Ranger, 3 tab untuk Operator/Admin).
- **F-02 Dashboard & Daftar Hotspot** — ringkasan risiko, filter Semua/Kritis/Waspada/Pantau, pull-to-refresh, cache offline.
- **F-03 Detail Insiden** — koordinat, area konservasi, skor risiko, rekomendasi tindakan, tombol buat laporan.
- **F-04 Wizard Laporan** — 3 langkah: lokasi GPS + hotspot, detail lapangan (urgensi, deskripsi, area, vegetasi, angin, akses air), konfirmasi.
- **F-05 Kamera + Watermark** — foto bukti in-app dengan watermark The Forest Watch, tanggal/waktu, dan koordinat; maksimal 5 foto.
- **F-06 Pengiriman Laporan** — multipart ke `POST /api/v1/reports`, pesan validasi server ditampilkan ramah.
- **F-07 Sinkronisasi Offline** — outbox Hive lokal-first, FIFO, backoff 10s/30s/2m/10m, maks 5 percobaan, idempotensi `client_id`, auto-sync saat koneksi pulih/foreground/timer/manual.
- **F-08 Riwayat Laporan** — status Draf/Menunggu/Mengirim/Tersinkron/Gagal, filter status, detail + foto, kirim ulang, badge & banner pending di Home.
- **F-09 Pengaturan** — base URL API (persisten + validasi + reset), uji koneksi server, status koneksi, versi aplikasi, hapus data lokal (konfirmasi), logout.

### Fase 2 — Robust Operations

- **Realtime alerting** — WebSocket `/ws/alerts` + notifikasi lokal perangkat (hotspot, dispatch, sensor); tap notifikasi langsung membuka detail; getaran + suara sistem untuk KRITIS.
- **Dispatch otomatis** — hotspot CRITICAL di dalam geofence otomatis ditugaskan ke ranger paling sedikit tugas/terdekat; state machine PENDING → ACCEPTED → EN_ROUTE → COMPLETED/DECLINED/CANCELLED.
- **Dispatch manual Pusdalops** — admin membuat tugas dari aplikasi (pilih hotspot + ranger); ranger menerima/menolak/menjalankan/menyelesaikan.
- **Ringkasan operasi** — `GET /api/v1/dashboard/ops` untuk jumlah tugas aktif/pending dan status sensor.

### Fase 3 — Smart Predictive

- **Sensor IoT** — 6 menara contoh, ingest telemetri dengan header perangkat, ambang suhu/PM2.5/asap, daftar + detail + grafik tren, alert realtime.
- **Prediksi sebaran api** — model elips heuristik (angin, kelembapan, hujan, brightness/confidence) untuk 30/60/120/180/360 menit; polygon GeoJSON ditampilkan di peta detail insiden (OpenStreetMap + toggle lapisan **Satelit** Esri World Imagery, tanpa API key).

## Testing

```powershell
cd forest-mobile
flutter analyze
flutter test
```

Unit + widget test mencakup mesin sinkronisasi (transisi status, backoff, idempotensi), store pengaturan, repository, controller wizard, dan halaman-halaman utama. Integration test tersedia di `integration_test/` (catatan: pada sebagian perangkat, `flutter test integration_test` bisa macet setelah instalasi — verifikasi E2E manual via `adb` adalah jalur utama yang dipakai saat pengembangan).

## Batasan yang Diketahui

- Backend masih **mock** (data JSON + JWT dev); belum terhubung ke layanan produksi.
- Build **iOS** belum diverifikasi karena membutuhkan macOS — kode 100% cross-platform dan target iOS sudah disiapkan.
- APK release kini membaca `android/key.properties` + keystore rilis; bila belum dibuat, build jatuh ke debug keystore (hanya untuk uji lokal) dan Gradle memberi peringatan.
- Mode Lapangan memakai data cache/seed terakhir; data yang belum pernah diunduh tidak tersedia offline. Distribusi APK hanya untuk tim kecil/privat.
- Hybrid MVP belum diuji build APK/test otomatis pada iterasi ini; verifikasi statis `flutter analyze` bersih dan pemeriksaan backend (OpenAPI + idempotensi dispatch) lulus.
- Notifikasi push background (FCM/APNs) belum ada; notifikasi lokal saat ini berasal dari WebSocket selama proses aplikasi hidup.
- Prediksi sebaran masih model heuristik + cuaca mock, bukan ML terlatih.
- Data sensor IoT masih sintetis; ingest perangkat nyata belum diuji.
- Modul Fase 2/3 belum memiliki unit/widget test otomatis.

