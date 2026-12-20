# Panduan Hybrid: Server Posko di WiFi + APK Tanpa USB

> **Ingin cara paling mudah (tanpa mengetik perintah, Windows & macOS)?**
> Ikuti **[`TUTORIAL_WINDOWS_MAC.md`](TUTORIAL_WINDOWS_MAC.md)**: satu file
> berisi tutorial lengkap Windows dan macOS. Halaman ini adalah panduan teknis
> lanjutan (keystore, build manual, firewall, troubleshooting).

Panduan untuk tim kecil: satu PC menjalankan backend FastAPI, HP ranger
memasang APK yang dibagikan lewat Google Drive/Telegram, lalu terhubung
otomatis saat berada di WiFi yang sama. Detail arsitektur mode hybrid ada di
[`HYBRID_MODE.md`](HYBRID_MODE.md).

## 1. Menyiapkan PC Server Posko

1. Pastikan Python 3.11+ terpasang (proyek ini dikembangkan dengan 3.14).
2. Dari folder proyek:

   ```powershell
   cd forest-backend
   python -m venv .venv
   .venv\Scripts\python.exe -m pip install -r requirements.txt
   ```

3. Beri IP statis / DHCP reservation untuk PC (contoh `192.168.1.10`) di router
   agar alamat tidak berubah. Cek IP dengan `ipconfig` (IPv4 adapter WiFi).
4. Jalankan server yang mendengarkan seluruh interface LAN:

   ```powershell
   .venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8081
   ```

5. Izinkan port **8081/TCP** di Windows Firewall (Private network):

   ```powershell
   New-NetFirewallRule -DisplayName "Forest Watch Backend 8081" -Direction Inbound -Protocol TCP -LocalPort 8081 -Action Allow -Profile Private
   ```

6. Uji dari HP (browser HP, WiFi sama): buka `http://192.168.1.10:8081/docs`.
   Bila halaman Swagger terbuka, HP sudah bisa menjangkau server.

> Jangan gunakan `127.0.0.1` atau `localhost` di HP — itu menunjuk ke HP itu
> sendiri. `10.0.2.2` hanya untuk emulator Android di PC yang sama.

### Menjalankan server otomatis (opsional)

Buat shortcut Windows yang menjalankan perintah di langkah 4, atau daftarkan
sebagai Scheduled Task saat logon. Pastikan folder `data/` dan `uploads/`
di-backup berkala (cukup salin foldernya saat server berhenti).

## 2. Membangun APK Release

APK bersifat **universal** (satu file untuk semua HP Android), tanpa IP
server yang dikunci: alamat default di APK hanyalah contoh
`http://192.168.1.10:8081` dan selalu dapat diganti dari halaman login atau
**Pengaturan → Base URL API**. Bila ingin default lain saat build:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.10:8081
```

### 2.1 Keystore rilis (sekali saja, lalu simpan baik-baik)

```powershell
cd forest-mobile
keytool -genkey -v -keystore android\upload-keystore.jks `
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Bila `keytool` tidak ada di PATH, pakai keytool dari Android Studio, mis.
`& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" ...`
dengan argumen yang sama. Simpan password keystore di tempat aman.

Buat file `forest-mobile/android/key.properties` (jangan dibagikan, sudah
di-ignore git):

```properties
storePassword=<password-keystore>
keyPassword=<password-key>
keyAlias=upload
storeFile=C:/CODE/Mobile App/The_Forest_Watch/forest-mobile/android/upload-keystore.jks
```

`android/app/build.gradle.kts` membaca `android/key.properties`; bila ada,
APK release ditandatangani keystore tersebut. Bila tidak ada, build tetap
berjalan dengan debug keystore dan Gradle mencetak peringatan — **hanya untuk
uji lokal, jangan dibagikan**.

### 2.2 Build

```powershell
cd forest-mobile
flutter pub get
flutter build apk --release
```

Hasil: `forest-mobile\build\app\outputs\flutter-apk\app-release.apk`.

Simpan keystore + `key.properties` di tempat aman. Untuk update versi, naikkan
`version: 1.0.0+1` di `pubspec.yaml` lalu build ulang dengan keystore yang sama
agar APK dapat memperbarui aplikasi yang terpasang.

## 3. Membagikan APK Tanpa Kabel USB

Pilih salah satu:

- **Google Drive** — unggah `app-release.apk`, bagikan link (siapa saja yang
  punya link / anggota tim), ranger mengunduh lewat browser HP.
- **Telegram** — kirim file APK ke grup/kontak tim; Telegram mempertahankan
  file sebagai dokumen.

Langkah di HP ranger:

1. Unduh `app-release.apk` dari Drive/Telegram.
2. Buka file (notifikasi unduhan atau aplikasi Files).
3. Android meminta izin **"Instal aplikasi tidak dikenal" / "Install unknown
   apps"** — izinkan untuk aplikasi Files/Chrome/Telegram yang dipakai.
