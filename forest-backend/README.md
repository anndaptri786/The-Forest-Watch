# The Forest Watch — Mock Core Backend

Mock API server yang meniru kontrak API **PRD The Forest Watch v1.0 Section 5**, dibangun dengan stack yang sama seperti backend produksi (Python + FastAPI + Shapely) sehingga bisa berevolusi menjadi backend asli.

## Stack

| Komponen | Versi terverifikasi |
|---|---|
| Python | 3.14.0 |
| FastAPI | 0.151.0 |
| Pydantic | 2.14.1 |
| Shapely | 2.2.0 (geofencing Point-in-Polygon asli) |
| Uvicorn | 0.54.0 |
| PyJWT | 2.15.1 |

## Quick Start

```powershell
cd forest-backend
python -m venv .venv                              # sekali saja
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8081
```

Smoke test (server harus berjalan):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\smoke_test.ps1
```

## Base URL dari Aplikasi Mobile

| Target | Base URL |
|---|---|
| Emulator Android | `http://10.0.2.2:8081` |
| Device fisik (WiFi sama) | `http://<IP-LAN-PC>:8081` (cek: `ipconfig`) |
| Browser / tool lokal | `http://127.0.0.1:8081` |

Dokumentasi interaktif otomatis: `http://127.0.0.1:8081/docs` (Swagger UI).

Untuk HP ranger di WiFi yang sama (mode hybrid tanpa USB), jalankan Uvicorn
dengan `--host 0.0.0.0`, izinkan port 8081 di Windows Firewall, lalu arahkan
aplikasi ke `http://<IP-LAN-PC>:8081`. Panduan lengkap:
[`../docs/APK_RELEASE.md`](../docs/APK_RELEASE.md) dan
[`../docs/HYBRID_MODE.md`](../docs/HYBRID_MODE.md). Mobile memeriksa
`GET /api/v1/health` tiap 20 detik untuk menentukan mode server/lapangan.

## Akun Demo (Seed `app/seed/accounts.json`)

ID akun berupa nama biasa, unik tanpa peduli huruf besar/kecil (mis. `admin` =
`Admin`), spasi berlebih dirapikan. PIN disimpan sebagai hash PBKDF2-HMAC-SHA256
(120.000 iterasi + salt acak 16 byte), bukan teks biasa.

| ID Akun | PIN | Nama | Peran | Regu | Posko |
|---|---|---|---|---|---|
| `Admin` | `123456` | Admin | `admin` (superuser, tepat 1 akun) | PUSDALOPS | Pusdalops Palangka Raya |
| `Anton Setia` | `321123` | Anton Setia | `operator` | PUSDALOPS | Pusdalops Palangka Raya |
| `operator001` | `321321` | operator001 | `operator` (dummy) | PUSDALOPS | Pusdalops Palangka Raya |
| `Andi Putra` | `456654` | Andi Putra | `ranger` | REGU-ALPHA-02 | Posko Sebangau Selatan |
| `ranger001` | `456456` | ranger001 | `ranger` (dummy) | REGU-BRAVO-01 | Posko Bukit Raya |

### Peran & RBAC

- **`admin`** — tepat satu akun (`Admin`), superuser termasuk aksi lapangan. Tidak
  dapat didaftarkan, dinonaktifkan, diubah perannya, atau di-reset PIN-nya via API.
- **`operator`** — Pusdalops: melihat semua tugas/laporan, membuat & membatalkan
  dispatch, mengelola direktori, dashboard operasi, kelola akun (khusus admin);
  tidak dapat melakukan aksi lapangan (terima/berangkat/selesai) atau membuat laporan.
- **`ranger`** — petugas lapangan: hanya tugas/laporan miliknya, membuat laporan,
  aksi dispatch miliknya, melihat data.
- Registrasi mandiri `POST /api/v1/auth/register` hanya untuk `operator`/`ranger`
  → status `pending`; login ditolak 403 sampai disetujui admin. Akun tidak pernah
  dihapus, hanya `inactive`. Peran/status dibaca live dari store tiap request.
