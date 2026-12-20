# Tutorial The Forest Watch — Windows & macOS

**Satu file, dua tutorial lengkap.** Pilih sesuai komputer yang dipakai
sebagai server. HP yang dipakai tetap **Android**; APK tidak bisa dipasang di
iPhone.

```text
[ HP Android ]  --- WiFi yang sama --->  [ Komputer Windows / Mac ]
   aplikasi                                 server The Forest Watch
```

Konsepnya:

1. Satu komputer menjadi **server posko**.
2. APK dibagikan ke HP lewat Google Drive/Telegram (tanpa USB).
3. HP dan komputer harus berada di **WiFi yang sama**.
4. Setelah pernah terhubung, aplikasi tetap bisa dipakai saat server mati
   (**Mode Lapangan/offline**).

**File yang dibutuhkan:**

- Folder proyek `The_Forest_Watch` di komputer server.
- File APK `dist/The_Forest_Watch-1.0.0.apk`.
- HP Android.
- Internet **hanya saat pertama kali** memasang Python dan komponen server.

---

# BAGIAN A — WINDOWS (LENGKAP)

## A1. Pasang Python 3 (sekali saja)

Lewati bila Python 3 sudah pernah dipasang.

1. Buka <https://www.python.org/downloads/>.
2. Klik **Download Python 3.x** untuk Windows.
3. Jalankan file installer yang terunduh.
4. Di halaman pertama installer, **centang**:
   - [x] **Add python.exe to PATH**
5. Klik **Install Now** → tunggu selesai → **Close**.

> Jika muncul **Windows protected your PC**, klik **More info** →
> **Run anyway**. Installer ini resmi dari python.org.

## A2. Izinkan HP Terhubung (sekali saja)

1. Buka folder `The_Forest_Watch`.
2. Dobel-klik **`Izinkan_Firewall_Windows.bat`**.
3. Saat muncul jendela **User Account Control (UAC)**, klik **Yes**.
4. Tunggu sampai muncul tulisan:
   ```text
   BERHASIL: port 8081 diizinkan dan WiFi diset Private.
   ```
5. Tekan **Enter** untuk menutup jendela.

File ini membuka port **8081** dan mengubah WiFi aktif dari *Public* ke
*Private*. Lakukan hanya di WiFi rumah/posko yang tepercaya.

> Tidak menemukan file? Pastikan folder proyek lengkap dan file
> `Izinkan_Firewall_Windows.bat` ada di folder utama `The_Forest_Watch`.

## A3. Nyalakan Server

1. Masih di folder `The_Forest_Watch`, dobel-klik
   **`Mulai_Server_Windows.bat`**.
2. Bila Windows Firewall bertanya, centang **Private networks** →
   **Allow access**.
3. Tunggu. Kali pertama bisa 1–5 menit (memasang komponen server).
4. Bila berhasil, akan muncul kotak:
   ```text
   ============================================================
     THE FOREST WATCH - SERVER POSKO AKTIF
   ============================================================
   Alamat server untuk HP (ketik di aplikasi):
       http://192.168.18.6:8081
   ...
   ```
5. **Catat alamat `http://...:8081` tersebut.**
6. **Jangan tutup jendela server** selama HP memakai server.

> Alamat bisa berbeda di setiap komputer/WiFi. Selalu pakai alamat yang
> tercetak di jendela server, bukan contoh di atas.

## A4. Pasang APK di HP Android

1. Di komputer, buka folder:
   ```text
   The_Forest_Watch\dist
   ```
   File yang dipakai: **`The_Forest_Watch-1.0.0.apk`**.
2. Unggah file itu ke **Google Drive** atau kirim ke diri sendiri lewat
   **Telegram**.
3. Di HP, unduh lalu buka file APK tersebut.
4. Bila diminta izin **Install unknown apps / Instal aplikasi tidak dikenal**,
   izinkan untuk aplikasi Files/Chrome/Telegram yang dipakai.
5. Ketuk **Instal** → **Buka**.
6. Bila Play Protect muncul, pilih **Instal saja**.

## A5. Hubungkan Aplikasi ke Server

1. Pastikan HP terhubung ke **WiFi yang sama** dengan komputer.
2. Di HP, buka browser dan tes alamat ini (ganti dengan alamat dari jendela
   server):
   ```text
   http://192.168.18.6:8081/api/v1/health
   ```
   Yang benar akan menampilkan teks JSON berisi `"status":"ok"`.
   - Jangan tes pakai `/docs` dulu; halaman itu memuat tampilan dari internet
     sehingga bisa terlihat lama walaupun server sudah tersambung.
3. Buka aplikasi **The Forest Watch**.
4. Di halaman login, ketuk **Atur** pada kartu **Server posko**.
5. Isi alamat **tanpa** `/docs`, misalnya:
   ```text
   http://192.168.18.6:8081
   ```
