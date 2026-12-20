# Mode Hybrid — Server Posko + Lapangan

The Forest Watch berjalan **berdiri sendiri saat offline** dan otomatis memakai
server posko saat PC server menyala di WiFi yang sama. Tidak ada IP server
yang dikunci di dalam APK: alamat diatur dari halaman login atau Pengaturan.

## Cara Kerja

```
        HP ranger (Flutter)                         PC posko (FastAPI)
 ┌──────────────────────────────┐            ┌──────────────────────────────┐
 │ UI / Riverpod                │            │ /api/v1/health (ping 20 dtk) │
 │  ├─ Repository               │   WiFi     │ /api/v1/hotspots, sensors,   │
 │  │   ├─ coba server (10 dtk) │◀──────────▶│ dispatch, predictions, ...   │
 │  │   └─ fallback cache Hive  │   HTTP     │ /ws/alerts (WebSocket)       │
 │  ├─ LocalCacheService (Hive) │            │ JSON store + uploads/        │
 │  ├─ DispatchQueue (Hive)     │            └──────────────────────────────┘
 │  └─ Outbox laporan (Hive)    │
 └──────────────────────────────┘
```

### Status koneksi server

`ServerStatusNotifier` memanggil `GET /api/v1/health` setiap 20 detik dan saat
aplikasi kembali ke foreground (timeout 3 detik). Status yang ditampilkan:

| Status | Arti | Perilaku aplikasi |
|---|---|---|
| **Server online** | Health check HTTP 200 | Data diambil dari server, disalin ke cache Hive |
| **Mode Lapangan** | Server tidak terjangkau | Data terakhir dari cache dipakai; tidak menunggu timeout jaringan |
| **Memeriksa** | Belum ada hasil | Memakai cache bila ada; UI tetap responsif |

Perubahan `offline → online` otomatis menyegarkan profil, hotspot, dashboard,
dispatch, sensor, prediksi, lalu mengirim outbox laporan dan antrean aksi
dispatch.

### Cache lokal

`LocalCacheService` menyimpan `{data, cached_at}` di box Hive:

`hotspots_cache`, `dashboard_cache`, `dispatch_cache`, `sensor_cache`,
`prediction_cache`, `ranger_profile`, `meta_cache`.

Data yang di-cache: daftar & detail hotspot, ringkasan dashboard, daftar &
detail dispatch, direktori ranger, daftar & detail sensor + riwayat bacaan,
prediksi sebaran per hotspot, dan profil ranger terakhir. Saat server gagal
dijangkau, repository membaca cache; hanya bila cache belum ada muncul pesan
**"Server posko tidak terjangkau dan data ini belum pernah diunduh..."**
(`OfflineCacheMissException`).

### Mode Lapangan tanpa login server

Saat pertama dibuka, aplikasi mengimpor `assets/seed/demo_bundle.json`
(hotspot, sensor + bacaan, dispatch, prediksi, direktori ranger, profil contoh
`Andi Putra`). Halaman login menampilkan tombol **"Masuk Mode Lapangan
(offline)"** bila profil contoh atau profil login terakhir tersedia. Mode ini
tidak memiliki token server, sehingga aksi yang butuh server (buat laporan ke
server) tetap masuk outbox dan menunggu sinkronisasi.

### Antrean aksi dispatch

Aksi dispatch (terima, tolak, berangkat, selesai, batalkan) yang gagal karena
server tidak terjangkau disimpan di `dispatch_queue` dengan
`client_action_id` (UUID). Status tugas langsung diperbarui secara optimistis
di cache. Saat server kembali, `DispatchSyncService` mengirim ulang aksi:

- Server menyimpan `processed_action_ids` per tugas sehingga retry tidak
  menggandakan aksi (idempoten).
- Bila server sudah mengubah status lebih dulu (HTTP 409), aksi antrean
  dibuang dan **status server yang dipakai**.
- Error permanen lain (404/422) juga dibuang agar antrean tidak macet.

### Laporan lapangan

Outbox laporan (`report_outbox`) sudah offline-first dengan `client_id`
idempoten dan retry backoff; tidak berubah di mode hybrid. Saat server kembali
online, `SyncLifecycle` dan `ServerModeLifecycle` mengirim ulang laporan.

## Batasan yang Diketahui

- Data yang belum pernah di-cache tidak bisa dibuka offline (mis. hotspot baru
  dari server). Aplikasi menampilkan pesan yang jelas.
- Notifikasi realtime hanya aktif saat aplikasi berjalan dan server terjangkau;
  push notification saat aplikasi ditutup (FCM/APNs) belum ada.
- Mode Lapangan tidak memvalidasi PIN ke server — ini kenyamanan operasional
  untuk tim kecil, bukan kontrol keamanan penuh. Jangan bagikan APK ke publik.
- Token JWT berlaku 12 jam; saat server online kembali, token kedaluwarsa
  membuat aplikasi meminta login ulang (profil lokal dibersihkan).
- Aksi dispatch yang antre memakai status optimistis; bila server menolak
  (mis. tugas sudah dibatalkan admin), perubahan lokal akan diganti status
  server saat sinkronisasi.
- Prediksi sebaran api dihitung server. Cache hanya berisi prediksi terakhir
  yang pernah diunduh (dan prediksi dari seed).