- Login gagal → 401 `Badge ID atau PIN salah.`; pending → 403 `Akun menunggu
  persetujuan admin.`; inactive → 403 `Akun dinonaktifkan.`; akses peran salah → 403
  `Akses ditolak untuk peran ini.`. Token memuat `sub`/`badge_id`/`name`/`role`,
  tetapi otorisasi selalu memakai akun terkini di store.

## Endpoint

| Method & Path | Auth | Deskripsi |
|---|---|---|
| `GET /` | - | Health check (status server + storage) |
| `GET /api/v1/health` | - | Health check ringan untuk mode hybrid mobile (HTTP 200 = server online) |
| `POST /api/v1/auth/login` | - | Login `badge_id` (ID akun/nama) + `pin` → JWT (hanya akun aktif) |
| `POST /api/v1/auth/register` | - | Daftar akun baru (`operator`/`ranger`) → 201 status `pending` |
| `GET /api/v1/auth/me` | Bearer | Profil akun terkini dari token |
| `GET /api/v1/accounts?status=` | admin | Daftar akun (filter `pending`/`active`/`inactive`) |
| `POST /api/v1/accounts` | admin | Buat akun langsung (status `active`) |
| `POST /api/v1/accounts/{id}/approve` | admin | Setujui pendaftar (`pending` → `active`) |
| `POST /api/v1/accounts/{id}/reject` | admin | Tolak pendaftar (`pending` → `inactive`) |
| `POST /api/v1/accounts/{id}/deactivate` | admin | Nonaktifkan akun (admin utama ditolak 403) |
| `POST /api/v1/accounts/{id}/reset-pin` | admin | Reset PIN akun (body `pin`) |
| `PATCH /api/v1/accounts/{id}` | admin | Ubah peran (`role`: `operator`/`ranger`) |
| `GET /api/v1/hotspots?limit=&risk=&date=` | Bearer | Riwayat hotspot + filter (date: `YYYY-MM-DD`, UTC) |
| `POST /api/v1/hotspots` | - | Ingest satelit → geofencing + risk matrix (idempotent via `external_id`) |
| `GET /api/v1/hotspots/{id}` | Bearer | Detail hotspot |
| `POST /api/v1/reports` | admin/ranger | Laporan ground-check (multipart: fields + `photo_evidence[]`); operator ditolak 403 |
| `GET /api/v1/reports?ranger_id=&status=` | Bearer | Riwayat laporan (ranger hanya miliknya; admin/operator semua) |
| `GET /api/v1/dashboard/summary` | Bearer | Statistik agregat |
| `POST /api/v1/simulate/hotspot` | admin | **[dev tool]** Generate hotspot sintetis untuk uji alert |
| `GET /uploads/...` | - | File foto laporan |

## Perilaku Penting untuk Integrasi Mobile

### Idempotency (kunci anti-duplikat offline sync)
- **Laporan:** kirim `client_id` (UUID yang digenerate mobile). Replay dengan `client_id` sama → server merespons **200 OK** dengan `report_id` yang sama (bukan 201), tidak membuat duplikat. Mobile harus menganggap 200 dan 201 sebagai sukses.
- **Ingest hotspot:** replay `external_id` sama → 200 OK dengan record yang sama.
- **Aksi dispatch (antrean offline):** body opsional menyertakan `client_action_id` (8–64 karakter, UUID dari mobile). ID yang sudah diterapkan disimpan di `processed_action_ids` (maks. 50 terakhir per tugas); replay dengan ID sama mengembalikan record saat ini tanpa mengubah status lagi. Retry aksi berbeda pada status yang sudah berubah tetap mendapat 409 (server menang). Body kosong tetap diterima untuk kompatibilitas klien lama.

### Pemetaan Status Laporan
| `urgency_status` (dari mobile) | `status` (respons server) |
|---|---|
| `DARURAT_EVAKUASI` | `VERIFIED_ACTIVE_FIRE` |
| `BUTUH_BANTUAN` | `VERIFIED_NEEDS_ASSISTANCE` |
| `TERKENDALI` | `VERIFIED_UNDER_CONTROL` |

