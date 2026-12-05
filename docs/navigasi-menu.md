# Peta Navigasi Menu, Bottom Bar & Struktur Layar Mobile SERVIO

> **Referensi Terkait:** [design.md](./design.md) · [docs/customer/](./customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md) · [docs/worker/](./worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md) · [docs/kebutuhan/](./kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md)  
> **Pola Desain:** Kombinasi **Gojek** (Grid Kategori Besar & Super-Home) + **Shopee** (Top Header `Search / Keranjang / Chat`, Tab `Notif`, & Halaman `Akun / Profil` sebagai Pusat Personal) + **Telegram** (Floating Liquid-Glass Capsule Bottom Bar).  
> **Status:** Spesifikasi Arsitektur Informasi Final (belum ada implementasi kode; tidak mengubah `servio_web_13`).

---

## 1. Navigasi Role **CUSTOMER (Pelanggan)**

### 1.1 Top Header Bar Customer (Ala Shopee)
Tampil di bagian atas layar utama (`Beranda` dan halaman Katalog), menjaga **Keranjang** dan **Chat** selalu 1-tap di kanan atas tanpa memakan slot Bottom Bar:

```text
┌──────────────────────────────────────────────────────────┐
│ [ 🔍 Cari servis AC, sparepart...  📷 ]    [🛒 2] [💬 3] │
│ 📍 Jakarta Selatan (GPS Aktif) ▾                         │
└──────────────────────────────────────────────────────────┘
```

| Elemen | Fungsi & Aksi | Tujuan / Sumber Web |
| :--- | :--- | :--- |
| **`🔍 Search Bar`** | Ketik kata kunci untuk mencari jasa, produk/sparepart, atau bengkel/toko | `/search`, `/services`, `/products` |
| **Ikon `📷` di dalam Search Bar** | Langsung buka kamera/galeri untuk diagnosa keluhan via AI | `/smart-discovery` |
| **`🛒 Keranjang` (Badge Merah)** | Menampilkan jumlah item keranjang aktif (`servio_customer_cart_v1`) → masuk ke Keranjang & Multi-Merchant Checkout | `/cart` → `/checkout/products` |
| **`💬 Chat` (Badge Merah)** | Menampilkan jumlah pesan belum dibaca → masuk ke Inbox & Ruang Chat Realtime (Teknisi, Provider, Merchant, CS) | `/chat` (Reverb `:8089`) |
| **`📍 Lokasi Aktif`** | Tap membuka **Location Picker Bottom Sheet** (Deteksi GPS cepat, pilih Buku Alamat, atau tambah alamat Emsifa) | `LocationPickerModal` |

---

### 1.2 Telegram Floating Bottom Bar Customer (5 Tab)

```text
[ Beranda ]   [ ✨ Tanya AI ]   [ Pesanan (1) ]   [ Notif (3) ]   [ Akun ]
```

| Urutan | Label Tab | Ikon Phosphor (`Regular` → `Fill/Duotone`) | Badge Merah | Fungsi Utama |
| :-: | :--- | :--- | :---: | :--- |
| **1** | **`Beranda`** | `house` | — | Super-Home ala Gojek (Wallet bar, **Grid 6 Kategori Besar**, Live Order banner, Feed Katalog 2-kolom ala Shopee) |
| **2** | **`Tanya AI`** | `sparkle` | — | Diagnosa keluhan multimodal (teks, foto, video) + rekomendasi jasa & sparepart langsung dari katalog |
| **3** | **`Pesanan`** | `receipt` | Jumlah order aktif / butuh respon | Hub seluruh transaksi **Order Jasa (`05B`)** & **Order Barang (`05A`)**, tracking live, persetujuan harga, bayar, & ulasan |
| **4** | **`Notif`** | `bell` | Jumlah notif belum dibaca | Pusat notifikasi terkategori (Update Pesanan, Diagnosa/Tagihan, Garansi & S-Pay, Pengingat Maintenance & Promo) |
| **5** | **`Akun`** | `userCircle` | Dot jika ada aksi akun | Pusat Personal ala Shopee (*Pesanan Saya*, S-Pay, Koin, Garansi, Maintenance, Logbook, Alamat, Keamanan, Tema, Bantuan) |

---

### 1.3 Rincian Konten & Fitur Setiap Tab Customer

