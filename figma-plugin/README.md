# The Forest Watch — Figma UI Generator (v4 · Clean · Peran & Akun)

Plugin pengembangan Figma yang menggambar ulang **19 layar The Forest Watch** sebagai layer native yang bisa diedit (frame, text, ellipse, vector) — dua versi **Light** dan **Dark**, plus satu halaman **Design System**.

v4 melanjutkan bahasa desain Clean v3 dengan layar untuk 3 peran (Admin, Operator, Ranger):

- **Login** kini memiliki tautan "Belum punya akun? Daftar".
- **Daftar Akun** (14–15): dua varian state — Ranger dan Operator. Pemilih peran, data akun, PIN, dan info persetujuan admin.
- **Kelola Akun** (16): ringkasan status, kartu pendaftar `pending` (pilih peran, Setujui/Tolak), daftar akun aktif dengan badge peran.
- **Aksi Akun** (17): bottom sheet admin — Ubah peran, Reset PIN, Nonaktifkan akun.
- **Dispatch Pusdalops** (18): tampilan operator — melihat semua tugas, Batalkan, FAB "Buat tugas", floating island nav 3 tab.
- **Profil Admin** (19): badge Admin • Superuser, ringkasan akun, menu Kelola Akun dengan badge jumlah pending.
- **Badge peran**: Admin = aksen penuh, Operator = info, Ranger = aksen lembut. Chip pilihan memakai aksen saat aktif dan netral saat tidak.
- **Nav floating island per peran**: pil `Nav Island` menggantung 20 px dari tepi kiri/kanan/bawah (350×60), tanpa bar full-width; Ranger 4 tab (Beranda, Lapor, Tugas, Profil); Operator & Admin 3 tab (Beranda, Tugas, Profil). Tab aktif diberi pil lembut di belakang ikon + label.

Prinsip Clean tetap sama:

- Hierarki dibangun dari **tipografi** (ukuran, berat, tracking yang menyesuaikan ukuran teks), bukan dari kotak berlapis atau bayangan.
- **Ruang kosong lapang**: margin 20 px, jarak antarseksi 24–32 px, daftar tanpa kartu berlebih.
- **Satu warna aksen** (hijau hutan) untuk aksi utama, pilihan aktif, dan status aktif; warna semantik (kritis/waspada/info) hanya muncul pada badge, banner, dan grafik.
- **Pemisah hairline** dan kartu `surface` tanpa bayangan; bayangan hanya pada frame layar (light mode) dan elemen mengambang.
- Tanpa kostum perangkat: tidak ada status bar palsu, Dynamic Island, atau home indicator.
- Header memakai ilustrasi **vector minimal** (matahari, dua bukit, beberapa pinus) yang tenang — hanya bidang warna (fill), tanpa garis outline/outline hitam.
- **Ilustrasi tidak menutupi teks**: pada header berjudul, pinus hanya di zona kanan (header login & profil tetap simetris karena teksnya di area aman); pada header ringkas matahari digeser ke kiri dari aksi kanan agar judul, subjudul, dan tombol teks (mis. "Tandai dibaca") tetap bersih dan terbaca.
- **Navigasi bawah floating island**: frame `Nav Island` 350×60 di (20, 764) — margin 20 px kiri/kanan/bawah, radius 30, fill `T.surface`, stroke hairline `T.sep`, bayangan hanya di mode terang. Tab aktif memakai `Nav Active Pill` (`T.brandSoft`, inset 5 px, radius 24) di belakang ikon + label; tab tidak aktif hanya ikon + label `T.navInactive`. Tiap item berada dalam frame `NavItem` sendiri; ikon dipusatkan berdasarkan lebar aslinya dan label dipusatkan pada sumbu yang sama.
- Sistem label: label field (12.5 semibold, warna teks) dan label grup (11 semibold, kapital, tracking +6%). Kartu konten seragam radius 16, margin 20.

## Konsep yang dipakai

- **emil-design-eng** — restraint, detail yang tidak terlihat, konsistensi, feedback (state tombol/tab ditata jelas), kontras dan keterbacaan.
- **apple-design** — clarity, familiarity, craft, hierarchy, simplicity (bukan minimalism), reduced motion.

## Menjalankan di Figma Desktop

1. Buka file Figma yang ingin diisi desain.
2. Hapus halaman lama hasil plugin sebelumnya bila ada (mis. `The Forest Watch — Clean Light` versi v3, `...Dark`, `Design System — Clean`).
3. **Plugins → Development → The Forest Watch UI Generator**.
   - Belum terdaftar? **Plugins → Development → Import plugin from manifest…** → pilih `figma-plugin/manifest.json`.
4. Tunggu ±4 detik. Plugin membuat tiga halaman baru:
   - `The Forest Watch — Clean Light` — cover + 19 layar 390×844
   - `The Forest Watch — Clean Dark` — cover + 19 layar 390×844
   - `Design System — Clean` — panel Light & Dark (warna, tipografi, komponen termasuk badge peran, prinsip)

Menjalankan ulang plugin akan membuat halaman baru dengan nama yang sama; hapus halaman lama sebelum menjalankan lagi.

## Daftar layar