6. Ketuk **Simpan**.
7. Login dengan akun (ID berupa nama biasa, tidak peka huruf besar/kecil):
   - Admin: **`Admin`** / PIN **`123456`**
   - Operator: **`Anton Setia`** / PIN **`321123`**
   - Ranger: **`Andi Putra`** / PIN **`456654`**
   - Dummy: **`operator001`** / PIN **`321321`**, **`ranger001`** / PIN **`456456`**
8. Bila berhasil, data hotspot/sensor/dispatch akan tersimpan di HP.

## A6. Menghentikan dan Menyalakan Lagi

- **Menghentikan server:** tekan **Ctrl+C** di jendela server, atau tutup
  jendelanya.
- **Menyalakan lagi:** dobel-klik **`Mulai_Server_Windows.bat`**.
- Bila alamat server berubah, ubah **Server posko** di aplikasi.
- Jangan biarkan komputer **sleep** saat server dipakai. Atur
  **Settings → System → Power** agar komputer tetap menyala.

## A7. Jika Ada Masalah (Windows)

| Masalah | Solusi |
|---|---|
| Double-click `.bat` tidak terjadi apa-apa | Klik kanan file → **Run as administrator**, atau buka **PowerShell** di folder proyek lalu jalankan `.\Mulai_Server_Windows.bat`. |
| Muncul **Python 3 belum terpasang** | Install Python dari python.org, centang **Add python.exe to PATH**, lalu jalankan lagi peluncur. |
| HP tidak bisa membuka alamat server | Jalankan **`Izinkan_Firewall_Windows.bat`** → **Yes**. Pastikan HP di WiFi yang sama dan data seluler/VPN dimatikan. |
| Alamat server berubah setelah restart | Lihat alamat baru di jendela server, lalu ubah di aplikasi lewat **Atur** / **Pengaturan → Base URL API**. |
| Muncul **Port 8081 sedang dipakai** | Server mungkin sudah berjalan di jendela lain. Pakai alamat yang tertulis, atau tutup jendela/aplikasi lain yang memakai port 8081. |
| Login gagal **“ID lencana atau PIN salah”** | Periksa ejaan ID dan PIN. Gunakan akun contoh di atas. |
| Login gagal **“Tidak dapat terhubung ke server”** | Ulangi tes `/api/v1/health` di browser HP. Jika gagal: jalankan firewall bat, pastikan satu WiFi, matikan VPN/data seluler. |
| Halaman `/docs` lama terbuka | Itu normal bila HP tidak punya internet; gunakan `/api/v1/health` untuk tes. |
| HP dan komputer tidak saling melihat | Pastikan bukan WiFi tamu/guest dan router tidak mengaktifkan **AP Isolation/Client Isolation**. Coba WiFi utama. |

---

# BAGIAN B — macOS (LENGKAP)

> macOS hanya menjalankan **server**. Aplikasinya tetap dipasang di HP Android.

## B1. Pasang Python 3 (sekali saja)

Lewati bila Python 3 sudah pernah dipasang.

1. Buka <https://www.python.org/downloads/>.
2. Klik **Download Python 3.x** untuk macOS.
3. Buka file `.pkg` yang terunduh (biasanya di folder **Downloads**).
4. Klik **Continue** → **Install** → masukkan password Mac bila diminta.
5. Tunggu sampai **Installation was successful** → **Close**.

## B2. Nyalakan Server

1. Buka folder `The_Forest_Watch` di **Finder**.
2. Dobel-klik **`Mulai_Server_Mac.command`**.
3. Jika macOS menolak membuka karena “unidentified developer”:
   - **Klik kanan** file → **Open** → **Open**.
   - Atau buka **Terminal**, ketik `bash ` (pakai spasi), lalu **tarik file**
     `Mulai_Server_Mac.command` ke jendela Terminal dan tekan **Enter**.
4. Jika muncul pop-up firewall:
   > “Do you want the application python3 to accept incoming network
   > connections?”
   Klik **Allow**.
5. Tunggu. Kali pertama bisa 1–5 menit (memasang komponen server).
6. Bila berhasil, Terminal menampilkan:
   ```text
   ============================================================
     THE FOREST WATCH - SERVER POSKO AKTIF
   ============================================================
   Alamat server untuk HP (ketik di aplikasi):
       http://192.168.18.6:8081
   ...
   ```
7. **Catat alamat `http://...:8081` tersebut.**
8. **Jangan tutup jendela Terminal** selama HP memakai server.

### Jika pop-up firewall tidak muncul

1. Buka **System Settings** → **Network** → **Firewall**.
2. Klik **Options**.
3. Cari **Python** (atau `python3`) dan set menjadi **Allow incoming
   connections**.
4. Jika tidak ada, klik **+**, lalu pilih Python di
   `/usr/local/bin` atau di folder **Python** pada Applications.
5. Klik **OK**.

> Jangan menutup laptop Mac saat server dipakai — Mac akan sleep dan server
> berhenti. Atur **System Settings → Battery/Energy Saver** agar Mac tidak
> tidur otomatis, atau biarkan layar terbuka selama demo.

## B3. Pasang APK di HP Android