#### Tab 1 — `Beranda` (Kombinasi Gojek + Shopee)
1. **Top Header Shopee:** Search Bar (`+ 📷`), `🛒 Keranjang`, `💬 Chat`, Bar Lokasi GPS.
2. **Wallet & Loyalty Strip (ala GoPay Bar):**
   - Saldo **S-Pay Refund** (`Rp`, tombol sembunyikan saldo, tap ke `/spay`).
   - Saldo **Servio Koin & Tier Loyalty** (tap ke `/loyalty`).
3. **Grid Kategori Besar Servio (2x4 Icon-Cards ala Gojek):**
   - 6 Kategori Besar (`DEFAULT_SERVICE_DOMAINS` dari web):
     1. `Repair & Teknis` (`repair`)
     2. `Rumah & Bangunan` (`home`)
     3. `Cleaning & Sanitasi` (`cleaning`)
     4. `Maintenance Berkala` (`maintenance`)
     5. `Lingkungan & Hama` (`environment`)
     6. `Otomotif` (`automotive`)
   - 2 Slot Pelengkap:
     7. `Sparepart & Produk` (langsung ke Katalog Produk `/products`)
     8. `Semua Kategori` (pohon kategori lengkap `/categories`)
   - *Alur Interaksi:* Ketuk salah satu kategori besar → membuka halaman **Katalog & Filter** dengan kategori tersebut sudah terpilih otomatis (menampilkan subkategori pills, search, filter jarak maks 80km, harga, rating, serta kartu Jasa/Produk/Storefront).
4. **Live Active Order Banner:** Muncul otomatis jika ada order jasa/barang berjalan (status ringkas, mis. *"Teknisi sedang OTW"* atau *"Paket sedang dikirim"* + 1-tap ke Live Tracking / Detail Order).
5. **Feed Rekomendasi (ala Shopee 2-Kolom):**
   - Tab switch: `Jasa Terdekat` | `Sparepart Asli` | `Mitra Pilihan`.
   - Grid kartu `ServiceCard` & `ProductCard` (menampilkan jarak km, rating terverifikasi, badge garansi, harga, serta tombol `+ Keranjang` atau `Detail`), plus tombol `"Lihat Semua >"`.

#### Tab 2 — `Tanya AI` (`/smart-discovery`)
- **Guest Guard:** Jika user masih mode Tamu (*Opsi B*), tampil pratinjau manfaat Diagnosa AI + tombol cepat `"Masuk / Daftar Pelanggan untuk Mulai Diagnosa"`.
- **Untuk Customer Terautentikasi:**
  - Input pesan teks + 4 chip gejala cepat.
  - Upload **Foto** (kompresi maks 1280px JPEG) & **Video pendek** (maks 60MB, ekstrak 2–4 keyframe; batas total 8 lampiran/giliran).
  - Kartu Respon Terstruktur: Kategori perangkat, badge urgensi (`Tinggi / Sedang / Rutin`), ringkasan analisa, dugaan penyebab, langkah solusi, **peringatan keselamatan K3**, tombol *quick replies* klarifikasi, **Rekomendasi Jasa & Sparepart resmi** (1-tap menuju Detail Jasa/Booking atau Detail Produk), tombol feedback `Membantu / Kurang Tepat`, serta tombol `"Konsultasi Baru"`.

#### Tab 3 — `Pesanan` (`/orders`)
- **Header:** Judul `"Pesanan Saya"` + shortcut kanan atas **`Garansi & Klaim`** (`/warranties`).
- **Switch Domain:** **`Pesanan Jasa`** | **`Pesanan Barang`**.
- **Status Tabs Jasa (`05B`):** `Belum Bayar` | `Menunggu Jadwal` | `Berlangsung` | `Selesai` | `Batal` | `Ulasan`.
- **Status Tabs Barang (`05A`):** `Belum Bayar` | `Diproses` | `Dikirim` | `Tiba` | `Selesai` | `Batal` | `Ulasan`.
- **Fitur di Dalam Detail Pesanan:**
  - *Jasa:* Timeline 14 tahap, Live Tracking Peta Teknisi (`/tracking/service/[id]`), **Review Diagnosa & Pilih Sumber Sparepart** (`PROVIDER` / `MERCHANT` / `CUSTOMER`), Bayar QRIS/VA, Konfirmasi Pekerjaan Selesai, Bukti Before–After, & Beri Ulasan (`Service`, `Provider`, `Worker`).
  - *Barang:* Countdown bayar 6 jam, Pembatalan sesuai status, Resi & Tracking Pengiriman (`/tracking/shipment/[id]`), Foto POD, Konfirmasi Terima Barang, Kwitansi resmi, Ajukan Retur / Klaim Garansi, & Beri Ulasan (`Product`, `Merchant`).