### Aturan Risk Matrix (PRD 4.1B, dieksekusi Shapely + rule engine)
- **CRITICAL:** brightness > 350 K **DAN** confidence ≥ 80% **dan** di dalam geofence → `IMMEDIATE_GROUND_CHECK`, `alert_dispatched: true`
- **WARNING:** brightness > 320 K **ATAU** confidence ≥ 60% **dan** di dalam geofence → `SCHEDULE_GROUND_CHECK_2H`
- **LOW:** selain itu (termasuk semua titik di luar kawasan) → `LOG_ONLY`

### Validasi Foto Laporan
- Wajib **1–5 foto**, tipe `image/jpeg` / `image/png`, maksimum 10 MB per file.
- Foto disimpan di `uploads/{report_id}/photo_NN.jpg`.

### Autentikasi
- Semua endpoint user-facing butuh header `Authorization: Bearer <token>`.
- Token JWT berlaku 12 jam. Secret dev ada di `app/config.py` (ganti untuk produksi).

## Struktur

```
forest-backend/
├── app/
│   ├── main.py            # entry point, CORS, static /uploads
│   ├── config.py          # settings (paths, JWT, batasan foto)
│   ├── schemas.py         # Pydantic models (kontrak API)
│   ├── routers/           # auth, hotspots, reports, dashboard, simulate
│   ├── services/          # geofencing (Shapely), risk matrix, auth (JWT), store (JSON)
│   └── seed/              # conservation_areas.geojson, rangers, hotspots, reports
├── data/                  # data runtime (auto-created, seed di-copy saat pertama boot)
├── uploads/               # foto laporan yang diterima
├── scripts/smoke_test.ps1 # 12 test end-to-end terhadap semua endpoint
└── requirements.txt
```

## Reset Data

Hapus folder `data/` dan `uploads/` lalu restart server — seed awal akan dimuat ulang.

> **Catatan:** data runtime (`data/`, `uploads/`, `.venv/`) sengaja di-`.gitignore`.

## Data Geofencing Seed

Tiga kawasan konservasi contoh di Kalimantan Tengah:
1. **Taman Nasional Sebangau** — poligon utama (contoh PRD `-2.53421, 111.45231` berada di dalamnya)
2. **Hutan Lindung Bukit Raya**
3. **Cagar Alam Sungai Katingan**

Ganti file `app/seed/conservation_areas.geojson` dengan batas kawasan sesungguhnya saat data tersedia.

---

## Fase 2 — Robust Operations (implemented)

Fitur operasional darurat di atas kontrak PRD v1.0. Semua endpoint tetap
memakai JWT ranger kecuali ingest sensor (header perangkat) dan WebSocket
(token query karena browser tidak bisa mengirim header saat handshake).

### Realtime alerting (WebSocket)

| Endpoint | Deskripsi |
|---|---|
| `WS /ws/alerts?token=<JWT>` | Stream envelope `{event, emitted_at, data}`. Event: `hotspot.created`, `dispatch.created`, `dispatch.updated`, `sensor.alert`, `report.created`. |
| `GET /api/v1/alerts?limit=50&since=<ISO-8601>` | Replay ring buffer 100 event terakhir untuk klien yang baru reconnect. |

Bus bersifat in-process (satu worker uvicorn), cukup untuk demo/lapangan
skala kecil. Untuk produksi ganti dengan Redis pub/sub atau broker lain tanpa
mengubah envelope.

### Modul Dispatching

