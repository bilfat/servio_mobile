# 03 — Konsep Splash Screen & Landing Page / Onboarding (`Opsi B`)

Dokumen ini merinci rekomendasi konsep matang, struktur layar, animasi, dan isi konten informatif untuk **Splash Screen** dan **Landing Page / Onboarding** (setelah Splash Screen, sebelum Login/Register) agar calon pelanggan langsung memahami manfaat Servio dan **yakin untuk mendaftar**.

> **Catatan Stack Visual & Animasi:** Bagian atas (*hero stage*) setiap slide Onboarding dirancang berkonsep **ilustrasi 3D / isometrik beranimasi yang hidup dan interaktif** (nanti pada fase pembuatan `design.md` akan dirinci pembuatannya memanfaatkan prinsip/skill `anatomy` untuk objek isometrik presisi + *shader*/layering dan stack animasi mobile Flutter seperti Rive/Lottie/CustomPainter/implicit-explicit motion — bukan gambar statis kaku).

---

## 1. Konsep Splash Screen

### 1.1 Identitas Visual & Tata Letak
- **Latar Belakang:** Putih bersih (`#FFFFFF`) dengan sentuhan pendar lembut radial biru-langit (`#E0F2FE` sangat tipis di tengah) agar serasi dengan latar putih bersih dari [logo_servio.png](file:///d:/website%20latihan/servio/servio_mobile/docs/assets/logo_servio.png) dan konsisten dengan gaya *light & trustworthy* pada Onboarding ala Gojek.
- **Elemen Tengah (Vertikal Center):**
  1. **Logo Resmi Servio:** `docs/assets/logo_servio.png` (ikon pita 3D merah–biru melambangkan koneksi pelanggan & penyedia jasa). *Catatan: pastikan saat implementasi aset PNG-nya dipotong/dibersihkan tepi putih berlebih atau memakai versi transparan agar menyatu sempurna.*
  2. **Wordmark Brand:** Teks `"Servio"` di bawah ikon (font `Sora Bold`, warna `#0F4C81`, dengan aksen titik/gradien `#F43F5E`), karena file `logo_servio.png` belum memuat teks nama brand.
  3. **Tagline:** `"More Than Service, A Better Everyday."` (`Plus Jakarta Sans Medium`, warna `#64748B`).
- **Elemen Bawah (Footer Tipis):**
  - Indikator loading mikro yang halus (mis. 3 titik berdenyut / shimmer tipis bergradien `#F43F5E` → `#0F4C81`) + teks kecil versi / status inisialisasi (misal `"Menyiapkan layanan di sekitarmu..."`) atau badge kepercayaan kecil `"Dilindungi Escrow S-Pay • Garansi Resmi"`.

### 1.2 Koreografi Animasi & Logika di Balik Layar
- **Koreografi (~1,5 – 2,2 detik maksimal, jangan terlalu lama):**
  1. `0–400ms`: `logo_servio.png` muncul dengan *scale-up* halus (`0.85 → 1.0`, kurva *easeOutBack*) + *fade-in*.
  2. `300–700ms`: Wordmark `"Servio"` dan tagline naik tipis (*slide-up* 12px + *fade-in*).
  3. Selama splash tampil, aplikasi menjalankan pengecekan asinkron (*parallel check*):
     - Cek penyimpanan lokal apakah ada `servio_token` tersimpan → jika ada, validasi `GET /api/v1/auth/me` (dengan timeout aman jika offline agar tidak macet).
     - Cek flag `has_seen_onboarding` di local storage.
- **Keputusan Navigasi Keluar dari Splash:**
  - Token valid & `activeRole === "CUSTOMER"` → **Home Customer**.
  - Token valid & `activeRole === "WORKER_TECHNICIAN"` → **Dashboard Worker**.
  - Tidak ada token & `has_seen_onboarding == false` → **Onboarding / Landing Page** (slide 1).
  - Tidak ada token & `has_seen_onboarding == true` → **Pintu Masuk Auth / Login** (tetap menyediakan akses kembali ke info cara kerja atau jelajahi sebagai tamu).

---

## 2. Konsep Landing Page / Onboarding (Ala Gojek + 3D Isometrik Beranimasi)

### 2.1 Struktur Layout Layar Onboarding (Konsisten di Semua Slide)
Mengadopsi kejelasan tata letak pada referensi Gojek yang diunggah user, namun ditingkatkan dengan *visual stage* 3D/isometrik hidup untuk Servio:

```text
┌───────────────────────────────────────────────────────────┐
│  [Logo Servio kecil + "Servio"]          [Lewati / Tamu]  │  <- Header Atas
├───────────────────────────────────────────────────────────┤
│                                                           │
│        ┌─────────────────────────────────────────┐        │
│        │   STAGE VISUAL 3D / ISOMETRIK HIDUP     │        │  <- ~42–45% tinggi layar
│        │   (Beranimasi mengikuti swipe/slide;    │        │     (Rounded card lembut
│        │    konsep anatomy 3D + motion hidup)    │        │      #F0F9FF / #FFF8F1)
│        └─────────────────────────────────────────┘        │
│                                                           │
│              Headline Utama Slide (Sora Bold)             │  <- Maks 2 baris, tajam
│       Sub-copy informatif + 2–3 poin bukti manfaat        │  <- Membangun trust sebelum
│        nyata yang relevan dengan kehidupan user           │     user memutuskan daftar
│                                                           │
│                      ●  ○  ○  ○  ○                        │  <- Dot Indikator Slide
├───────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────┐  │
│  │                 Masuk (Primary #0F4C81)             │  │  <- Tombol Utama
│  └─────────────────────────────────────────────────────┘  │
│  ┌─────────────────────────────────────────────────────┐  │
│  │       Belum punya akun? Daftar Pelanggan            │  │  <- Tombol Sekunder
│  └─────────────────────────────────────────────────────┘  │
│           Atau  [ Jelajahi Katalog Sebagai Tamu ]         │  │  <- Link Opsi B
│   Teknisi baru? [ Aktivasi Undangan Bengkel ]             │  │  <- Tautan halus Worker
└───────────────────────────────────────────────────────────┘
```

**Prinsip Penting Interaksi:**
- **Geser Bebas (`Swipe`) + Tombol `Lanjut` / Langsung CTA:** User bisa menggeser (*swipe*) 5 slide atau mengetuk dot/panah. Tombol **"Masuk"** dan **"Daftar Pelanggan"** selalu mudah dijangkau di area jempol bawah (atau di slide 1–4 tersedia tombol `"Lanjut →"` di samping `"Masuk / Daftar"`, dan di slide 5 berubah menjadi CTA penuh `"Mulai Sekarang — Daftar Gratis"` + `"Sudah Punya Akun? Masuk"`, sementara di pojok kanan atas selalu ada **"Lewati"** yang mengarah ke Jelajahi sebagai Tamu atau Layar Masuk/Daftar).
- **Paralaks & Animasi Berkesinambungan:** Saat user menggeser dari slide ke slide, elemen 3D/isometrik di bagian atas merespons dengan gerakan rotasi/transisi halus agar terasa hidup dan berkelas.

---

### 2.2 Rekomendasi Isi Konten 5 Slide Onboarding (Psikologi Kepercayaan Pelanggan)

Setiap slide dirancang berurutan dari **Masalah Sehari-hari → Solusi Pintar → Transparansi & Kontrol → Keamanan Uang → Perlindungan Jangka Panjang**, menjawab semua keraguan pelanggan sebelum mereka mendaftar:

#### **Slide 1 — Hook & Solusi All-in-One Kehidupan Sehari-hari**
- **Konsep Visual 3D/Isometrik Atas (`design.md`):** Miniatur rumah/ruangan isometrik 3D bergaya bersih yang memutar pelan: unit AC menyala sejuk, kulkas/mesin cuci, keran air, dan garasi kendaraan terhubung oleh garis cahaya ke satu pin teknisi & kotak sparepart resmi Servio.
- **Badge Kecil di Atas Headline:** `SERBA BISA • SATU APLIKASI`
- **Headline:** `"Urusan Rumah & Kendaraan Beres Tanpa Ribet"`
- **Isi Konten Informatif:**
  `"AC bocor, listrik bermasalah, kendaraan butuh servis, atau cari sparepart asli? Di Servio, kamu bisa panggil teknisi terverifikasi sekaligus belanja suku cadang resmi sesuai lokasimu — kapan saja tanpa bingung cari bengkel terpercaya."`
- **Highlight Trust Mikro (2 chip):** `✓ Teknisi Berizin KYC` • `✓ Jasa & Sparepart Terintegrasi`

#### **Slide 2 — Diagnosa AI Pintar Sebelum Memanggil Teknisi**
- **Konsep Visual 3D/Isometrik Atas (`design.md`):** Perangkat elektronik isometrik 3D (misalnya unit AC/mesin) yang sedang di-*scan* oleh sinar diagnostik AI Servio Bot melayang, memunculkan kartu hologram kecil berisi ikon diagnosa, estimasi biaya, dan komponen sparepart yang cocok.
- **Badge Kecil:** `ASISTEN DIAGNOSA AI`
- **Headline:** `"Cek Dugaan Kerusakan & Estimasi Sebelum Order"`
- **Isi Konten Informatif:**
  `"Takut ditipu karena tidak paham teknis? Cukup ceritakan keluhan atau kirim foto dan video singkat ke AI Diagnosa Servio. Sistem akan menganalisa kemungkinan penyebab, tingkat urgensi, serta merekomendasikan layanan dan sparepart yang sesuai."`
- **Highlight Trust Mikro:** `✓ Kirim Foto & Video Kerusakan` • `✓ Rekomendasi Katalog Resmi`

#### **Slide 3 — Teknisi Terpantau Live & Harga Wajib Persetujuanmu**
- **Konsep Visual 3D/Isometrik Atas (`design.md`):** Peta kota isometrik 3D dengan jalur rute menyala (pin lokasi rumah ke ikon teknisi bergerak menuju lokasi), disertai kartu harga interaktif dengan tombol centang hijau besar di tangan pelanggan.
- **Badge Kecil:** `TRANSPARANSI 100%`
- **Headline:** `"Pantau Teknisi Live, Biaya Wajib Izinmu"`
- **Isi Konten Informatif:**
  `"Lihat pergerakan teknisi menuju rumahmu secara real-time. Setelah pemeriksaan fisik di lokasi, teknisi wajib mengirim rincian pekerjaan dan pilihan sparepart. Pekerjaan baru berjalan setelah kamu menyetujui total biayanya — nol biaya kejutan!"`
- **Highlight Trust Mikro:** `✓ Live Tracking Peta` • `✓ Pilih Sendiri Sumber Sparepart`

#### **Slide 4 — Uang Aman Terlindung Escrow S-Pay**
- **Konsep Visual 3D/Isometrik Atas (`design.md`):** Brankas / perisai kaca isometrik 3D transparan berisikan ikon dompet S-Pay (`logo-Spay.png` style) dengan koin bercahaya yang terkunci aman, dan kunci perisai hanya terbuka setelah ikon centang *Selesai* muncul + foto bukti *Before–After*.
- **Badge Kecil:** `PERLINDUNGAN DANA ESCROW`
- **Headline:** `"Uangmu Ditahan Aman Sampai Kerja Tuntas"`
- **Isi Konten Informatif:**
  `"Setiap pembayaranmu diamankan di rekening Escrow Servio dan tidak langsung cair ke mitra sebelum teknisi mengunggah bukti foto Before–After dan kamu mengonfirmasi pekerjaan selesai. Jika dibatalkan atau klaim disetujui, dana kembali ke S-Pay dan bisa ditarik ke bank."`
- **Highlight Trust Mikro:** `✓ Bayar QRIS & Virtual Account` • `✓ Refund Cair ke Rekening Bank`

#### **Slide 5 — Garansi Resmi 30–90 Hari & Mediasi Adil (Slide Penutup / Aksi)**
- **Konsep Visual 3D/Isometrik Atas (`design.md`):** Sertifikat garansi digital isometrik 3D bersinar dengan segel perisai emas-biru dan dua tangan/ikon tim mediasi yang menjaga keseimbangan antara pelanggan dan bengkel, plus ikon kalender perawatan rutin.
- **Badge Kecil:** `GARANSI & MEDIASI 24/7`
- **Headline:** `"Ada Garansi Resmi & Tim Pembela Jika Bermasalah"`
- **Isi Konten Informatif:**
  `"Nikmati garansi layanan 30–90 hari dan hak retur barang jika unit bermasalah lagi. Jika ada kendala dengan toko atau teknisi, mediator Servio siap menengahi secara adil hingga perbaikan ulang gratis atau pengembalian dana. Siap hidup lebih tenang?"`
- **Highlight Trust Mikro:** `✓ Perbaikan Ulang Gratis (Rework)` • `✓ Logbook & Pengingat Servis`
- **CTA Penutup:** Penekanan utama pada tombol **"Daftar Sekarang (Gratis)"**, **"Sudah Punya Akun? Masuk"**, serta opsi **"Jelajahi Katalog Sebagai Tamu"**.

---

## 3. Catatan Transisi ke Halaman Berikutnya (Setelah Onboarding)

1. **Tekan `"Daftar Pelanggan"`:** Masuk ke **Layar Register Customer Opsi B** (Langkah 1: `fullName`, `email`, `phone`, `password`, `password_confirmation`, centang syarat & ketentuan → Langkah 2: `OTP 6 digit` → langsung masuk ke **Home Customer**).
2. **Tekan `"Masuk"`:** Masuk ke **Layar Login 1-Pintu** (`email` + `password`, link Lupa Password OTP, dan link khusus Aktivasi Undangan Worker).
3. **Tekan `"Jelajahi Dulu"` / `"Lewati"`:** Masuk ke **Beranda Mode Tamu (Guest Home)** yang menampilkan kategori, layanan jasa sekitar (berdasarkan lokasi/GPS), katalog sparepart, AI Sandbox ringan, Cara Kerja, dan FAQ — tanpa memaksa daftar di detik pertama, hingga user siap memesan.