| # | Layar | Catatan |
|---|-------|---------|
| 01 | Login | Hero vector + logo, input lencana/PIN, kartu server posko, tombol offline, tautan **Daftar** |
| 02 | Beranda | Banner offline, ringkasan 2×2, tab filter garis bawah, daftar hotspot |
| 03 | Detail Hotspot | Banner risiko, peta, grid info, kartu prediksi, aksi |
| 04–06 | Lapor Ground-Check 1/3–3/3 | Langkah bernomor, pill pilihan, area foto, watermark, ringkasan |
| 07 | Riwayat Laporan | Ringkasan, daftar laporan dengan status sinkron (subpage, tanpa navbar) |
| 08 | Tugas Dispatch | Tab Aktif/Selesai, kartu tugas dengan aksi (ranger) |
| 09 | Sensor IoT | Filter status, grafik batang, daftar sensor |
| 10 | Prediksi Sebaran | Peta cincin sebaran, info angin/kelembapan, tab waktu, legenda |
| 11 | Profil | Avatar, badge regu, statistik, daftar pengaturan |
| 12 | Pengaturan | Kartu server, alamat server, toggle notifikasi, data lokal |
| 13 | Notifikasi | Daftar peringatan berwarna lembut dengan status belum dibaca |
| 14 | Daftar (Ranger) | Role Ranger aktif: pilih peran, ID lencana, nama, regu, posko, PIN, info persetujuan admin |
| 15 | Daftar (Operator) | Role Operator aktif: data contoh operator Pusdalops |
| 16 | Kelola Akun (Admin) | Ringkasan status, 2 kartu pending dengan pilih peran + Setujui/Tolak, daftar akun aktif, tautan Buat akun |
| 17 | Aksi Akun (Admin) | Overlay scrim + bottom sheet: Ubah peran, Reset PIN, Nonaktifkan akun |
| 18 | Dispatch Pusdalops (Operator) | Hero operator, tab Aktif/Selesai/Semua, kartu tugas semua ranger + Batalkan, FAB Buat tugas, bottom nav 3 tab |
| 19 | Profil Admin | Avatar, badge Superuser, ringkasan 6 akun / 2 menunggu / 3 aktif, menu Kelola Akun dengan badge, bottom nav 3 tab |

## Catatan interaksi untuk implementasi (emil-design-eng)

- **Umpan balik tekan**: tombol dan chip memakai `scale(0.97)` selama 100–160 ms dengan ease-out; aksi yang dipicu keyboard (mis. submit form) tidak beranimasi.
- **Bottom sheet Aksi Akun**: masuk dari bawah ±300 ms dengan `cubic-bezier(0.32, 0.72, 0, 1)`, tutup lebih cepat ±200 ms; scrim memudar; bisa ditutup lewat tarik, ketuk scrim, atau tombol Tutup; hormati `prefers-reduced-motion`.
- **State tanpa layout shift**: memilih peran di kartu pending atau chip di form hanya mengubah warna/border; ukuran tidak berubah.
- **Feedback aksi**: Setujui/Tolak/Reset PIN menampilkan state memproses singkat, lalu SnackBar; error tampil inline di kartu, bukan dialog tambahan.

## Palet

**Light** — background `#F7F8F5`, surface `#FFFFFF`, teks `#141A16`, sekunder `#5E6A61`, garis `#E4E8E2`, aksen `#1C6B3C`, aksen lembut `#E8F2EB`, kritis `#A3221B` / `#FBEAE8`, waspada `#8A5A00` / `#FCF3E2`, info `#1F5FA8` / `#EAF1FA`.

**Dark** — background `#0D1110`, surface `#151B17`, teks `#F3F6F3`, sekunder `#A3AEA6`, garis `#242E28`, aksen `#8BE0A8`, tombol utama `#8BE0A8` dengan teks `#0B1F13`, kritis `#F2A09A` / `#2A1512`, waspada `#EAC46B` / `#2A2110`, info `#8CB8F0` / `#132030`.

## Tipografi

Font Inter (fallback Roboto). Tracking mengikuti ukuran:

| Peran | Ukuran | Berat | Tracking |
|-------|--------|-------|----------|
| Display | 28–30 | Bold | −3% |
| Judul layar | 26 | Bold | −2% |
| Judul bagian | 16–22 | Semibold | −1% s/d −2% |
| Body | 13–14 | Regular/Medium | 0 |
| Label kecil | 11 | Semibold | +6% (huruf kapital) |

## File

- `manifest.json` — manifest plugin pengembangan (nama: **The Forest Watch UI Generator**).
- `code.js` — seluruh kode generator (satu file, tanpa dependensi).
- `README.md` — dokumen ini.

## Verifikasi

- `node --check code.js` → sintaks valid.
- Simulasi mock Figma API → `Selesai: 38 layar (Clean Light & Dark) + Design System dibuat.`
  - `The Forest Watch — Clean Light`: 39 children / 1181 nodes (cover + 19 layar + 19 label)
  - `The Forest Watch — Clean Dark`: 39 children / 1181 nodes
  - `Design System — Clean`: 1 frame / 198 nodes
- Pemindaian overflow teks → `ISSUES 0`.
- Jalankan di Figma Desktop untuk hasil visual final; laporkan bila ada jarak/teks yang perlu dirapikan.