| Endpoint | Akses | Deskripsi |
|---|---|---|
| `GET /api/v1/dispatches?status=&ranger_id=&limit=` | Ranger/Admin | Ranger hanya melihat tugasnya; admin melihat semua. |
| `GET /api/v1/dispatches/{id}` | Pemilik/Admin | Detail tugas. |
| `POST /api/v1/dispatches` | Admin | Dispatch manual (`hotspot_id`, opsional `ranger_id`, `priority`, `notes`, `deadline_minutes`). |
| `POST /api/v1/dispatches/{id}/accept` | Pemilik/Admin | `PENDING → ACCEPTED` (body opsional `{notes?, client_action_id?}`). |
| `POST /api/v1/dispatches/{id}/decline` | Pemilik/Admin | `PENDING → DECLINED`. |
| `POST /api/v1/dispatches/{id}/en-route` | Pemilik/Admin | `ACCEPTED → EN_ROUTE`. |
| `POST /api/v1/dispatches/{id}/complete` | Pemilik/Admin | `ACCEPTED/EN_ROUTE → COMPLETED` (`report_id?`, `notes?`). |
| `POST /api/v1/dispatches/{id}/cancel` | Admin | Batalkan tugas aktif. |
| `GET /api/v1/rangers` | Admin | Direktori ranger lapangan untuk formulir dispatch. |

Hotspot **CRITICAL** baru di dalam geofence otomatis membuat tugas untuk
ranger paling sedikit tugas aktifnya (tie-break: posko terdekat). Laporan
ground-check yang dikirim ranger otomatis menutup tugas yang cocok.

### Ringkasan operasi

`GET /api/v1/dashboard/ops` mengembalikan jumlah dispatch aktif/pending,
status menara sensor, laporan hari ini, dan `last_updated` untuk Pusdalops.

## Fase 3 — Smart Predictive (implemented)

### Sensor IoT menara

| Endpoint | Deskripsi |
|---|---|
| `GET /api/v1/sensors?status=` | Registry 6 menara contoh (Sebangau) + bacaan terakhir. |
| `GET /api/v1/sensors/{sensor_id}` | Detail satu menara. |
| `GET /api/v1/sensors/{sensor_id}/readings?limit=` | Riwayat telemetri (untuk grafik). |
| `POST /api/v1/sensors/readings` | Ingest firmware menara. Wajib header `X-Sensor-Key`. |

Ambang alert ada di `app/config.py` (`SENSOR_TEMP_ALERT_C = 60`,
`SENSOR_PM25_ALERT_UGM3 = 150`, `SENSOR_SMOKE_ALERT_INDEX = 80`) dan dapat
diubah tanpa menyentuh kode. Bacaan di atas ambang memicu event
`sensor.alert` ke semua klien realtime.

Kunci perangkat default untuk demo: `forest-watch-iot-dev-key`
(ganti lewat `SENSOR_INGEST_KEY` sebelum produksi).

### Prediksi sebaran api

`GET /api/v1/predictions/{hotspot_id}` menghasilkan polygon GeoJSON untuk
horizon 30/60/120/180/360 menit memakai **Elliptical Heuristic Spread v1.0.0**:
brightness & confidence hotspot + angin, kelembapan, dan hujan mock
(deterministik per hotspot per hari). Respons memuat `area_ha`,
`head_distance_m`, `spread_rate_m_per_min`, `summary` bahasa Indonesia, dan
`confidence`. Model ini transparan dan bukan pengganti penilaian lapangan;
kontrak API siap diganti model ML tanpa perubahan klien.

### Dev tools

| Endpoint | Deskripsi |
|---|---|
| `POST /api/v1/simulate/hotspot` | Buat hotspot sintetis (default sekarang CRITICAL: brightness 358.4 / confidence 85) → memicu WebSocket + auto-dispatch. |
| `POST /api/v1/simulate/sensor-alert` | Kirim bacaan alert dari menara terdaftar (default `IOT-SBG-04`) → memicu `sensor.alert`. |

Contoh cepat:

```bash
# Hotspot kritis baru (butuh JWT admin/ranger? endpoint dev tidak butuh auth)
curl -X POST http://127.0.0.1:8081/api/v1/simulate/hotspot \
  -H "Content-Type: application/json" -d '{}'

# Bacaan sensor di atas ambang
curl -X POST http://127.0.0.1:8081/api/v1/simulate/sensor-alert \
  -H "Content-Type: application/json" -d '{}'
```