#### Tab 4 — `Notif` (Pusat Notifikasi Terkategori ala Shopee)
- **Header:** Judul `"Notifikasi"` + tombol `"Tandai Semua Dibaca"` (`notificationsApi.markAllAsRead()`).
- **Filter Pill Atas:** `Semua` | `Update Pesanan` | `Garansi & S-Pay` | `Perawatan & Promo`.
- **Konten & Deep-Link per Notifikasi:**
  - **Update Pesanan:** Teknisi menerima tugas, OTW, tiba di lokasi, **rincian diagnosa butuh persetujuan Customer**, tagihan pelunasan terbit, paket dikirim/tiba → tap langsung membuka Detail Order terkait.
  - **Garansi & S-Pay:** Respon klaim garansi/retur, peringatan SLA 72 jam, refund masuk ke S-Pay, pencairan ke rekening berhasil → tap langsung ke `/warranties/[id]` atau `/spay`.
  - **Perawatan & Promo:** Pengingat **Maintenance Berkala** aset jatuh tempo (*"AC Daikin waktunya servis rutin"* → tap ke `/bookings/new` atau `/maintenance`), informasi Servio Koin akan kedaluwarsa & voucher promo (`/loyalty`).

#### Tab 5 — `Akun` (Pusat Personal Ala Shopee "Saya")
- **Header Profil:** Avatar, Nama, Status Verifikasi (`Akun Terverifikasi` / `Lengkapi NIK`), Badge Tier Loyalty (`Bronze/Silver/Gold/Platinum`), tombol cepat **`🌙/☀️ Ganti Tema`**, **`⚙️ Keamanan`**, serta `🛒` & `💬`.
- **Blok 1 — `Pesanan Saya` (Shortcut Status ala Shopee):**
  - `"Lihat Semua Pesanan >"` (`/orders`)
  - 5 ikon status berangka: `Belum Bayar` | `Diproses` | `Berlangsung/Dikirim` | `Beri Nilai` | `Garansi & Retur`.
- **Blok 2 — `Dompet & Perlindungan`:**
  - **Dompet Refund S-Pay** (`/spay` — saldo refund, mutasi, tambah rekening bank, cairkan dana `>= Rp 20.000`)
  - **Servio Koin & Voucher** (`/loyalty` — poin, progress tier, klaim kode promo, salin voucher)
  - **Pusat Garansi, Retur & Komplain Mediasi** (`/warranties`, `/returns/new`, `/complaints/[id]`)
  - **Perawatan Berkala (Aset Saya)** (`/maintenance` — daftar aset, snooze 7/14 hari, panggil teknisi).
- **Blok 3 — `Aktivitas & Pengaturan Akun`:**
  - **Buku Logbook Servis Digital** (`/history`)
  - **Favorit & Pesan Ulang Instan** (`/favorites`)
  - **Rekomendasi Cerdas** (`/recommendations`)
  - **Buku Alamat Saya** (`/profile` — CRUD alamat lengkap Emsifa + Pin GPS)
  - **Keamanan & Sesi Perangkat** (`/security` — ubah password, kelola sesi aktif, cabut akses perangkat lain)
  - **Pusat Bantuan 24/7, Cara Kerja & FAQ** (`/support`, `/how-it-works`, `/faq`, `/contact`)
  - **Tombol Keluar Akun** (dan bila masih Guest: CTA `"Masuk / Daftar Pelanggan"`).

---

## 2. Navigasi Role **WORKER / TEKNISI LAPANGAN**