4. Ketuk **Instal** → **Buka**. Play Protect boleh memilih "Instal saja" untuk
   APK di luar Play Store.
5. Bila ada pembaruan APK, unduh dan pasang tanpa menghapus data (selama
   ditandatangani keystore yang sama).

Catatan: APK **tidak** untuk iPhone; iPhone memerlukan build Xcode terpisah.

## 4. Penggunaan Pertama Kali di Lapangan

1. Nyalakan HP di WiFi posko, buka aplikasi.
2. Di halaman login, periksa kartu **Server posko** dan ketuk **Atur** bila IP
   belum sesuai; isi `http://192.168.1.10:8081`.
3. Masuk dengan akun, mis. `Andi Putra` / `456654` (ranger) atau `Admin` / `123456`. Data hotspot, sensor,
   dispatch, dan prediksi langsung tersimpan di cache.
4. Matikan WiFi / bawa ke lapangan. Banner **Mode offline** muncul; data
   terakhir tetap bisa dibaca.
5. Laporan ground-check yang dibuat masuk outbox; aksi dispatch masuk antrean.
   Saat kembali ke WiFi posko dan server menyala, aplikasi otomatis sinkron
   (indikator status di Pengaturan berubah menjadi **Terhubung**).
6. Belum pernah login? Tanpa server, halaman login menampilkan **"Masuk Mode
   Lapangan (offline)"** dengan data contoh bawaan.

## 5. Daftar Periksa Uji Coba (3–5 HP)

- [ ] `GET http://<IP-PC>:8081/api/v1/health` merespons 200 dari browser HP.
- [ ] APK terpasang di HP tanpa Play Store (izin unknown apps).
- [ ] Login berhasil dan kartu Server posko menampilkan "Terhubung".
- [ ] Pengaturan → Tampilan → **Mode gelap** mengubah tema seluruh layar; tutup & buka ulang aplikasi → tema tetap tersimpan.
- [ ] Mode pesawat/WiFi dimatikan → banner Mode offline, beranda tetap tampil.
- [ ] Buat laporan saat offline → muncul di Riwayat sebagai menunggu; saat
      server kembali, status berubah menjadi Tersinkron.
- [ ] Aksi Terima dispatch saat offline → status berubah lokal, lalu
      tersinkron tanpa duplikasi di server (cek `/docs` → dispatch).
- [ ] Ubah Base URL salah lalu perbaiki → status server kembali online.
- [ ] Hapus data lokal → mulai ulang aplikasi → data seed kembali; login ulang ke server.

## 6. Pemecahan Masalah

| Gejala | Periksa |
|---|---|
| Server posko "Tidak terjangkau" padahal PC hidup | IP benar? HP dan PC di WiFi yang sama? Firewall port 8081? Uvicorn dijalankan dengan `--host 0.0.0.0`? |
| Login gagal "Tidak dapat terhubung" | Uji `http://<IP-PC>:8081/docs` di browser HP; matikan isolasi klien (AP isolation) di router WiFi tamu |
| HP terhubung lalu putus-putus | Router mengganti IP PC (DHCP) — pasang DHCP reservation / IP statis; sinyal WiFi lemah |
| APK ditolak saat update | APK baru ditandatangani keystore berbeda; hapus aplikasi lama (data lokal hilang) atau gunakan keystore yang sama |
| "Server tidak terjangkau dan data ini belum pernah diunduh" | Data belum pernah di-cache; sambungkan ke server sekali untuk mengunduh |
| Aksi dispatch kembali ke status lama setelah online | Server menolak aksi (409) karena admin sudah mengubah status — server menang, ini disengaja |

## 7. Catatan Build APK Terbaru (18 Des 2026)

- File: `dist/The_Forest_Watch-1.0.0.apk` (salinan di Desktop), ukuran
  **66.406.172 byte**.
- SHA-256: `2434aaa83b75b8b199c633ec17142d680fdce0a264f2b34041a538564b98eb25`.
- Berisi: RBAC 3 peran (Admin/Operator/Ranger), halaman Daftar Akun dan
  Kelola Akun (khusus admin), navigasi bawah island mengambang per peran,
  mode gelap, Server posko default port **8081**, serta peta OpenStreetMap
  dengan toggle lapisan **Satelit** (Esri World Imagery, tanpa API key).
- Ditandatangani keystore rilis yang sama (V2, SHA-256 sertifikat
  `dd06c9c8…5e04c88`); pemasangan update tidak menghapus data aplikasi.

## 8. Sebelum Produksi

- Ganti HTTP + `usesCleartextTraffic` dengan HTTPS (reverse proxy/Caddy) dan
  nonaktifkan cleartext di `AndroidManifest.xml`.
- Ganti penyimpanan JSON dengan PostgreSQL + PostGIS, dan tambahkan push
  notification (FCM) bila notifikasi saat aplikasi ditutup dibutuhkan.
- Batasi distribusi APK hanya untuk tim; jangan unggah ke Play Store dalam
  kondisi mode lapangan tanpa validasi PIN server.