1. Di Mac, buka folder:
   ```text
   The_Forest_Watch/dist
   ```
   File yang dipakai: **`The_Forest_Watch-1.0.0.apk`**.
2. Unggah file ke **Google Drive** atau kirim lewat **Telegram**.
   (AirDrop tidak bisa mengirim APK ke Android.)
3. Di HP, unduh lalu buka file APK.
4. Izinkan **Install unknown apps / Instal aplikasi tidak dikenal** untuk
   aplikasi Files/Chrome/Telegram.
5. Ketuk **Instal** → **Buka**.
6. Bila Play Protect muncul, pilih **Instal saja**.

## B4. Hubungkan Aplikasi ke Server

1. Pastikan HP terhubung ke **WiFi yang sama** dengan Mac.
2. Di browser HP, buka (ganti dengan alamat dari Terminal):
   ```text
   http://192.168.18.6:8081/api/v1/health
   ```
   Harus muncul JSON berisi `"status":"ok"`.
   - Untuk tes koneksi, jangan gunakan `/docs` dulu karena halaman itu memuat
     Swagger dari internet.
3. Buka aplikasi **The Forest Watch**.
4. Di halaman login, ketuk **Atur** pada kartu **Server posko**.
5. Isi alamat tanpa `/docs`:
   ```text
   http://192.168.18.6:8081
   ```
6. Ketuk **Simpan**.
7. Login (ID berupa nama biasa, tidak peka huruf besar/kecil):
   - Admin: **`Admin`** / PIN **`123456`**
   - Operator: **`Anton Setia`** / PIN **`321123`**
   - Ranger: **`Andi Putra`** / PIN **`456654`**
   - Dummy: **`operator001`** / PIN **`321321`**, **`ranger001`** / PIN **`456456`**
8. Setelah berhasil, data tersimpan di HP dan siap dipakai offline.

## B5. Menghentikan dan Menyalakan Lagi

- **Menghentikan:** tekan **Ctrl+C** di Terminal, atau tutup jendela Terminal.
- **Menyalakan lagi:** dobel-klik **`Mulai_Server_Mac.command`**.
- Jika alamat berubah, ubah **Server posko** di aplikasi.
- Pastikan Mac tidak sleep dan tetap terhubung ke WiFi.

## B6. Jika Ada Masalah (macOS)

| Masalah | Solusi |
|---|---|
| File `.command` tidak bisa dibuka | Klik kanan → **Open** → **Open**. Bila tetap gagal, buka Terminal, ketik `bash ` lalu tarik file ke Terminal dan Enter. |
| Muncul **Permission denied** | Buka Terminal di folder proyek dan jalankan `chmod +x Mulai_Server_Mac.command`, lalu coba lagi. |
| Muncul **Python 3 belum terpasang** | Install Python dari python.org, lalu dobel-klik file Mac lagi. |
| HP tidak bisa membuka alamat server | Cek pop-up firewall → **Allow**; buka **System Settings → Network → Firewall → Options** dan izinkan Python. Pastikan HP dan Mac di WiFi yang sama, matikan VPN/data seluler. |
| Alamat server berubah | Lihat alamat baru di Terminal, ubah **Server posko** di aplikasi. |
| Mac sleep dan server berhenti | Buka kembali file peluncur. Atur Mac agar tidak sleep selama demo. |
| Login gagal **“ID lencana atau PIN salah”** | Periksa ID/PIN. Gunakan akun contoh di atas. |
| Login gagal **“Tidak dapat terhubung ke server”** | Tes `/api/v1/health` di browser HP. Jika gagal: cek firewall Mac, WiFi, dan pastikan Terminal server masih terbuka. |
| Halaman `/docs` lama terbuka | Normal bila HP tidak punya internet; gunakan `/api/v1/health`. |
| HP tidak menemukan server meski satu WiFi | Pastikan bukan WiFi tamu/guest dan router tidak memakai **AP Isolation**. Coba WiFi utama. |

---

# Setelah Terhubung — Yang Perlu Diketahui

- **Mode Lapangan:** bila WiFi/server mati, aplikasi tetap bisa dibuka dengan
  data terakhir. Laporan dan aksi dispatch disimpan lalu dikirim otomatis saat
  server menyala lagi.
- **Banyak HP:** semua HP bisa memakai alamat server yang sama. Setiap orang
  login dengan akun masing-masing.
- **Jangan tutup server:** jendela peluncur harus tetap terbuka. Menutupnya
  membuat HP masuk Mode Lapangan.
- **Backup data server:** salin folder `forest-backend/data` dan
  `forest-backend/uploads` secara berkala saat server berhenti.
- **Keamanan:** APK ini untuk **tim kecil/privat**. Jangan bagikan tautan APK
  atau membuka port server ke internet publik.
- **iPhone:** tidak bisa memasang APK. Diperlukan build Xcode terpisah.
- **Panduan teknis:** [`APK_RELEASE.md`](APK_RELEASE.md) dan
  [`HYBRID_MODE.md`](HYBRID_MODE.md).