### 2.1 Top Header Bar Worker (Kontras Tinggi untuk Lapangan)
```text
┌──────────────────────────────────────────────────────────┐
│ [Avatar] Ahmad Teknisi         [● Siap Bertugas]   [🔔 2] │
│          PT Servio Mandiri Teknik · WRK-001              │
└──────────────────────────────────────────────────────────┘
```
- **Toggle `Siap Bertugas (Online)` ↔ `Sedang Istirahat`:** 1-tap ubah kesiapan kerja harian.
- **Ikon `🔔 Notif`:** Membuka daftar notifikasi tugas baru masuk, pelanggan menyetujui/menolak biaya diagnosa, dan status pelunasan terverifikasi.

---

### 2.2 Telegram Floating Bottom Bar Worker (4 Tab — Sama Persis Proporsi Screenshot Telegram)

```text
[ Dashboard ]    [ Pekerjaan (3) ]    [ Chat (1) ]    [ Profil ]
```

| Urutan | Label Tab | Ikon Phosphor (`Regular` → `Fill/Duotone`) | Badge Merah | Fungsi Utama |
| :-: | :--- | :--- | :---: | :--- |
| **1** | **`Dashboard`** | `house` | — | Ringkasan harian: 4 KPI, **Hero Tugas Aktif**, Antrean Hari Ini, Checklist APD K3, & Shortcut Panduan SOP |
| **2** | **`Pekerjaan`** | `wrench` | Jumlah `Tugas Masuk` / `Hari Ini` | Workspace 6 tab **Order Jasa `05B`** + **Pekerjaan Garansi Rework (`Rp0`)** + layar eksekusi lapangan |
| **3** | **`Chat`** | `chatCircleText` | Jumlah pesan belum dibaca | Chat Realtime dengan **Pelanggan** & **Provider Naungan**, foto kamera langsung, & kartu konteks tugas |
| **4** | **`Profil`** | `userCircle` | — | Shopee Hub Teknisi: Foto, Ketersediaan, Kompetensi, Pelacakan GPS, **Buku Saku Panduan SOP**, Tema, & Keamanan |

---

### 2.3 Rincian Konten & Fitur Setiap Tab Worker

#### Tab 1 — `Dashboard` (`/worker/dashboard`)
- **4 Kartu KPI Real-Time:** `Sedang Berlangsung` | `Tugas Hari Ini` | `Terjadwal Mendatang` | `Selesai Bulan Ini` (rincian Servis vs Diagnosa).
- **Hero Card "Tugas Aktif Sekarang":**
  - Prioritas otomatis ke tugas paling mendesak; menampilkan `#orderNumber`, jadwal, layanan, keluhan, nama & telepon pelanggan (tombol 1-tap `Telepon`, `WhatsApp`, `Buka Peta`), dan alamat lengkap.
  - **Satu Tombol Aksi Dominan (Solid Fill Kontras Tinggi):** `Terima Penugasan` → `Mulai Perjalanan (OTW)` → `Saya Sudah Tiba` → `Buka Lembar Kerja & SOP`.
- **Antrean Tugas Hari Ini** + **Checklist Kesiapan APD & Alat K3 (6 item)** + **Kartu Shortcut `Buku Saku Panduan SOP (8 Langkah)`**.

#### Tab 2 — `Pekerjaan` (`/worker/jobs`)
- **Search Bar:** Cari nomor order, nama pelanggan, keluhan, kecamatan/kota, atau nomor klaim garansi.
- **6 Tab Status:** `Tugas Masuk` | `Hari Ini` | `Terjadwal` | `Berlangsung` | `Selesai` | `Batal & Ditolak`.
- **Kartu Pekerjaan:** Memuat kartu **Garansi Rework (`GARANSI RESMI Rp0`)** dan kartu **Order Jasa `05B`** lengkap dengan foto keluhan dari pelanggan, chat shortcut, dan tombol aksi cepat.
- **Layar Detail Pekerjaan (`/worker/jobs/[jobId]` — Bottom Bar disembunyikan):**
  - Alur 13 tahap eksekusi `05B`: Terima/Tolak tugas (modal alasan) → OTW → Tiba → **Form Diagnosis & Rincian Biaya** (temuan, foto kerusakan, daftar jasa, daftar sparepart `Bengkel` / `Toko SERVIO` / `Milik Pelanggan`, pilih persetujuan *Di Lokasi* vs *Kirim ke HP Pelanggan*) → Catat Persetujuan Tatap Muka → Mulai Pengerjaan → **Form Selesai Kerja** (wajib min 1 foto `BEFORE` & 1 foto `AFTER`, ringkasan, hasil pengujian) → **Tutup Kunjungan** setelah lunas (atau **Lapor Kendala**).
  - *Aturan Privasi:* Ringkasan biaya Worker hanya menampilkan nilai pengerjaan yang disetujui (tanpa potongan biaya platform).

#### Tab 3 — `Chat` (`/worker/chat`)
- Inbox daftar percakapan dengan search bar.
- Ruang chat realtime (Laravel Reverb) dengan **Pelanggan** & **Provider Naungan**.
- Kirim teks, foto galeri (kompresi WebP), **Kamera Langsung**, & **Kartu Konteks Tugas** (tap membuka `/worker/jobs/[id]`).

#### Tab 4 — `Profil` (`/worker/profile` — Gaya Shopee Hub Teknisi)
- **Header Profil:** Upload/ganti foto profil (sync avatar), Nama Teknisi, Badge `Akun Terverifikasi`, ID Karyawan (`WRK-...`), Nama Bengkel/Provider Induk, Toggle **Ketersediaan Operasional (`AVAILABLE / UNAVAILABLE`)**, dan tombol cepat **Ganti Tema (`🌙/☀️`)**.
- **Metrik Kerja:** Bengkel Naungan, Jadwal Kerja Bengkel, Kontak WhatsApp & Email, Status Kehadiran Hari Ini.
- **Menu Terstruktur:**
  - **Kompetensi Layanan** (Tree *Kategori → Subkategori → Layanan Dikuasai*)
  - **Pelacakan Lokasi GPS** (Kontrol aktivasi & status akurasi lokasi ke Provider)
  - **Buku Saku Panduan SOP & Batasan Wewenang** (`/worker/guide` — 4 Tab: `8 Langkah SOP`, `Batasan Wewenang Boleh/Tidak Boleh`, `Aturan Biaya & Sparepart`, `Garansi & Escrow`)
  - **Ringkasan 14 Tahap Siklus Servis**
  - **Keamanan & Keluar Akun**.

---

## 3. Peta Visibilitas Telegram Bottom Bar

| Tampil Bottom Bar (`Visible`) | Disembunyikan (`Hidden — Layar Fokus Penuh`) |
| :--- | :--- |
| **Customer:** `Beranda`, `Tanya AI`, `Pesanan`, `Notif`, `Akun` | Splash Screen, Onboarding, Login, Register, OTP, Aktivasi Undangan, Katalog & Filter Lengkap, Detail Jasa, Detail Produk, Storefront Mitra, Keranjang (`/cart`), Checkout (`/checkout/products`), Payment Gateway, Booking Wizard (`/bookings/new`), Detail Order (`/orders/*`), Live Tracking, Ruang Chat (`/chat`), Detail Garansi/S-Pay/Profil sub-pages |
| **Worker:** `Dashboard`, `Pekerjaan`, `Chat` *(list inbox)*, `Profil` | Splash, Login, Aktivasi Worker (`/worker/activate`), Ruang Chat aktif (`/worker/chat` saat masuk room), Detail Pekerjaan & Form Eksekusi (`/worker/jobs/[jobId]`), Buku Saku SOP detail (`/worker/guide`) |

---

## 4. Checklist Verifikasi Arsitektur Navigasi

- [x] **Customer Top Header ala Shopee:** `Search (+ 📷 AI)`, `🛒 Keranjang (badge)`, `💬 Chat (badge)`, + Bar `📍 Lokasi GPS`
- [x] **Customer Bottom Bar (5 Tab Kapsul Telegram):** `Beranda` · `Tanya AI` · `Pesanan` · `Notif` · `Akun`
- [x] **Kombinasi Gojek + Shopee Terakomodasi:** 6 Kategori Besar Servio tampil sebagai Grid 2x4 di `Beranda` (Gojek), Feed 2-kolom & Tab `Notif` (Shopee), dan `Akun` sebagai Hub Personal lengkap (Shopee)
- [x] **Worker Top Header & Bottom Bar (4 Tab Kapsul Telegram):** `Dashboard` · `Pekerjaan` · `Chat` · `Profil` (dengan `Panduan SOP` di Profil & shortcut Dashboard)
- [x] **Selaras dengan [design.md](./design.md) & Tanpa Implementasi Kode / Tanpa Mengubah `servio_web_13`**
