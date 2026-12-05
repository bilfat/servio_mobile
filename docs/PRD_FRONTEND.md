# PRD FRONTEND — SERVIO MOBILE (`servio_mobile` · Flutter)

> **Versi Dokumen:** 1.0 (Frontend-Only Specification)  
> **Target Aplikasi:** Aplikasi Mobile Flutter untuk **Customer (Pelanggan)** dan **Worker (Teknisi Lapangan)**  
> **Ruang Lingkup Fase Ini:** **100% Implementasi Frontend UI/UX & Alur Interaktif Lokal** menggunakan data mock terstruktur dan state manajemen di sisi klien (tanpa integrasi server maupun basis data eksternal pada fase ini).  
> **Dokumen Acuan Wajib:**  
> - Sistem Desain & Token Tampilan: [design.md](./design.md)  
> - Arsitektur Navigasi Menu & Bottom Bar: [navigasi-menu.md](./navigasi-menu.md)  
> - Aturan Pengerjaan Kode & Struktur Modular: [rules.md](./rules.md) & [AGENTS.md](../AGENTS.md)  
> - Referensi Alur & Kebutuhan Domain: [docs/customer/](./customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md), [docs/worker/](./worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md), [docs/kebutuhan/](./kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md)

---

## BAGIAN 1 — PRINSIP ARSITEKTUR, ATURAN DESAIN & STRUKTUR FOLDER PROJECT

### 1.1 Kepatuhan Wajib terhadap `design.md`, `navigasi-menu.md` & `rules.md`
Seluruh kode frontend yang akan dibangun dari PRD ini wajib tunduk pada aturan berikut:

1. **Desain Visual Seragam ([design.md](./design.md)):**
   - **Tema Ganda (Light & Dark Mode *Deep Navy-Slate*):** Seluruh layar wajib mendukung 3 mode tema (`Ikuti Sistem`, `Terang`, `Gelap`) yang dapat diubah langsung dari tombol toggle tema.
   - **Warna Resmi:** Light (`#0F4C81` Primary, `#F43F5E` Secondary Rose, `#E0F2FE` Sky, `#FFF8F1` Ivory, `#172033` Text Primary, `#64748B` Text Secondary, `#FFFFFF`/`#F8FAFC` Surface); Dark (`#090E1A` Background, `#111A2C` Surface Card, `#1A263E` Elevated/Glass, `#3898EC` Primary Bright, `#FB7185` Secondary, `#F8FAFC` Text Primary).
   - **Tipografi & Skala Font:** `Sora` (Display `28–30sp`, H1 `22–24sp`, H2 `18sp`, H3 `15–16sp`) + `Plus Jakarta Sans` (Body `14sp`, Secondary `13sp`, Caption `12sp`, Nav Label `10.5–11sp`), dengan `TabularFigures` wajib pada seluruh nominal `Rp` dan *countdown timer*.
   - **Radius & Concentric Radius:** `8dp` badge, `14dp` input/button, `16dp` standard card, `24dp` hero/sheet/dialog, `28dp` onboarding 3D stage, `999dp` full-pill Telegram Bottom Bar & Search Pill.
   - **Glass Effect & 3D/Animasi:** 3-tier surface (*Solid*, *Frosted Blur* `BackdropFilter`, *Liquid Glass Hero* `liquid_glass_renderer`), ikon modern `phosphor_flutter` + micro-animasi `flutter_animate` + `lordicon`, visual 3D/isometrik `rive` (termasuk rancangan konsep isometrik `anatomy`), serta *Haptic Feedback* standar.
2. **Aturan Rekayasa Kode ([rules.md](./rules.md) & [AGENTS.md](../AGENTS.md)):**
   - **Modular Wajib:** Setiap layar wajib dipecah ke sub-widget/modal/section terpisah; dilarang menumpuk kode di 1 file atau memakai method `_build...()` raksasa.
   - **Batas Keras `< 1000` Baris per File:** Setiap file `.dart` **dilarang keras melebihi 1000 baris** (target sehat 150–400 baris).
   - **1 Folder Desain Global Tunggal (`lib/core/theme/`):** Seluruh warna, ukuran font, radius, spacing, shadow, dan efek glass diambil dari folder ini. **Dilarang keras hardcode warna/ukuran/radius** di file screen atau widget fitur.
   - **Workspace Guard:** Folder `servio_web_13` bersifat *read-only* dan tidak boleh diubah sedikit pun.
   - **State & Data Lokal:** Seluruh fitur interaktif (booking, keranjang, checkout, simulasi bayar, S-Pay, chat, klaim garansi, eksekusi tugas Worker) digerakkan oleh controller & data mock lokal yang konsisten antar layar.

---

### 1.2 Struktur Folder Project Flutter (`servio_mobile/`)

Struktur berikut dirancang *Feature-First*, modular, dan memastikan tidak ada file yang membengkak:

```text
servio_mobile/
├── assets/
│   ├── images/
│   │   ├── logo_servio.png               # Disalin dari docs/assets/logo_servio.png
│   │   ├── logo_spay.png                 # Disalin dari docs/assets/logo-Spay.png
│   │   └── placeholders/                 # Gambar dummy layanan, produk, portofolio
│   ├── fonts/                            # Bundling lokal Sora & Plus Jakarta Sans
│   └── animations/                       # Aset .riv (Rive 3D/isometrik) & .json (Lottie/Lordicon)
├── docs/                                 # Dokumentasi PRD, design.md, navigasi-menu.md, rules.md
└── lib/
    ├── main.dart                         # Entry point & inisialisasi Theme/Session/Router
    ├── app.dart                          # Root MaterialApp dengan ThemeMode & AppRouter
    ├── core/
    │   ├── theme/                        # [1 FOLDER DESAIN GLOBAL TUNGGAL]
    │   │   ├── app_colors.dart           # Palet warna Light & Dark Mode (ThemeExtension)
    │   │   ├── app_typography.dart       # Sora + Plus Jakarta Sans + TabularFigures
    │   │   ├── app_radius.dart           # Skala radius 8..999dp + helper concentric radius
    │   │   ├── app_spacing.dart          # Skala kelipatan 4dp/8dp & bottom nav clearance
    │   │   ├── app_shadows.dart          # Blue-tinted shadows (Light) & border glow (Dark)
    │   │   ├── app_glass.dart            # Konfigurasi Tier 1-3 Glass Surface
    │   │   ├── app_motion.dart           # Durasi 80..600ms, kurva, & haptic helpers
    │   │   ├── app_theme.dart            # ThemeData lightTheme & darkTheme
    │   │   └── theme_controller.dart     # Controller 3-mode ThemeSwitcher (System/Light/Dark)
    │   ├── router/
    │   │   ├── route_names.dart          # Konstanta seluruh rute Customer, Worker, Auth, Public
    │   │   ├── route_guards.dart         # Guard mode Tamu vs Customer vs Worker
    │   │   └── app_router.dart           # Konfigurasi navigasi & visibilitas Telegram Bottom Bar
    │   ├── constants/
    │   │   ├── app_constants.dart        # Domain IDs, batas lampiran, radius maks 80km, SLA label
    │   │   └── indonesia_regions_mock.dart # Dataset provinsi/kota/kecamatan/kelurahan/kode pos lokal
    │   ├── utils/
    │   │   ├── currency_formatter.dart   # Format Rupiah (Rp 150.000)
    │   │   ├── date_formatter.dart       # Format tanggal/jam WIB & countdown timer
    │   │   ├── distance_calculator.dart  # Kalkulasi jarak koordinat (km)
    │   │   └── form_validators.dart      # Validator email, telepon, password, NIK 16 digit, OTP
    │   └── state/
    │       ├── app_session_controller.dart # Status login, role aktif (Guest/Customer/Worker), profil
    │       ├── location_controller.dart    # Lokasi aktif GPS / alamat tersimpan
    │       ├── cart_controller.dart        # State keranjang belanja lintas halaman
    │       └── notification_controller.dart # State badge & daftar notifikasi Customer & Worker
    ├── shared/
    │   ├── layouts/
    │   │   ├── customer_shell_scaffold.dart # Wrapper layar utama Customer + Telegram Bottom Bar 5 tab
    │   │   ├── worker_shell_scaffold.dart   # Wrapper layar utama Worker + Telegram Bottom Bar 4 tab
    │   │   └── focused_page_scaffold.dart   # Wrapper layar fokus penuh (tanpa Bottom Bar)
    │   └── widgets/
    │       ├── telegram_bottom_bar.dart     # Kapsul liquid-glass mengambang ala Telegram
    │       ├── shopee_top_header.dart       # Search (+ 📷 AI), 🛒 Keranjang, 💬 Chat, 📍 Lokasi
    │       ├── worker_top_header.dart       # Nama/Bengkel, Toggle Siap Bertugas, 🔔 Notif
    │       ├── glass_container.dart         # Wrapper efek glass terstandar
    │       ├── servio_button.dart           # Primary, Secondary, Outline, Ghost, High-Contrast Worker
    │       ├── servio_text_field.dart       # Input standar, password eye toggle, search input
    │       ├── status_badge.dart            # Pill status semantik (Success/Warning/Error/Info)
    │       ├── shimmer_skeleton.dart        # Shimmer loading placeholder sesuai radius card
    │       ├── empty_state_view.dart        # Ilustrasi + pesan + 1 tombol CTA pemulihan
    │       ├── error_state_view.dart        # Kartu error + tombol Coba Lagi
    │       ├── floating_toast.dart          # Toast mengambang dinamis di atas Bottom Bar
    │       ├── servio_bottom_sheet.dart     # Modal Bottom Sheet standar (24dp + drag handle)
    │       ├── confirmation_dialog.dart     # Dialog konfirmasi aksi krusial
    │       ├── countdown_timer_pill.dart    # Timer mundur (6 jam bayar, 72 jam SLA, 30 dtk OTP)
    │       ├── price_breakdown_card.dart    # Rincian biaya terstruktur (tabular numbers)
    │       ├── image_lightbox_viewer.dart   # Zoom foto bukti kerusakan / POD / before-after
    │       └── theme_switcher_tile.dart     # Kontrol ganti tema System / Terang / Gelap
    ├── data/
    │   └── mock/                            # Data dummy lengkap & saling terhubung antar fitur
    │       ├── mock_auth_users.dart         # Akun demo Customer, Worker, & data undangan teknisi
    │       ├── mock_categories_domains.dart # 6 Kategori Besar + subkategori Jasa & Produk
    │       ├── mock_services.dart           # Layanan jasa lengkap (harga, survei, SOP, garansi, ulasan)
    │       ├── mock_products.dart           # Produk & sparepart (varian, media, kompatibilitas, stok)
    │       ├── mock_providers_merchants.dart # Profil bengkel Provider & toko Merchant + reputasi
    │       ├── mock_service_orders.dart     # Order Jasa (beragam status dari 25 sub-status)
    │       ├── mock_product_orders.dart     # Order Barang (dari Unpaid sampai Completed & POD)
    │       ├── mock_spay.dart               # Saldo refund S-Pay, mutasi, rekening bank, pencairan
    │       ├── mock_after_sales.dart        # Garansi aktif, klaim berjalan, riwayat, retur, komplain
    │       ├── mock_chat.dart               # Inbox percakapan, pesan awal, & kartu konteks
    │       ├── mock_ai_diagnosis.dart       # Rule/skenario respon terstruktur Smart Discovery AI
    │       ├── mock_maintenance_loyalty_history.dart # Aset maintenance, loyalty koin/voucher, logbook
    │       ├── mock_worker_tasks.dart       # Tugas 05B Worker, garansi rework, kompetensi, & panduan SOP
    │       └── mock_notifications.dart      # Notifikasi terkategori Customer & Worker
    └── features/                            # Fitur modular (tiap fitur punya models/controllers/screens/widgets/modals)
        ├── splash/
        ├── onboarding/
        ├── auth/
        ├── location/
        ├── customer_home/
        ├── discovery/
        ├── ai_diagnosis/
        ├── booking/
        ├── cart_checkout/
        ├── customer_orders/
        ├── spay/
        ├── after_sales/
        ├── notifications/
        ├── chat/
        ├── customer_account/
        ├── worker_dashboard/
        ├── worker_jobs/
        └── worker_profile/
```

---

## BAGIAN 2 — LAYAR PEMBUKA, ONBOARDING, LOGIN & REGISTER CUSTOMER

Seluruh layar pada Bagian 2 menyembunyikan **Telegram Floating Bottom Bar**.

### 2.1 SCR-01: Splash Screen (`/splash`)
- **Tujuan:** Menampilkan identitas brand Servio secara elegan saat inisialisasi tema, aset font lokal, dan pengecekan status sesi lokal.
- **Alur (Flow):**
  1. Layar terbuka dengan latar bersih (`#FFFFFF` pada Light Mode dengan pendar radial `#E0F2FE` tipis, atau `#090E1A` pada Dark Mode).
  2. `0–400ms`: `logo_servio.png` muncul dengan animasi *scale-up* (`0.85 → 1.0`, kurva `easeOutBack`) + *fade-in*.
  3. `300–700ms`: Wordmark `"Servio"` (`Sora Bold`, `28sp`) dan tagline `"More Than Service, A Better Everyday."` muncul meluncur dari bawah (`12dp`).
  4. Setelah durasi total `~1.8 detik`, controller mengecek state lokal:
     - Jika ada sesi `CUSTOMER` aktif → masuk ke **Beranda Customer** (`/`).
     - Jika ada sesi `WORKER_TECHNICIAN` aktif → masuk ke **Dashboard Worker** (`/worker/dashboard`).
     - Jika belum login dan `hasSeenOnboarding == false` → masuk ke **Onboarding** (`/onboarding`).
     - Jika belum login dan `hasSeenOnboarding == true` → masuk ke **Login** (`/auth/login`).
- **Konten UI yang Tampil:** Logo resmi `logo_servio.png`, Wordmark `"Servio"`, Tagline resmi, indikator loading mikro (3 titik/shimmer gradien `#F43F5E → #0F4C81`), dan badge kaki `"Dilindungi Escrow S-Pay • Garansi Resmi"`.
- **Sub-Widget Modular:** `splash_screen.dart`, `splash_logo_animator.dart`, `splash_footer_badge.dart`.

---

### 2.2 SCR-02: Landing Page / Onboarding Carousel (`/onboarding`)
- **Tujuan:** Mengedukasi calon pelanggan secara meyakinkan sebelum mendaftar bahwa ekosistem Servio aman, transparan, dan benar-benar membantu kehidupan sehari-hari (**Keputusan Opsi B**).
- **Konsep Visual:** Mengadopsi tata letak bersih ala Gojek dengan **Stage Visual 3D / Isometrik Beranimasi (`rive`)** pada 42–45% area atas (radius `28dp`) yang bereaksi halus terhadap *swipe* horizontal.
- **Alur (Flow):**
  1. User dapat menggeser 5 slide secara horizontal, mengetuk *dot indicator*, atau menekan tombol `"Lanjut"`.
  2. Pojok kanan atas selalu menyediakan tombol **`Lewati`** → menandai `hasSeenOnboarding = true` dan masuk ke **Beranda Mode Tamu (Guest)**.
  3. Area jempol bawah selalu siap menampung aksi utama: **`Masuk`**, **`Daftar Pelanggan`**, tautan **`Jelajahi Sebagai Tamu`**, serta tautan halus **`Aktivasi Undangan Teknisi`** untuk Worker baru.
  4. Pada Slide ke-5, tombol aksi berubah menonjol: **`Daftar Sekarang (Gratis)`** & **`Sudah Punya Akun? Masuk`**.
- **Rincian Konten 5 Slide Informatif:**
  1. **Slide 1 — Solusi All-in-One:**
     - *Visual 3D/Isometrik:* Miniatur rumah & kendaraan isometrik berputar pelan (AC, kulkas, pipa air, mobil terhubung pin teknisi & kotak sparepart).
     - *Badge:* `SERBA BISA • SATU APLIKASI`
     - *Headline:* `"Urusan Rumah & Kendaraan Beres Tanpa Ribet"`
     - *Isi:* Menjelaskan kemudahan panggil teknisi terverifikasi & belanja sparepart resmi dalam satu aplikasi.
     - *Trust Chips:* `✓ Teknisi Berizin KYC` · `✓ Jasa & Sparepart Terintegrasi`
  2. **Slide 2 — Diagnosa AI Pintar:**
     - *Visual 3D/Isometrik:* Unit AC isometrik di-*scan* sinar diagnostik Bot AI memunculkan kartu estimasi & komponen.
     - *Badge:* `ASISTEN DIAGNOSA AI`
     - *Headline:* `"Cek Dugaan Kerusakan & Estimasi Sebelum Order"`
     - *Isi:* Kirim keluhan, foto, atau video singkat untuk mendapat dugaan penyebab, tingkat urgensi, serta rekomendasi layanan & sparepart sebelum memanggil teknisi.
     - *Trust Chips:* `✓ Kirim Foto & Video` · `✓ Rekomendasi Katalog Resmi`
  3. **Slide 3 — Live Tracking & Transparansi Harga:**
     - *Visual 3D/Isometrik:* Peta isometrik dengan jalur rute menyala menuju pin rumah & kartu persetujuan biaya bercentang hijau.
     - *Badge:* `TRANSPARANSI 100%`
     - *Headline:* `"Pantau Teknisi Live, Biaya Wajib Izinmu"`
     - *Isi:* Pantau posisi teknisi menuju rumah; setelah cek fisik, teknisi wajib ajukan rincian biaya & pilihan sumber sparepart untuk disetujui Customer — nol biaya kejutan.
     - *Trust Chips:* `✓ Live Tracking Peta` · `✓ Pilih Sendiri Sumber Sparepart`
  4. **Slide 4 — Keamanan Dana Escrow S-Pay:**
     - *Visual 3D/Isometrik:* Perisai kaca transparan berisi ikon dompet S-Pay (`logo_spay.png`) terkunci aman hingga muncul centang selesai & foto *Before–After*.
     - *Badge:* `PERLINDUNGAN DANA ESCROW`
     - *Headline:* `"Uangmu Ditahan Aman Sampai Kerja Tuntas"`
     - *Isi:* Pembayaran diamankan di rekening Escrow dan baru cair ke mitra setelah ada bukti pengerjaan serta konfirmasi Customer; dana refund otomatis masuk ke S-Pay dan bisa ditarik ke bank.
     - *Trust Chips:* `✓ Bayar QRIS & Virtual Account` · `✓ Refund Cair ke Bank`
  5. **Slide 5 — Garansi 30–90 Hari & Mediasi 24/7:**
     - *Visual 3D/Isometrik:* Sertifikat garansi digital bersinar dengan segel perisai & simbol mediasi adil + ikon kalender perawatan berkala.
     - *Badge:* `GARANSI & MEDIASI 24/7`
     - *Headline:* `"Ada Garansi Resmi & Tim Pembela Jika Bermasalah"`
     - *Isi:* Garansi layanan 30–90 hari, hak retur barang, dan tim mediator netral yang siap menengahi hingga perbaikan ulang gratis (*rework*) atau refund.
     - *Trust Chips:* `✓ Perbaikan Ulang Gratis` · `✓ Logbook & Pengingat Servis`
- **Sub-Widget Modular:** `onboarding_screen.dart`, `onboarding_slide_card.dart`, `onboarding_3d_stage.dart`, `onboarding_bottom_actions.dart`.

---

### 2.3 SCR-03: Layar Login 1-Pintu (`/auth/login`)
- **Tujuan:** Pintu masuk tunggal untuk akun **Customer** maupun **Worker**, dilengkapi opsi masuk demo cepat untuk pengujian frontend.
- **Data Input & Validasi UI:**
  | Field | Tipe | Wajib | Validasi UI |
  | :--- | :--- | :---: | :--- |
  | `email` | Email / Text | Ya | Tidak boleh kosong, format email valid |
  | `password` | Password (toggle mata) | Ya | Tidak boleh kosong |
- **Alur (Flow):**
  1. User mengisi `email` & `password` lalu menekan **`Masuk`**.
  2. Controller memvalidasi form; jika valid, mencocokkan dengan data akun lokal/simulasi:
     - Jika cocok akun **Customer** → set sesi aktif `CUSTOMER` → arahkan ke **Beranda Customer** (atau halaman tujuan sebelumnya seperti Booking/Checkout/AI).
     - Jika cocok akun **Worker** (`ahmad.teknisi@servio.id`) → set sesi aktif `WORKER_TECHNICIAN` → arahkan ke **Dashboard Worker**.
     - Jika akun simulasi berstatus belum verifikasi → arahkan ke layar OTP.
     - Jika salah → tampilkan banner error inline `"Email atau kata sandi tidak sesuai"`.
  3. Tersedia **Panel Akses Cepat Demo (Collapsible/Chip)** untuk menguji peran **Pelanggan** atau **Teknisi (Worker)** dalam 1 ketukan saat prototipe frontend.
  4. Tautan tambahan di layar:
     - **`Lupa kata sandi?`** → ke `/auth/forgot-password`
     - **`Belum punya akun? Daftar sebagai Pelanggan`** → ke `/auth/register`
     - **`Teknisi baru dengan undangan bengkel? Aktivasi di sini`** → ke `/auth/invitation`
     - **`Kembali Jelajahi sebagai Tamu`** → ke Beranda Guest.
- **Konten UI yang Tampil:** Header brand kecil + tombol kembali, judul `"Selamat Datang Kembali"`, input email & password dengan ikon Phosphor, link Lupa Sandi, tombol CTA `Masuk`, divider opsi cepat demo (`Masuk sebagai Pelanggan Demo` / `Masuk sebagai Teknisi Demo`), serta tautan Register & Aktivasi Worker.
- **Sub-Widget Modular:** `login_screen.dart`, `login_form_section.dart`, `demo_role_quick_access.dart`.

---

### 2.4 SCR-04: Layar Register Khusus Customer — Opsi B 2-Langkah (`/auth/register`)
- **Tujuan:** Pendaftaran khusus **Pelanggan (`CUSTOMER`)** yang ringan dan cepat (2 langkah inti), sementara pengisian Alamat Lengkap & NIK/e-KTP bersifat *progressive* (dilengkapi menyusul di Profil atau saat Booking/Checkout pertama).
- **Data Input & Validasi UI:**
  - **Langkah 1 — Data Akun Pelanggan:**
    | Field | Tipe | Wajib | Validasi UI |
    | :--- | :--- | :---: | :--- |
    | `fullName` | Text | Ya | Min 2 karakter |
    | `email` | Email | Ya | Format email valid |
    | `phone` | Telepon (`+62` / `08...`) | Ya | Numerik, min 10 digit |
    | `password` | Password (toggle mata) | Ya | Min **8 karakter** + indikator kekuatan sandi |
    | `passwordConfirmation` | Password (toggle mata) | Ya | Harus sama persis dengan `password` |
    | `termsAgreed` | Checkbox | Ya | Wajib dicentang sebelum tombol Daftar aktif |
  - **Langkah 2 — Verifikasi Kode OTP 6 Digit:**
    | Field | Tipe | Wajib | Validasi UI |
    | :--- | :--- | :---: | :--- |
    | `otpCode` | 6-Box Numeric PIN | Ya | 6 digit angka; timer berlaku **5 menit (300 dtk)** + tombol `Kirim Ulang Kode` cooldown **30 dtk** |
- **Alur (Flow):**
  1. User mengisi Langkah 1, mencentang persetujuan Syarat & Kebijakan Privasi (tap link membuka Bottom Sheet ringkasan Syarat & Privasi), lalu tekan **`Daftar & Kirim OTP`**.
  2. Pindah ke Langkah 2: menampilkan alamat email/nomor tujuan + helper chip OTP demo (mis. `Kode Simulasi: 123456` untuk uji frontend) + timer mundur.
  3. User mengisi 6 digit OTP → tekan **`Verifikasi & Masuk`** → simulasi membuat akun berstatus **Aktif** dan otomatis login sebagai `CUSTOMER` → tampil animasi sukses singkat → masuk ke **Beranda Customer** (dengan sapaan selamat datang).
- **Sub-Widget Modular:** `register_customer_screen.dart`, `register_step_indicator.dart`, `register_account_form.dart`, `otp_verification_step.dart`, `terms_privacy_sheet.dart`.

---

### 2.5 SCR-05: Lupa Kata Sandi 4-Langkah (`/auth/forgot-password`)
- **Tujuan:** Memulihkan kata sandi melalui alur OTP 4 langkah yang konsisten.
- **Alur & Data Input:**
  1. **Langkah 1 (Email):** Input `email` (valid) → tekan `Kirim Kode Pemulihan`.
  2. **Langkah 2 (OTP 6 Digit):** Input `otpCode` + timer resend 30 detik → tekan `Verifikasi Kode`.
  3. **Langkah 3 (Kata Sandi Baru):** Input `newPassword` (min 8 karakter) + `confirmPassword` (harus cocok) → tekan `Simpan Kata Sandi Baru`.
  4. **Langkah 4 (Sukses):** Ilustrasi berhasil + CTA `"Masuk ke Akun Sekarang"` kembali ke `/auth/login`.
- **Sub-Widget Modular:** `forgot_password_screen.dart`, `reset_password_form.dart`.

---

### 2.6 SCR-06: Aktivasi Undangan Worker (`/auth/invitation` / `/worker/activate`)
- **Tujuan:** Satu layar terpadu khusus bagi teknisi lapangan baru yang menerima tautan/token undangan dari bengkel mitra (menggabungkan pengisian profil lengkap & persetujuan SOP).
- **Data Input & Validasi UI:**
  | Field | Tipe | Wajib | Aturan |
  | :--- | :--- | :---: | :--- |
  | `token` | Text | Ya | Otomatis diekstrak bila menempel URL undangan penuh; tombol toggle tampil/sembunyi |
  | `password` | Password | Ya | Min 8 karakter |
  | `passwordConfirmation` | Password | Ya | Harus sama dengan `password` |
  | `displayName` | Text | Ya | Nama sesuai KTP (prefill dari preview undangan) |
  | `phone` | Telepon | Opsional | Prefill dari data undangan |
  | `gender` | Pilihan (`Laki-laki` / `Perempuan`) | Ya | Default `Laki-laki` |
  | `birthDate` | Date Picker | Ya | Tanggal lahir |
  | `sopAgreed` | Checkbox | Ya | Wajib dicentang (`"Setuju SOP Kerja & Etika Layanan SERVIO"`) |
- **Alur & Konten UI:**
  1. Setelah token dimasukkan/terisi, tampil kartu **"Undangan Teknisi Terverifikasi"** berisi nama bengkel pengundang, peran `"Teknisi Lapangan"`, email penerima tersamar, badge Kode Karyawan (`WRK-...`), dan kotak info **"Aturan 1 Bengkel Aktif"** (*Single Active Worker*).
  2. Setelah mengisi form & mencentang SOP, tekan **`Aktifkan Akun Teknisi`**.
  3. Tampil layar sukses → otomatis login/arahkan ke **Dashboard / Profil Worker**.
- **Sub-Widget Modular:** `worker_invitation_screen.dart`, `invitation_preview_card.dart`, `worker_activation_form.dart`.

---

## BAGIAN 3 — SPESIFIKASI LENGKAP ROLE CUSTOMER (HALAMAN, FITUR, DATA & FLOW)

### GRUP A — SHELL UTAMA, BERANDA & PEMILIH LOKASI

#### 3.1 CUST-01: Beranda Super-Home (`/`)
- **Akses & Bottom Bar:** Dapat dibuka **Tamu (Guest)** maupun **Customer Login** · **Telegram Bottom Bar Tampil (Tab 1: `Beranda`)**.
- **Konten UI yang Tampil (Urutan Atas ke Bawah):**
  1. **Shopee Top Header Bar (Sticky Glass):**
     - Search Bar (`"Cari servis AC, sparepart..."` → tap ke `/search`) dengan ikon **`📷`** di sisi kanan dalam search bar (tap ke **Tanya AI**).
     - Ikon **`🛒 Keranjang`** dengan badge merah jumlah item.
     - Ikon **`💬 Chat`** dengan badge merah jumlah pesan belum dibaca.
     - Baris kedua tipis: **`📍 Lokasi Aktif`** (mis. `"Jakarta Selatan (GPS Aktif) ▾"` — tap buka **CUST-02 Location Picker**).
  2. **Mode Guest Hero Banner (khusus jika masih Mode Tamu):** Kartu sapaan ringkas dengan tagline `"More Than Service, A Better Everyday."`, status jaminan Escrow & Garansi, serta CTA mini `"Masuk / Daftar"` dan `"Cara Kerja"`.
  3. **Kartu Wallet & Rewards Strip (ala GoPay Bar — khusus jika sudah Login):**
     - Sisi kiri: Ikon `logo_spay.png` + label **S-Pay Refund** + nominal `Rp xxx.xxx` + tombol mata sembunyikan saldo (tap ke `/spay`).
     - Sisi kanan: Ikon mahkota + **Servio Koin** (`4.250 Poin · Gold`) (tap ke `/loyalty`).
  4. **Grid 6 Kategori Besar Servio + Pelengkap (2x4 Icon-Cards ala Gojek):**
     - Baris 1: `Repair & Teknis` · `Rumah & Bangunan` · `Cleaning & Sanitasi` · `Maintenance`
     - Baris 2: `Lingkungan & Hama` · `Otomotif` · `Sparepart Asli` · `Semua Kategori`
  5. **Kartu Live Active Order (Kondisional — jika ada pesanan berjalan):**
     - Menampilkan nomor order, judul layanan/produk, badge status terkini (mis. `Teknisi Sedang OTW - 12 mnt`), dan tombol 1-tap `"Pantau Live"` → Detail Order / Live Tracker.
  6. **Banner Sorotan Diagnosa AI:** Kartu beraksen gradient lembut mengajak user cek keluhan dengan foto/video (`"Bingung rusaknya apa? Konsultasi AI sekarang"` → Tab `Tanya AI`) + mini **Uji AI Cepat** (input gejala 1 baris + 4 chip keluhan untuk mode Tamu).
  7. **Feed Katalog 2-Kolom (ala Shopee):**
     - Tab switcher: **`Jasa Terdekat`** | **`Sparepart Asli`** | **`Mitra Pilihan`**.
     - Link `"Lihat Semua >"` ke Katalog Jasa / Produk penuh.
     - Grid kartu `ServiceCard` / `ProductCard` / `ProviderCard` terurut berdasarkan jarak lokasi aktif.
- **Alur & State:** Pull-to-refresh; Shimmer Skeleton saat memuat lokasi/katalog; pesan info bila lokasi di luar cakupan layanan (CTA ganti lokasi).
- **Sub-Widget Modular:** `customer_home_screen.dart`, `home_wallet_loyalty_strip.dart`, `big_category_grid.dart`, `active_order_banner.dart`, `ai_promo_card.dart`, `home_catalog_feed.dart`, `service_card.dart`, `product_card.dart`, `provider_card.dart`.

#### 3.2 CUST-02: Location Picker Bottom Sheet (Dipanggil dari Header / Katalog / Checkout)
- **Akses & Bottom Bar:** Modal Bottom Sheet (`24dp` top radius + drag handle).
- **Konten & Fitur:**
  - Info batas jangkauan layanan maksimal **80 km** dari titik terpilih.
  - Tombol cepat **`Gunakan GPS Saat Ini`** (loading `"Mencari titik GPS..."` → update lokasi).
  - **Daftar Alamat Tersimpan (khusus Customer Login):** Kartu alamat (`label`, badge `Utama`, `recipientName`, `phone`, `addressLine`, `district`, `city`, `postalCode`) — tap langsung memilih alamat aktif.
  - **Tombol/Bagian `Tambah Alamat Baru` (Expandable):**
    - `label` (`Rumah` default, chips `Rumah | Kantor | Apartemen`), `recipientName`, `phone`.
    - **Cascading Wilayah:** Dropdown `Provinsi` → `Kota/Kabupaten` → `Kecamatan` → `Kelurahan` (memilih parent mereset child; memilih kecamatan auto-isi kode pos jika tersedia), `postalCode` (maks 6 digit), `streetAddress` (textarea), `rtRw` (opsional, maks 15 char), `landmark` (opsional).
    - Validasi: `city` & `streetAddress` wajib diisi sebelum simpan.
- **Sub-Widget Modular:** `location_picker_sheet.dart`, `address_cascading_form.dart`, `saved_address_mini_list.dart`.

---

### GRUP B — DISCOVERY, KATALOG, STOREFRONT & SMART DISCOVERY AI

#### 3.3 CUST-03: Direktori Kategori (`/categories`) & Detail Kategori (`/categories/[categoryId]`)
- **Bottom Bar:** Disembunyikan (Layar Fokus dengan tombol kembali).
- **Konten `/categories`:**
  - Badge `"Kategori Jasa Resmi Terverifikasi"` + banner pintasan `"Tanya Diagnosa AI"` + daftar kartu kategori (ikon `CategoryIconRenderer`, badge opsional `Paling Populer` / `Diskon Promo` / `Paket Rutin`, nama, deskripsi, chip subkategori klikable, tombol `"Buka Domain"`).
- **Konten `/categories/[categoryId]`:**
  - Header kategori + horizontal scrollable **Subcategory Filter Pills** (`Semua Subkategori (N)` + tiap subkategori) + banner AI + daftar `ServiceCard`.
  - Empty state khusus bila subkategori kosong dengan tombol reset filter.
- **Sub-Widget Modular:** `categories_screen.dart`, `category_detail_screen.dart`, `category_group_card.dart`.

#### 3.4 CUST-04: Katalog Jasa (`/services`) & Filter Bottom Sheet
- **Bottom Bar:** Disembunyikan.
- **Header & Kontrol:** Input pencarian dengan tombol hapus (`X`), pill Lokasi aktif, tombol **`Filter`**, tombol pintas **`Diagnosa AI`**.
- **Data Input Filter Bottom Sheet:**
  - `sort`: `Paling Relevan` | `Harga Terendah` | `Harga Tertinggi`.
  - Multi-select `Kategori` & `Subkategori` (tombol *Pilih Semua* / *Batalkan Semua*; memilih subkategori otomatis memilih induk kategorinya).
  - Tombol `Reset Semua`, `Batalkan`, `Terapkan Filter`.
- **Konten Kartu Jasa (`ServiceCard`):**
  - Foto layanan (fallback ikon kategori), badge `Tersedia Garansi` (jika aktif), badge survei (`Gratis Survei` / `Survei: Rp...` / `Survei Opsional`), badge jarak (`±X km`).
  - Pill kategori, judul layanan, nama provider + badge `Resmi` (tap ke Storefront Provider), estimasi durasi pengerjaan (`X - Y Jam/Menit`), rating gabungan (`"Belum ada penilaian"` jika 0), harga (`Mulai Dari` / `Rentang Biaya`), tombol `Detail`.
- **Sub-Widget Modular:** `services_catalog_screen.dart`, `service_filter_sheet.dart`, `active_filter_chips_bar.dart`.

#### 3.5 CUST-05: Detail Layanan Jasa (`/services/[serviceId]`)
- **Bottom Bar:** Disembunyikan (diganti **Sticky Bottom Action Bar**).
- **Konten UI yang Tampil:**
  1. Top bar: Tombol kembali, Share, ikon `Favorit` (toggle love), `💬 Chat Toko`.
  2. **Galeri Foto Hero** + strip thumbnail klikable, badge subkategori, durasi, & status biaya survei.
  3. **Judul & Reputasi:** Nama layanan, rating gabungan, jumlah pekerjaan selesai.
  4. **Box Harga & Survei:** Rentang/biaya layanan, status biaya survei (`Wajib Survei` vs `Opsional`), badge jaminan Escrow.
  5. **Kartu Provider Terverifikasi:** Avatar inisial, nama bengkel, kota, rating provider, status `"Buka Sekarang"` & jam operasional, tombol `Lihat Toko` (`/providers/[id]`) & `Chat Toko`.
  6. **Cek Cakupan Kota (`Dropdown Kota`):** Memilih kota dari daftar kota resmi → memperbarui status apakah layanan menjangkau kota tersebut (`Mitra Melayani` hijau vs `Di Luar Wilayah` merah yang menonaktifkan tombol pesan).
  7. **Deskripsi, SOP 4-Langkah Teknisi & Lingkup Pekerjaan:** Bagian `Termasuk`, `Biaya Terpisah`, & `Kebutuhan dari Pelanggan`.
  8. **Kartu Garansi Layanan:** `GARANSI AKTIF (X HARI)` + nama garansi, cakupan, pengecualian, dan syarat klaim.
  9. **Ulasan Terverifikasi:** Skor rata-rata, bar distribusi bintang `5 → 1`, kartu Reputasi Provider, daftar ulasan pelanggan (nama, tanggal order, tanggal ulasan, bintang, komentar, foto, balasan resmi provider).
  10. **Sparepart Terkait (Kondisional):** Scroll horizontal kartu produk terkait.
  11. **Sticky Bottom Bar:** Tombol `Chat` + tombol utama **`Pesan Layanan Sekarang`** (jika Guest, arahkan login dulu; jika Login, ke **CUST-11 Booking Wizard**).
- **Sub-Widget Modular:** `service_detail_screen.dart`, `service_media_carousel.dart`, `service_city_coverage_box.dart`, `service_sop_scope_card.dart`, `reviews_distribution_section.dart`.

#### 3.6 CUST-06: Katalog Produk & Sparepart (`/products`)
- **Bottom Bar:** Disembunyikan.
- **Konten & Fitur:** Search bar, tombol Filter (Sort `Populer / Termurah / Termahal` + Kategori/Subkategori/Merek), filter jarak radius toko (maks 80km dari lokasi aktif), banner profil toko jika memfilter 1 toko (`Lihat Semua Toko`), daftar toko yang cocok saat search, grid 2-kolom `ProductCard` (foto, badge stok `Habis / Sisa X / Siap`, badge garansi, judul, nama toko + jarak, tag kompatibilitas, `{N} Varian · {Merek}`, rating, rentang harga, tombol `+ Keranjang`), serta seksi `"Rekomendasi dari Toko Lainnya"`.
- **Sub-Widget Modular:** `products_catalog_screen.dart`, `product_filter_sheet.dart`, `selected_merchant_banner.dart`.

#### 3.7 CUST-07: Detail Produk (`/products/[productId]`)
- **Bottom Bar:** Disembunyikan (diganti **Sticky Bottom Action Bar Mobile**).
- **Konten & Interaksi:**
  1. **Carousel Foto 2-Arah:** Menggabungkan foto `GENERAL` diikuti foto `VARIANT` (tag `Foto Varian: {nama}`, counter `1/N`, strip thumbnail). Mengetuk chip varian menggeser foto ke varian terkait; menggeser ke foto varian otomatis memilih varian tersebut.
  2. **Header Produk & Stok Dinamis:** Kategori, Merek, Judul, harga & sisa stok dinamis sesuai varian terpilih (atau rentang harga & total stok).
  3. **Kartu Toko Merchant:** Nama toko, kota, jarak, rating toko, tap ke Storefront Merchant.
  4. **Box Cek Ketersediaan Pengiriman:** Menampilkan status pengiriman ke lokasi aktif (`Pengiriman Tersedia` hijau vs `Di Luar Jangkauan Radius` merah + tombol `Ubah Alamat`).
  5. **Pemilih Varian & Kompatibilitas Teknis:** Chip varian + daftar kecocokan perangkat/kendaraan untuk varian terpilih.
  6. **Deskripsi, Spesifikasi & Garansi Produk:** Penjelasan produk, cakupan & pengecualian garansi barang (atau proteksi retur platform).
  7. **Ulasan Terverifikasi & Produk Terkait:** Skor + bar distribusi 5→1 + daftar ulasan & balasan toko; tab produk terkait (`Semua | Toko Ini | Merchant Lain`).
  8. **Sticky Bottom Bar & Bottom Sheet Varian:**
     - Bar bawah: Ikon `Toko`, `Chat Toko`, `Keranjang` (badge), serta tombol `+ Keranjang` & `Beli Langsung` (atau `Ubah Alamat` jika di luar jangkauan).
     - Menekan `+ Keranjang` atau `Beli Langsung` membuka **Bottom Sheet Pilih Varian & Kuantitas** (`1..stock`) → tambah ke state Keranjang + toast sukses / langsung ke **CUST-17 Checkout**.
- **Sub-Widget Modular:** `product_detail_screen.dart`, `product_variant_carousel.dart`, `product_delivery_status_box.dart`, `product_variant_picker_sheet.dart`.

#### 3.8 CUST-08: Storefront Provider (`/providers/[providerId]`) & Merchant (`/merchants/[merchantId]`)
- **Bottom Bar:** Disembunyikan.
- **Konten UI Bersama (Hero Gelap + Tab Etalase):**
  - Hero: Tombol kembali, badge `Mitra Terverifikasi` / `Suku Cadang 100% Asli` / `Escrow`, avatar toko, nama, alamat lengkap, jarak GPS, jam operasional, skor reputasi (tap langsung pindah ke Tab Ulasan), tombol **`Bagikan Toko`** & **`Hubungi Toko`** (modal kontak/chat).
  - Kontrol Tab: **`Katalog Layanan` / `Katalog Produk`** vs **`Reputasi & Ulasan`**.
  - Di Tab Katalog: Search internal toko, chip kategori etalase, toggle `Hanya Layanan Aktif` / `Stok Ready Saja`, sort (`Unggulan | Termurah | Termahal`), grid layanan/produk toko, serta 3 kartu jaminan layanan/keaslian.
- **Sub-Widget Modular:** `provider_storefront_screen.dart`, `merchant_storefront_screen.dart`, `storefront_hero_header.dart`, `storefront_reputation_tab.dart`.

#### 3.9 CUST-09: Pencarian Terpadu (`/search`)
- **Bottom Bar:** Disembunyikan.
- **Konten & Filter:** Search bar + clear, sort (`Direkomendasikan | Termurah | Termahal | Rating Tertinggi`), 4 Tab hasil dengan jumlah live (`Semua Hasil | Jasa Servis | Produk & Suku Cadang | Mitra Bengkel`), Filter Bottom Sheet (**Domain**, **Mode Pelaksanaan** `Semua/Home Service/Workshop`, **Rating Minimum** `0/4.0/4.5/4.8`, **Slider Batas Harga Maks** `Rp50.000 – Rp3.000.000` + `Reset`), hasil campuran `ServiceCard`, `ProductCard`, & `ProviderCard`.
- **Sub-Widget Modular:** `unified_search_screen.dart`, `search_filter_sheet.dart`.

#### 3.10 CUST-10: Tab `Tanya AI` — Smart Discovery AI (`/smart-discovery`)
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 2: `Tanya AI`)** *(untuk user login; untuk Guest tampil pratinjau + tombol Login/Daftar)*.
- **Data Input & Batasan:**
  - `inputMessage` (text keluhan) + 4 chip gejala cepat (*"AC tidak dingin & menetes air"*, *"Listrik MCB sering turun"*, *"Kulkas atas dingin bawah tidak"*, *"Servis berkala mobil"*).
  - Upload **Foto** (galeri/kamera, multiple) & **Video pendek** (simulasi ekstrak 2–4 keyframe; maks total **8 lampiran** per giliran chat).
  - Tombol `"Konsultasi Baru"` (reset percakapan).
- **Konten UI Respon Terstruktur AI:**
  - Header diagnosa (`deviceCategory`, badge urgensi `TINGGI` / `SEDANG` / `RUTIN`).
  - Ringkasan Analisa (`summary`), Daftar Dugaan Penyebab (`causes[]`), Langkah Solusi (`solutions[]`), **Box Peringatan Keselamatan K3 (`safetyWarning`)**.
  - Pertanyaan Klarifikasi + **Quick Reply Chips** klikable.
  - Kartu **Rekomendasi Jasa** (`Pesan Sekarang` → langsung ke Booking Wizard dengan layanan terisi) & **Rekomendasi Sparepart** (`Lihat Produk` → ke Detail Produk).
  - Tombol feedback **`Membantu 👍`** / **`Kurang Tepat 👎`**.
- **Sub-Widget Modular:** `ai_discovery_screen.dart`, `ai_message_bubble.dart`, `ai_structured_result_card.dart`, `ai_attachment_picker_bar.dart`, `ai_guest_gate_card.dart`.

---

### GRUP C — PEMESANAN JASA (`05B`), TRACKING, QUOTATION, PROOF & COMPLETION

#### 3.11 CUST-11: Daftar Booking (`/bookings`) & Wizard Booking 4-Langkah (`/bookings/new`)
- **Bottom Bar:** Disembunyikan.
- **`/bookings`:** Filter tab (`Semua | Menunggu Konfirmasi | Dikonfirmasi | Selesai`), daftar kartu booking + tombol `"Booking Baru"`.
- **Wizard `/bookings/new` (4 Langkah dengan Progress Bar):**
  - **Langkah 1 — Layanan, Keluhan & Media:**
    - Ringkasan layanan terpilih (dari detail jasa / AI / logbook).
    - Input `brand` (text, **wajib**, min 2 karakter).
    - Input `issueDetails` (textarea, **wajib**, min 5 karakter).
    - Upload Lampiran Foto/Video (`UploadDropzone`, **opsional**, maks **5 file**, ukuran maks **10 MB**/file).
  - **Langkah 2 — Lokasi & Evaluasi Cakupan:**
    - Pilih alamat dari Buku Alamat (modal) atau edit `street` (**wajib**, min 5 karakter) & `notes` (opsional); `city` tampil otomatis.
    - Menampilkan status cakupan jarak bengkel (`TERJANGKAU` hijau vs `DI LUAR AREA` merah).
  - **Langkah 3 — Jadwal Kunjungan:**
    - Pilihan `scheduleMode`: **`SEKARANG`** vs **`NANTI`** (**wajib**).
    - Jika `NANTI`: Date Picker (`>= hari ini`), pemilih jam 24h (`00–23` & `00–59`), plus 12 chip waktu populer (`08:00`–`20:00`).
  - **Langkah 4 — Ringkasan Biaya, Bayar Survei & Persetujuan:**
    - Rincian biaya survei/diagnosa (`Rp 0` jika gratis, atau nominal biaya survei) & biaya platform (`Rp 0`).
    - Jika biaya survei > 0: wajib pilih metode bayar (`QRIS | BCA_VA | MANDIRI_VA | BRI_VA | BNI_VA`).
    - Checkbox `termsAccepted` (**wajib dicentang**).
    - Tekan **`Konfirmasi & Buat Pesanan`** → membuat order dummy baru & pindah ke **CUST-13 Detail Order Jasa**.
- **Sub-Widget Modular:** `bookings_list_screen.dart`, `booking_wizard_screen.dart`, `wizard_step1_issue.dart`, `wizard_step2_location.dart`, `wizard_step3_schedule.dart`, `wizard_step4_summary.dart`.

#### 3.12 CUST-12: Tab `Pesanan` Hub (`/orders`)
- **Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 3: `Pesanan`)**.
- **Konten & Fitur:**
  - Header `"Pesanan Saya"` + tombol pintas kanan atas **`Garansi & Klaim`** (`/warranties`).
  - Toggle Domain: **`Pesanan Jasa`** vs **`Pesanan Barang`**.
  - **Tab Status Jasa (6 Tab):** `Belum Bayar` | `Menunggu Jadwal` | `Berlangsung` | `Selesai` | `Batal` | `Penilaian` (dengan subfilter `Semua | Belum Diulas | Sudah Diulas`).
  - **Tab Status Barang (7 Tab):** `Belum Bayar` | `Diproses` | `Dikirim` | `Tiba` | `Selesai` | `Batal` | `Penilaian` (dengan subfilter `Semua | Belum Diulas | Sudah Diulas`).
  - Tiap kartu menampilkan nomor order, status badge, thumbnail, judul, info mitra/teknisi, harga, dan tombol aksi cepat kontekstual (Bayar, Lacak, Setujui Harga, Konfirmasi Selesai, Beri Ulasan, Lihat Kwitansi).
- **Sub-Widget Modular:** `orders_hub_screen.dart`, `service_order_card.dart`, `product_order_card.dart`, `order_status_tabs.dart`.

#### 3.13 CUST-13: Detail Order Jasa `05B` (`/orders/[orderId]`)
- **Bottom Bar:** Disembunyikan (Layar Fokus).
- **25 Sub-Status dalam 5 Status Utama yang Didukung:**
  - `PENDING_PAYMENT`: `DIAGNOSIS_PENDING`, `EXECUTION_PENDING`, `PAYMENT_OVERDUE`
  - `SCHEDULED`: `UNASSIGNED`, `ASSIGNED_PENDING`, `WORKER_ACCEPTED`, `RESCHEDULE_PROPOSED`
  - `IN_PROGRESS`: `WORKER_OTW`, `WORKER_ARRIVED`, `DIAGNOSING`, `WAITING_CUSTOMER_CONSENT`, `IN_PERSON_CONSENT_RECORDED`, `PRICE_APPROVED`, `EXECUTING`, `WORK_FINISHED`, `WAITING_WORKER_CLOSE_VISIT`, `VISIT_CLOSED`, `AWAITING_CUSTOMER_CONFIRMATION`
  - `COMPLETED`: `COMPLETED_NORMAL`, `AUTO_COMPLETED_72H`
  - `CANCELLED`: `CANCELLED_BEFORE_OTW`, `CANCELLED_DIAGNOSIS_UNPAID`, `CANCELLED_PRICE_REJECTED`, `CANCELLED_SPAREPART_UNAVAILABLE`, `CANCELLED_REMOTE_TIMEOUT`, `CANCELLED_OPERATIONAL_FAILURE`, `CANCELLED_PROVIDER_REJECTED`
- **Konten UI yang Tampil:**
  1. Top bar: Tombol kembali, `#orderNumber`, status pill, tombol `Chat Provider` & `Chat Teknisi`.
  2. **Banner 14 Tahap Siklus Servis:** Stepper horizontal dapat diperluas (`Stage 1..14`).
  3. **Panel Status Hero Dinamis:** Menampilkan judul status, warna semantik, pihak penanggung jawab saat ini, langkah berikutnya, tenggat waktu (*countdown*), dan tombol aksi utama & sekunder (mis. `Bayar Sekarang`, `Lacak Teknisi`, `Tinjau & Setujui Diagnosa`, `Konfirmasi Pekerjaan Selesai`, `Pesan Ulang Bebas Survei`, `Ajukan Garansi`, `Beri Ulasan`).
  4. **Kartu Teknisi Bertugas** (muncul setelah diterima teknisi: avatar, nama, rating, tombol `Chat` & `Telepon`).
  5. **Kartu Hasil Diagnosa & Rincian Biaya** (temuan, akar masalah, tindakan kerja, sparepart + label sumber, total biaya).
  6. **Kartu Bukti Pekerjaan & Pengujian** (foto *Before–After* klikable zoom, ringkasan kerja, hasil pengujian).
  7. **Timeline 8-Langkah & Riwayat Aktivitas**.
  8. **Rincian Pembayaran Penuh** (`biaya survei`, `biaya jasa`, `sparepart bengkel`, `potongan/penyesuaian`, `grand total`, status lunas).
  9. **Info Alamat, Jadwal, Layanan & Keluhan Awal** (termasuk foto keluhan).
- **Modal / Bottom Sheet Interaktif Terintegrasi:**
  1. **Tinjauan Diagnosa (`DiagnosisReviewModal`):** Lihat temuan, foto kerusakan, rincian jasa & sparepart → pilih **`Setujui Biaya`**, **`Tolak Diagnosa`** (wajib isi `rejectReason`), atau **`Ubah Sumber Sparepart`**.
  2. **Pemilih Sumber Sparepart (`SparepartSourceModal`):** Per item sparepart dapat diubah sumbernya antara `Dari Bengkel Provider`, `Beli di Toko SERVIO`, atau `Milik Pelanggan Sendiri (Rp 0)`.
  3. **Konfirmasi Penyelesaian (`ConfirmServiceCompletionModal`):** Checklist verifikasi unit berfungsi normal sebelum menekan konfirmasi selesai & melepas Escrow.
  4. **Ringkasan Order Lengkap (`CompleteOrderSummaryModal`):** Multi-tab `Semua` + Bagian `A..I` dokumentasi lengkap order.
  5. **Riwayat Aktivitas (`OrderActivityHistoryModal`):** Log kronologis + langkah mendatang.
  6. **Booking Lanjutan (`FollowUpOrderDraftModal`):** Muncul saat `CANCELLED_SPAREPART_UNAVAILABLE` (bebas biaya diagnosa Rp 0, pilih tanggal & slot, 2 checkbox wajib).
  7. **Modal Batalkan Order** (input alasan pembatalan), **Modal Simulasi Pembayaran QRIS/VA**, **Modal Klaim Garansi**, & **Modal Ulasan**.
- **Sub-Widget Modular:** `service_order_detail_screen.dart`, `service_stage_banner.dart`, `current_order_status_panel.dart`, `service_timeline_card.dart`, `diagnosis_review_sheet.dart`, `sparepart_source_sheet.dart`, `confirm_completion_sheet.dart`, `complete_summary_sheet.dart`, `follow_up_booking_sheet.dart`, `service_payment_sheet.dart`.

#### 3.14 CUST-14: Live Tracking Teknisi (`/tracking/service/[orderId]`)
- **Bottom Bar:** Disembunyikan.
- **Konten & Fitur:** Ilustrasi peta rute interaktif (pin tujuan rumah + posisi teknisi bergerak simulasi), kartu status perjalanan (`OTW`, `Dekat Lokasi`, `Tiba`), estimasi waktu tiba (`ETA menit`) & jarak (`km`), tombol **`Salin Link Tracking`**, tombol **`Chat Teknisi`**, serta fallback warning bila sesi pelacakan belum aktif.
- **Sub-Widget Modular:** `live_service_tracking_screen.dart`, `simulated_route_map_card.dart`.

#### 3.15 CUST-15: Halaman Pendukung Siklus Jasa (Quotation, Proof, Completion, Payment Jasa)
- **Tinjauan Kuotasi (`/quotations/[quotationId]`):** Timer validitas 2 jam (`CountdownTimerPill`), ringkasan survei, tabel rincian tenaga/material/survei, potongan biaya survei (`surveyFeeDeduction`), tombol `Terima Kuotasi`, atau `Tolak / Negosiasi` (sheet dengan input `negoNote`).
- **Tinjauan Bukti Pekerjaan (`/proof/[orderId]`):** Filter foto `Semua | Before | After`, tabel parameter hasil uji (`parameter`, `nilai`, `standar`), checklist SOP, tombol `Setujui Bukti` → ke Completion, atau `Minta Revisi` (dialog + input catatan revisi).
- **Konfirmasi Penyelesaian & Pelepasan Escrow (`/completion/[orderId]`):** Timer hitung mundur auto-release escrow (`23:41`), penjelasan perlindungan Escrow, tombol **`Konfirmasi Pekerjaan Selesai`** (ke Ulasan) dan **`Laporkan Kendala / Komplain`** (ke Mediasi).
- **Pembayaran Jasa (`/payments/[paymentId]`):** Pilihan metode (`QRIS`, `BCA VA`, `Mandiri VA`, `GoPay`), timer `30 menit` (`1800 detik`), nomor VA + tombol salin atau tampilan QRIS, rincian `PriceBreakdown`, tombol **`Cek Status Pembayaran`** (animasi loading simulasi → status lunas).
- **Sub-Widget Modular:** `quotation_review_screen.dart`, `proof_review_screen.dart`, `service_completion_screen.dart`, `service_payment_screen.dart`.


---

### GRUP D — KERANJANG, CHECKOUT, ORDER BARANG (`05A`), PENGIRIMAN & S-PAY

#### 3.16 CUST-16: Keranjang Belanja (`/cart`)
- **Akses & Bottom Bar:** Dibuka dari ikon `🛒` pada Top Header · **Bottom Bar Disembunyikan** (diganti Sticky Checkout Bar).
- **Konten & Fitur:**
  - Item dikelompokkan berdasarkan **Toko Merchant (`CartStoreGroup`)**.
  - Checkbox **`Pilih Semua`**, checkbox per toko, dan checkbox per item.
  - Stepper jumlah `-` / `+` (dibatasi `1..stock` produk) & tombol ikon Hapus item.
  - Per item tampil: thumbnail, judul produk, nama varian, harga satuan, info sisa stok, badge keterkaitan layanan (jika ada), serta subtotal per toko.
  - Sticky Bottom Bar: Total item terpilih, Total harga (`TabularFigures`), dan tombol **`Checkout (N)`** → ke **CUST-17**.
  - Empty State: Ilustrasi keranjang kosong + tombol `"Belanja Sparepart"`.
- **Sub-Widget Modular:** `cart_screen.dart`, `cart_merchant_group_card.dart`, `cart_item_row.dart`, `cart_sticky_summary_bar.dart`.

#### 3.17 CUST-17: Multi-Merchant Checkout Produk (`/checkout/products`)
- **Bottom Bar:** Disembunyikan (Sticky Bayar Bar di bawah).
- **Data Input & Konten:**
  1. **Kartu Alamat Pengiriman (Wajib):** Menampilkan penerima, nomor telepon, alamat lengkap, kota; tombol `Ubah` membuka Bottom Sheet Pilih/Edit Alamat.
  2. **Kartu Per Merchant:** Daftar item yang di-checkout, pilihan kurir & ongkir berbasis jarak (`MERCHANT_DELIVERY` / `GOSEND`), serta input opsional **`Catatan untuk Toko`** (`merchantNotes[merchantId]`).
  3. **Pemilih Metode Pembayaran (`selectedChannelCode`, Wajib):** Pilihan channel (`QRIS`, `VA_BCA`, `VA_MANDIRI`, `VA_BRI`, `VA_BNI`, `VA_PERMATA`).
  4. **Kartu Rincian Biaya:** Subtotal barang, Total ongkos kirim, Biaya layanan pelanggan, Biaya payment gateway, Pajak, dan **Grand Total**.
  5. **Tombol `Buat Pesanan & Bayar`:** Membuat Checkout Group baru di state lokal, menghapus item terpilih dari keranjang, dan mengarahkan ke **CUST-18**.
- **Sub-Widget Modular:** `product_checkout_screen.dart`, `checkout_address_card.dart`, `checkout_merchant_card.dart`, `payment_channel_selector_sheet.dart`.

#### 3.18 CUST-18: Pembayaran Produk (`/payments/products/[paymentId]`)
- **Bottom Bar:** Disembunyikan.
- **Status Pembayaran:** `PENDING` | `PAID` | `EXPIRED` | `CANCELLED` | `FAILED`.
- **Konten & Interaksi:**
  1. **Saat `PENDING`:**
     - Dua timer hitung mundur: batas checkout **6 jam** & masa berlaku QRIS/VA.
     - Panel Instruksi Pembayaran: QR Code `QRIS` (+ tombol `Buat Ulang QR`), Nomor VA + tombol `Salin`, atau Kode Biller & Bill Key Mandiri.
     - Ringkasan alokasi per merchant, daftar barang, & rincian total biaya.
     - 3 Aksi: **`Ganti Metode Pembayaran`** (Bottom Sheet), **`Cek Status Pembayaran`** (simulasi berubah menjadi `PAID`), dan **`Batalkan Pesanan`** (konfirmasi → status `CANCELLED`).
  2. **Saat `PAID`:** Layar konfirmasi pembayaran berhasil + tombol `"Lihat Pesanan Saya"` & `"Lihat Kwitansi"`.
- **Sub-Widget Modular:** `product_payment_screen.dart`, `payment_instruction_panel.dart`, `payment_success_view.dart`.

#### 3.19 CUST-19: Detail Order Barang `05A` (`/orders/products/[orderId]`)
- **Bottom Bar:** Disembunyikan.
- **Siklus Status Kanonis:** `CREATED` → `PAYMENT_PENDING` → `CONFIRMED` → `PROCESSING` → `PACKED` → `DELIVERING` → `DELIVERED` → `COMPLETED` | `CANCELLED`.
- **Konten UI yang Tampil:**
  - Header nomor order & badge status, timer batas bayar **6 jam** (bila belum bayar; lewat 6 jam tampil sebagai `CANCELLED / EXPIRED`), timeline horizontal status barang, kartu alamat pengiriman, daftar produk & subtotal per toko, blok info pengiriman (`GoSend` / `Kurir Toko`, nama kurir, telepon, nomor resi, jarak), **Galeri Proof of Delivery (POD) 4-Foto + Lightbox Zoom**, rincian harga penuh (`itemsSubtotal`, `shippingFee`, `customerServiceFee`, `customerTax`, `totalAmount`), & banner status refund (jika dibatalkan/retur).
- **9 Modal / Bottom Sheet Terintegrasi:**
  1. `CancelUnpaidCheckoutModal` — untuk status `CREATED` / `PAYMENT_PENDING` (alasan pembatalan seluruh grup checkout).
  2. `CancelConfirmedModal` — untuk status `CONFIRMED` (pembatalan langsung refund 100%, pilih alasan + catatan).
  3. `RequestCancellationModal` — untuk status `PROCESSING` (pengajuan batal ke toko, info SLA respon toko 12 jam operasional).
  4. `ConfirmDeliveredModal` — untuk status `DELIVERED` (konfirmasi penerimaan barang sebelum auto-complete 48 jam).
  5. `ReceiptModal` — tampilan kwitansi resmi pembayaran.
  6. `TrackingModal` — ringkasan checkpoint pengiriman + link ke **CUST-20**.
  7. `ProductReturnModal` — form pengajuan retur barang (`pilih item`, `returnQuantity` parsial/penuh, `chosenSolution`: `REFUND | REPLACEMENT`, `selectedReason`, `description` min 10 char, maks 3 foto).
  8. `WarrantyClaimModal` — form pengajuan klaim garansi barang.
  9. `OrderReviewModal` — form ulasan & rating saat `COMPLETED`.
- **Sub-Widget Modular:** `product_order_detail_screen.dart`, `pod_gallery_card.dart`, `product_order_action_sheets.dart`, `product_return_sheet.dart`.

#### 3.20 CUST-20: Tracking Pengiriman Barang (`/tracking/shipment/[shipmentId]`)
- **Bottom Bar:** Disembunyikan.
- **Konten UI:** Nama/metode kurir, nomor resi + tombol salin, badge status terkini, kartu POD penerima (jika sudah tiba: nama penerima, foto bukti, catatan, waktu tiba), dan timeline manifest perjalanan kronologis.
- **Sub-Widget Modular:** `shipment_tracking_screen.dart`, `shipment_manifest_timeline.dart`.

#### 3.21 CUST-21: Dompet Refund S-Pay (`/spay`)
- **Bottom Bar:** Disembunyikan.
- **Aturan Bisnis Penting (Refund-Only Ledger):** S-Pay Customer **khusus menampung dana pengembalian (refund)** dari pembatalan pesanan atau klaim After-Sales, serta **penarikan ke rekening bank** (min Rp 20.000). **Tidak ada fitur Top-Up dan tidak dipakai untuk membayar checkout.**
- **Konten UI yang Tampil:**
  - Banner info atas berwarna Sky menjelaskan sifat *Refund-Only* + `logo_spay.png`.
  - Kartu Saldo Hero: `Saldo Refund Tersedia` (`TabularFigures`), tombol mata sembunyikan saldo, info saldo terkunci (`withdrawalLocked`), tombol **`Tambah Rekening`** & **`Cairkan Refund`** (aktif bila saldo `>= Rp 20.000`).
  - 3 KPI Ringkas: `Saldo Dapat Ditarik`, `Refund Dalam Proses`, `Rekening Terdaftar`.
  - **4 Tab Konten:**
    1. `Riwayat Refund`: Status (`PENDING | PROCESSING | SUCCEEDED | FAILED | REVERSED`), sumber (`AFTER_SALES` vs `Pembatalan Order`); tap membuka **Bottom Sheet Detail Refund** (timeline proses + link ke detail order/garansi terkait).
    2. `Riwayat Mutasi Saldo`: Daftar mutasi kredit/debit (`+/- Rp`) beserta saldo akhir (`balanceAfter`).
    3. `Rekening Bank`: Daftar rekening (`PENDING_VERIFICATION | VERIFIED | REJECTED`), tombol simulasi **`Verifikasi Rekening`** pada rekening pending.
    4. `Riwayat Pencairan`: Status (`REQUESTED | PROCESSING | SUCCEEDED | FAILED | REJECTED`), rincian biaya admin transfer BI-FAST & nominal bersih diterima.
- **2 Modal / Bottom Sheet Input:**
  1. **Tambah Rekening Bank:** `bankName` (`BCA | MANDIRI | BRI | BNI | CIMB | BSI | PERMATA`), `accountNumber` (wajib angka), `accountHolderName` (wajib isi).
  2. **Pencairan Dana (2 Tahap):**
     - Input `withdrawAmount` (`number`, min `20.000`, maks saldo tersedia, plus 4 chip cepat `20rb | 50rb | 100rb | Tarik Semua`).
     - Pilih rekening berstatus `VERIFIED`.
     - Tahap 1: Tekan **`Hitung Estimasi Biaya Transfer`** → tampil rincian biaya admin & dana bersih.
     - Tahap 2: Tekan **`Ajukan Pencairan Dana`** → simulasi masuk daftar riwayat pencairan.
- **Sub-Widget Modular:** `spay_wallet_screen.dart`, `spay_balance_hero_card.dart`, `spay_tabs_section.dart`, `add_bank_account_sheet.dart`, `spay_withdraw_sheet.dart`, `refund_detail_sheet.dart`.

---

### GRUP E — NOTIFIKASI, CHAT, AFTER-SALES & AKUN HUB (SHOPEE STYLE)

#### 3.22 CUST-22: Tab `Notif` (`/notifications`)
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 4: `Notif`)**.
- **Konten & Fitur:**
  - Header `"Notifikasi"` + tombol `"Tandai Semua Dibaca"` (menghilangkan badge unread di Bottom Bar).
  - **4 Filter Pill Atas:** `Semua` | `Update Pesanan` | `Garansi & S-Pay` | `Perawatan & Promo`.
  - Daftar kartu notifikasi (indikator titik belum dibaca, ikon kategori, judul, ringkasan, timestamp relatif):
    - *Update Pesanan:* Teknisi terima tugas, OTW, tiba, **rincian diagnosa butuh persetujuan**, tagihan lunas, paket dikirim/tiba → tap menuju Detail Order.
    - *Garansi & S-Pay:* Progres klaim, peringatan SLA 72 jam, refund masuk S-Pay, pencairan berhasil → tap ke Garansi atau S-Pay.
    - *Perawatan & Promo:* Pengingat aset jatuh tempo servis, koin akan kedaluwarsa, voucher baru → tap ke Maintenance atau Loyalty.
- **Sub-Widget Modular:** `customer_notifications_screen.dart`, `notification_filter_pills.dart`, `notification_item_card.dart`.

#### 3.23 CUST-23: Chat Realtime UI (`/chat` & `/chat/[conversationId]`)
- **Akses & Bottom Bar:** Dibuka dari ikon `💬` pada Top Header / halaman Detail → **Bottom Bar Disembunyikan** saat masuk Ruang Chat.
- **Konten & Fitur `/chat` (Inbox & Room):**
  - **Daftar Inbox:** Header `"Obrolan Pelanggan"` + pill `Live`, search box (cari nama partner / isi pesan), 4 tab filter (`Semua | Pesanan | Katalog | Garansi`), item obrolan (avatar inisial + dot online, `partnerName`, badge role `Teknisi Lapangan (+ Naungan) | Provider Jasa | Merchant Toko`, pesan terakhir, jam, badge unread).
  - **Ruang Obrolan Aktif:**
    - Header: Tombol kembali, avatar & online dot, nama partner, badge role, info mitra naungan.
    - Banner peringatan keamanan (`"Jangan bagikan PIN/Password atau transfer di luar sistem Servio"`).
    - **Floating Context Bar** (bila dibuka dari Detail Jasa/Produk/Order/Garansi): mendukung 6 jenis kartu konteks (`catalog_barang`, `catalog_jasa`, `order_barang`, `order_jasa`, `warranty_barang`, `warranty_jasa`) dengan tombol `Lihat`, `Kirim Kartu Ini`, & tutup `X`.
    - Feed Pesan: Bubble kanan (pengirim) & kiri (lawan bicara), preview `InteractiveContextCard` klikable, preview gambar klikable (Lightbox), jam + indikator status (`pending` jam, `sent` ✓, `delivered` ✓✓ abu, `read` ✓✓ hijau).
    - Composer Bar: Tombol lampiran **Galeri Foto**, tombol **Kamera Langsung** (`CameraCaptureSheet` dengan switch depan/belakang & preview ambil ulang), input teks + 4 chip template cepat (untuk chat order), dan tombol Kirim.
- **Sub-Widget Modular:** `chat_inbox_screen.dart`, `chat_room_screen.dart`, `chat_context_card.dart`, `chat_message_bubble.dart`, `camera_capture_sheet.dart`.

#### 3.24 CUST-24: Pusat Garansi & After-Sales (`/warranties` & `/warranties/[warrantyId]`)
- **Bottom Bar:** Disembunyikan.
- **Halaman Hub `/warranties`:**
  - 4 KPI Klikable: `Garansi Aktif`, `Pengajuan Berjalan`, `Butuh Respon Anda`, `Riwayat Garansi`.
  - **3 Tab Utama:**
    1. `Garansi Aktif`: Filter `Semua | Jasa Servis | Produk & Barang` + search; kartu menampilkan foto item, masa aktif garansi, tombol `Chat Provider/Toko`, `Lihat Sertifikat`, dan `Ajukan Klaim Garansi`. *(Aturan: 1 transaksi aktif maksimal 1 klaim berjalan; setelah diklaim pindah ke Tab 2).*
    2. `Sedang Diajukan`: Filter + search; indikator **SLA 72 Jam** (jika lewat → tombol `"Laporkan ke Dukungan"`), progres bar adaptif 4-langkah (Refund) atau 6-langkah (Rework/Replacement), tombol aksi kontekstual (`Setujui / Tolak Tawaran Alternatif`, `Konfirmasi Unit Diterima`), & tombol `Lihat Detail & Timeline Alur`.
    3. `Riwayat Garansi`: Filter kategori + subfilter `Semua | Selesai Diklaim | Kedaluwarsa Alami`.
  - **Input `WarrantyClaimModal` (Bottom Sheet):** `claimedQuantity` (jika qty > 1), `selectedReason` (dropdown preset jasa/produk), `description` (`textarea`, min **10 karakter**), `chosenSolution` (`REPLACEMENT | REWORK | REFUND`), `evidencePreviews` (upload foto maks **4 gambar**).
- **Halaman Detail `/warranties/[warrantyId]`:**
  - Info sertifikat garansi & fakta pesanan asal (teknisi/diagnosa/toko), **`ClaimProgressTimeline`** horizontal interaktif (ketuk titik tahap menampilkan popover aktor, waktu, & catatan), galeri bukti + Lightbox, form **`Kirim Bukti Tambahan`** (`additionalEvidenceText`), modal **`Setujui/Tolak Solusi Alternatif`** (`ACCEPT/DECLINE` + alasan), modal **`Lapor Masalah`**, modal **`Isi Data & Resi Pengiriman Retur Fisik`** (`courierName` wajib, `trackingNumber`, `claimedFee`, referensi struk, catatan), rincian refund / tracking GoSend replacement / rework job, dan tombol **`Konfirmasi Selesai`**.
- **Sub-Widget Modular:** `warranties_hub_screen.dart`, `warranty_detail_screen.dart`, `warranty_claim_sheet.dart`, `claim_progress_timeline.dart`, `return_shipping_form_sheet.dart`.

#### 3.25 CUST-25: Retur Barang (`/returns/new` & `/returns/[returnId]`)
- **Bottom Bar:** Disembunyikan.
- **Pengecekan Kelayakan Retur (`/returns/new`):**
  - Input: `orderId`, `orderItemId`, `quantity` (`>= 1`), `reason` (`DEFECTIVE | DAMAGED | WRONG_ITEM | WRONG_VARIANT | MISSING_ITEM | NOT_AS_DESCRIBED | CUSTOMER_CHANGED_MIND | OTHER`), `conditionClaim` (`DEFECTIVE_MANUFACTURE | DAMAGED_TRANSIT | UNOPENED_SEALED | OPENED_UNUSED | USED`), `customReasonText` (bila `OTHER`), preview solusi (`EXCHANGE | REFUND`), checkbox `hasUnboxingVideo`.
  - Output: Kartu hasil kelayakan (`ELIGIBLE | PARTIALLY_ELIGIBLE | NOT_ELIGIBLE | REQUIRES_REVIEW | RETURN_WINDOW_EXPIRED`), sisa jendela hari retur, kuota dapat diretur, syarat bukti fisik, dan saran pengalihan ke Garansi Produk bila memenuhi syarat.
- **Detail Pengiriman Retur (`/returns/[returnId]`):**
  - Status (`REQUESTED | APPROVED | WAITING_RETURN | RETURN_SHIPPED | ITEM_RECEIVED | INSPECTION | RESOLVED | REJECTED`), alamat gudang QC + tombol `Salin Alamat`, form input pengiriman balik (`courierName` wajib, `trackingNumber` wajib), hasil inspeksi QC, & status pengembalian dana.
- **Sub-Widget Modular:** `return_eligibility_screen.dart`, `return_detail_screen.dart`.

#### 3.26 CUST-26: Komplain & Mediasi (`/complaints/[caseId]`) & Ulasan (`/reviews/[orderId]`)
- **Komplain & Mediasi (`/complaints/[caseId]`):**
  - Status (`OPEN | IN_MEDIATION | INVESTIGATING | RESOLVED_REWORK | RESOLVED_REFUND | RESOLVED | REJECTED`).
  - Konten: Detail keluhan & solusi diminta (`FREE_REWORK | FULL_REFUND`), timeline diskusi 3 pihak (*Pelanggan*, *Mitra Teknisi*, *Mediator Servio*) + foto bukti, form balasan `responseMessage`, sidebar `"Rekomendasi Putusan CS"` + info dana tertahan Escrow, tombol **`Terima Solusi Mediasi`** (konfirmasi) dan **`Ajukan Banding (Minta Refund Penuh)`**.
- **Rating & Ulasan (`/reviews/[orderId]`):**
  - Aturan: **1x submit permanen** per order selesai; mendukung multi-target (`Produk/Jasa`, `Toko/Provider`, & `Teknisi` jika order jasa).
  - Mode Form (Belum Diulas): Rating 1–5 bintang per target (wajib pilih `>= 1`), quick preset tags (*Sangat Tepat Waktu*, *Pengerjaan Bersih & Rapi*, dll.), textarea komentar per target atau gabungan, upload hingga **3 foto**.
  - Mode Read-Only (Sudah Diulas): Badge `"Ulasan Anda Telah Terverifikasi"`, daftar rating & ulasan yang dikirim, foto, serta balasan resmi dari mitra/toko.
- **Sub-Widget Modular:** `complaint_mediation_screen.dart`, `order_review_screen.dart`, `star_rating_picker.dart`.

#### 3.27 CUST-27: Tab `Akun` Hub (Shopee Style) & Seluruh Halaman Akun Customer
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 5: `Akun`)**.
- **Struktur Halaman Utama Tab `Akun` (Shopee Style):**
  1. **Header Profil:** Foto/inisial, Nama Pelanggan, status verifikasi (`Akun Terverifikasi` vs `Lengkapi NIK` bila belum diisi di Opsi B), Badge Tier Loyalty (`Gold` / `Platinum`), tombol ikon cepat **`🌙/☀️ Ganti Tema`**, **`⚙️ Keamanan`**, serta pintasan `🛒` & `💬`. *(Bila Mode Tamu: tampil kartu ajakan `"Masuk / Daftar Sekarang"` + akses ke Bantuan/FAQ/Cara Kerja).*
  2. **Blok "Pesanan Saya" (ala Shopee):** Header `"Pesanan Saya"` + `"Lihat Semua >"` (`/orders`), diikuti 5 ikon shortcut dengan angka counter: `Belum Bayar` · `Diproses` · `Berlangsung/Dikirim` · `Beri Nilai` · `Garansi & Retur`.
  3. **Blok "Dompet & Perlindungan":** Menu ke **S-Pay Refund** (`/spay`), **Servio Koin & Voucher** (`/loyalty`), **Pusat Garansi & Komplain** (`/warranties`), **Perawatan Berkala** (`/maintenance`).
  4. **Blok "Aktivitas & Pengaturan Akun":** Menu ke **Buku Logbook Servis** (`/history`), **Favorit** (`/favorites`), **Rekomendasi Cerdas** (`/recommendations`), **Profil & Buku Alamat Saya** (`/profile`), **Keamanan & Sesi Perangkat** (`/security`), **Pusat Bantuan 24/7, Cara Kerja & FAQ** (`/support`, `/how-it-works`, `/faq`, `/contact`), dan **Keluar Akun**.

- **Rincian Sub-Halaman di Dalam Grup `Akun` (Bottom Bar Disembunyikan saat masuk sub-halaman):**
  1. **Profil & Buku Alamat (`/profile`):**
     - Tampilan 6 kotak identitas (`Email`, `Telepon`, `NIK`, `Status KTP`, `Gender`, `Tanggal Lahir`), kontak darurat opsional, tombol **`Edit Profil`** (Sheet: `avatarFile` maks 5MB, `displayName` wajib, `bio` opsional, `gender`, `dateOfBirth`), & tombol **`Lengkapi NIK (16 Digit)`** (write-once permanen bila belum diisi saat Opsi B register).
     - **Buku Alamat Saya (CRUD):** Daftar kartu alamat (badge `"Alamat Utama"`, koordinat, tombol `Jadikan Utama`, `Ubah`, `Hapus` dengan konfirmasi) + Sheet Tambah/Edit Alamat (`label`, `recipientName`, `phone`, `AddressCascadingForm` Provinsi→Kelurahan + kode pos + jalan + RT/RW + patokan + tombol GPS + preview peta, checkbox default).
  2. **Keamanan Akun (`/security`):**
     - Form **Ubah Kata Sandi** (`oldPassword`, `newPassword` min 8, `confirmPassword` cocok).
     - **Sesi Perangkat Aktif:** Daftar perangkat (`deviceName`, IP, waktu terakhir aktif, badge `"Perangkat Ini"`), tombol `Cabut Akses` per perangkat, & `Cabut Semua Sesi Lain`. *(Catatan: tidak ada 2FA/PIN di web).*
  3. **Perawatan Berkala (`/maintenance` & `/maintenance/[planId]`):**
     - Kartu aset terdaftar (mis. AC, Kendaraan, Pompa Air) dengan 3 status: `Jatuh Tempo!` (banner merah peringatan), `Ditunda (Snoozed)`, `Terkontrol Baik`.
     - Aksi di daftar: `Panggil Teknisi Sekarang` (langsung ke Booking Wizard dengan layanan terisi), `Tunda 7 Hari`, `Detail →`.
     - Di halaman detail: Ubah interval (`1 | 3 | 6 | 12` bulan), toggle pengingat notifikasi, `Tunda 14 Hari`, `Tandai Selesai Servis Mandiri`, `Order Servis Sekarang`.
  4. **Loyalty Wallet & Voucher (`/loyalty`):**
     - Kartu Hero Tier (`BRONZE | SILVER | GOLD | PLATINUM`), saldo `Servio Koin`, info poin akan kedaluwarsa, progress bar menuju tier berikutnya, form **Klaim Kode Promo** (`manualCode` auto-uppercase), & grid voucher diskon dengan tombol **`Salin Kode`**.
  5. **Buku Logbook Servis (`/history`):**
     - Daftar kronologis riwayat servis aset (tanggal, judul, biaya, penyedia & teknisi, suku cadang diganti, catatan teknisi, badge terverifikasi), tombol **`Ekspor PDF Logbook`** (simulasi unduh + toast), & tombol **`Panggil Teknisi yang Sama`** (ke Booking Wizard).
  6. **Favorit (`/favorites`) & Rekomendasi Cerdas (`/recommendations`):**
     - `/favorites`: Daftar layanan/teknisi favorit, hapus favorit, & tombol **`Pesan Ulang Instan`**.
     - `/recommendations`: Daftar saran perawatan pintar per aset, estimasi penghematan, feedback `👍/👎`, & tombol **`Panggil Teknisi Sesuai Saran`**.
  7. **Pusat Bantuan, Cara Kerja, FAQ & Hubungi Kami (`/support`, `/how-it-works`, `/faq`, `/contact`):**
     - `/support` *(boleh diakses Mode Tamu)*: Search FAQ, 5 filter kategori, accordion FAQ, & 3 kartu channel bantuan.
     - `/how-it-works`: Penjelasan 4 langkah SOP perlindungan konsumen Servio.
     - `/faq`: Search, 6 filter pill (`ALL | WARRANTY | ESCROW | SERVICE | PARTS | PARTNERS`), 4 pilar perlindungan, 3 langkah klaim garansi, 12 item accordion FAQ.
     - `/contact`: 4 kartu kontak cepat + Form Kirim Tiket Bantuan (`name` wajib, `email` wajib, `phone`, `category`, `orderId`, `subject`, `message` wajib, lampiran opsional → menghasilkan nomor tiket simulasi `SRV-TCK-XXXXXX`).
- **Sub-Widget Modular:** `customer_account_hub_screen.dart`, `shopee_orders_shortcut_card.dart`, `profile_detail_screen.dart`, `edit_profile_sheet.dart`, `address_book_section.dart`, `security_screen.dart`, `maintenance_list_screen.dart`, `maintenance_detail_screen.dart`, `loyalty_wallet_screen.dart`, `service_logbook_screen.dart`, `favorites_screen.dart`, `recommendations_screen.dart`, `support_hub_screen.dart`, `faq_screen.dart`, `how_it_works_screen.dart`, `contact_us_screen.dart`.

---

## BAGIAN 4 — SPESIFIKASI LENGKAP ROLE WORKER (HALAMAN, FITUR, DATA & FLOW)

Seluruh layar Worker mengadopsi **kontras tinggi outdoor** pada tombol aksi utama (solid fill, bukan glass tipis) sesuai [design.md](./design.md).

### 4.1 WORK-01: Top Header & Tab `Dashboard` (`/worker/dashboard`)
- **Akses & Bottom Bar:** Khusus `WORKER_TECHNICIAN` · **Telegram Bottom Bar Tampil (Tab 1: `Dashboard`)**.
- **Top Header Worker:** Avatar teknisi, Nama lengkap, ID Karyawan (`WRK-...`) & Nama Bengkel Induk, Toggle **`Siap Bertugas (Online)` ↔ `Sedang Istirahat`** (1-tap dengan toast konfirmasi), dan Ikon **`🔔 Notif`** (badge unread).
- **3 Tab Switcher di Halaman Dashboard:**
  1. **Tab 1 — `Operasional` (Default):**
     - **4 Kartu KPI:** `Sedang Berlangsung`, `Tugas Hari Ini`, `Terjadwal Mendatang`, `Selesai Bulan Ini` (rincian *Servis* vs *Diagnosa*).
     - **Hero Card "Tugas Aktif Sekarang":** Memilih tugas prioritas tertinggi (`Sedang Berlangsung` → `Hari Ini Diterima` → `Tugas Masuk`). Menampilkan badge tahap, `#orderNumber`, tanggal & slot waktu, judul layanan, keluhan pelanggan, info kontak (`Telepon` & `WhatsApp`), alamat lengkap, dan **1 Tombol Aksi Dominan Kontras Tinggi**:
       - `ASSIGNED_PENDING` → **`TERIMA PENUGASAN SEKARANG`**
       - `WORKER_ACCEPTED` → **`MULAI PERJALANAN (OTW)`** + link rute/detail
       - `WORKER_OTW` → **`SAYA SUDAH TIBA DI LOKASI`**
       - Tahap lain → **`BUKA LEMBAR KERJA TUGAS & SOP`**
     - **Antrean Tugas Hari Ini:** List ringkas tugas hari ini + tombol ke Tab `Jadwal`.
  2. **Tab 2 — `Papan Jadwal & Antrean` (`SCHEDULE`):**
     - Tombol `Sinkron Data`, Search Bar (cari order, pelanggan, kota, kecamatan), 5 filter pill (`Semua | Sedang Berjalan | Hari Ini | Mendatang | Selesai`), daftar kartu tugas menuju Detail Pekerjaan.
  3. **Tab 3 — `Performa & SOP K3` (`PERFORMANCE_SOP`):**
     - Ringkasan produktivitas bulan ini (Total selesai, Full Repair vs Selesai Diagnosa, persentase penyelesaian).
     - **Checklist APD & Peralatan K3 (6 item interaktif lokal):** `Helm/Pelindung APD`, `Sarung Tangan Kerja`, `Multimeter Digital`, `Manifold & Selang Freon`, `Toolkit Standar Lengkap`, `Baterai & GPS Ponsel Aktif`.
     - Tombol pintas **`Buka Buku Saku SOP Lengkap`** (`/worker/guide`) + Grid ringkasan **14 Tahapan Siklus Servis**.
- **Sub-Widget Modular:** `worker_dashboard_screen.dart`, `worker_kpi_grid.dart`, `worker_active_job_hero.dart`, `worker_schedule_tab.dart`, `worker_k3_checklist_tab.dart`.

---

### 4.2 WORK-02: Tab `Pekerjaan` (`/worker/jobs`)
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 2: `Pekerjaan` + badge merah)**.
- **Konten UI & Filter:**
  - 4 Metrik Ringkas: `Tugas Masuk`, `Terjadwal & Siap`, `Berlangsung Aktif`, `Tugas Tuntas`.
  - Search Bar (cocokkan nomor order, nama layanan, pelanggan, kecamatan/kota, nomor klaim garansi).
  - **6 Tab Status Operasional:**
    1. `Tugas Masuk` (Order baru ditugaskan `ASSIGNED` + Garansi Rework baru) → tombol **`Terima Tugas`** / **`Tolak`**.
    2. `Hari Ini` (Jadwal `<= hari ini` dan sudah `ACCEPTED`) → tombol **`Mulai Perjalanan (OTW)`**.
    3. `Terjadwal` (Jadwal `> hari ini`, menunggu hari-H) → Read-only / lihat detail.
    4. `Berlangsung` (`OTW`, `Tiba`, `Diagnosa`, `Menunggu Persetujuan`, `Biaya Disetujui`, `Pengerjaan`) → tombol kontekstual `Tiba di Lokasi` atau `Buka Lembar Kerja`.
    5. `Selesai` (`Pekerjaan Selesai`, `Menunggu Pelunasan`, `Tutup Kunjungan`, `Selesai Penuh`) → tombol `Akhiri Kunjungan` bila sudah lunas.
    6. `Riwayat` (`Batal & Ditolak`).
- **2 Jenis Kartu di Daftar:**
  1. **Kartu Pekerjaan Garansi Rework (`GARANSI RESMI Rp 0` / `PERBAIKAN ULANG`):**
     - Menampilkan `#caseNumber`, `#sourceOrderId`, status rework (`Menunggu Terima → Diterima → OTW → Sedang Dikerjakan → Selesai`), keluhan & foto bukti dari pelanggan (tap untuk Lightbox), instruksi provider, serta tombol progres status + **`Detail Klaim`** (Modal Detail Klaim) + **`Selesaikan & Upload Bukti`** (Modal Laporan Selesai Garansi).
  2. **Kartu Order Jasa Reguler (`ServiceOrderCard` mode Worker):**
     - Badge `GARANSI` / `Hari Ini` / `Jadwal Terlewat`, status pill, thumbnail & judul layanan, nama Provider & Pelanggan, cuplikan keluhan + hingga 3 foto keluhan klikable, jadwal & kota, link **`Chat Pelanggan`** & **`Chat Provider`**, tombol aksi cepat sesuai tahap, & tombol **`Lihat Detail`**.
- **Modal Input di `/worker/jobs`:**
  1. **Modal Tolak Penugasan:** 5 pilihan radio alasan wajib (*Jadwal bentrok*, *Keahlian/alat tidak sesuai*, *Jarak terlalu jauh*, *Kondisi darurat*, *Lainnya*) + catatan opsional (`textarea`).
  2. **Modal Laporan Selesai Pengerjaan Garansi:** Upload foto bukti selesai (`File`/`Camera`) atau pilih dari 3 foto preset uji + `completionNote` (**wajib** diisi).
  3. **Modal Detail Klaim Garansi:** Read-only rincian klaim pelanggan, galeri foto, instruksi provider, & bukti pengerjaan.
- **Sub-Widget Modular:** `worker_jobs_screen.dart`, `worker_warranty_rework_card.dart`, `worker_service_order_card.dart`, `reject_assignment_sheet.dart`, `complete_warranty_rework_sheet.dart`, `warranty_claim_detail_sheet.dart`.

---

### 4.3 WORK-03: Detail Pekerjaan & Eksekusi Lapangan (`/worker/jobs/[jobId]`)
- **Akses & Bottom Bar:** **Bottom Bar Disembunyikan** (Layar Eksekusi Fokus Penuh).
- **Konten UI yang Tampil:**
  - Top bar: Tombol kembali, badge opsional `GARANSI — PEKERJAAN ULANG`, `#orderNumber`, status pill, tombol **`Chat Pelanggan`** & **`Chat Provider`**.
  - **Banner 14 Tahap Siklus Servis** (collapsible, narasi sudut pandang teknisi).
  - **Panel Status Hero Dinamis (13 Cabang Tahap Worker):**
    1. `CANCELLED` / `REJECTED`: Info alasan batal.
    2. `COMPLETED`: Info pekerjaan tuntas & garansi aktif.
    3. `ASSIGNED_PENDING`: SLA 30 Menit → tombol **`Terima Tugas`** & **`Tolak Tugas`**.
    4. `WORKER_ACCEPTED` / `SCHEDULED`: Info jadwal hari ini vs mendatang → tombol **`Mulai Perjalanan (OTW)`**.
    5. `WORKER_OTW`: Tujuan & kontak → tombol **`Saya Sudah Tiba di Lokasi`**.
    6. `WORKER_ARRIVED`: Siap periksa → tombol **`Mulai Pemeriksaan Unit`** (buka Modal Diagnosis).
    7. `DIAGNOSING`: Penyusunan estimasi → tombol **`Buka Form Diagnosis & Harga`**.
    8. `WAITING_CUSTOMER_CONSENT`: Menunggu persetujuan biaya pelanggan → tombol **`Catat Persetujuan di Lokasi`** (buka Modal Consent Tatap Muka).
    9. `PRICE_APPROVED` / `IN_PERSON_CONSENT_RECORDED`: Biaya disetujui → tombol **`Mulai Pengerjaan Fisik`**.
    10. `EXECUTING`: Sedang dikerjakan → tombol **`Selesaikan Pengerjaan Fisik`** (buka Modal Finish).
    11. `WORK_FINISHED` / `EXECUTION_PENDING` / `PAYMENT_OVERDUE`: Menunggu pelunasan pelanggan + box **`Laporkan Kendala Pembayaran`**.
    12. `WAITING_WORKER_CLOSE_VISIT` / Lunas: Siap tutup kunjungan → tombol **`Akhiri Kunjungan (Tutup Kunjungan)`**.
    13. `VISIT_CLOSED` / `AWAITING_CUSTOMER_CONFIRMATION`: Menunggu konfirmasi akhir pelanggan (SLA 72 jam).
  - **Kartu Informasi Detail:** Profil Teknisi Bertugas, Ringkasan Diagnosa & Rincian Biaya (read-only), Bukti Hasil Pekerjaan & Pengujian, Alamat & Jadwal Pelanggan (1-tap Peta & Telepon), Layanan & Garansi, Keluhan & Foto Kerusakan (Lightbox), serta **Ringkasan Pekerjaan Teknisi** *(hanya menampilkan Nilai Jasa & Bahan Disetujui dan Total Nilai — tidak menampilkan potongan platform)*.

- **3 Modal / Bottom Sheet Eksekusi Utama + Modal Kendala:**
  1. **Form Diagnosis & Rincian Biaya (`WorkerDiagnosisFormModal`):**
     - *Bagian A (Temuan):* `findings` (**wajib**), `rootCause` (opsional), `recommendedActions` (opsional), `damagePhotos` (upload foto multiple dari kamera/galeri).
     - *Bagian B (Daftar Tindakan Pekerjaan — `workItems[]`):* Tambah/hapus item dinamis (`title` wajib, `description` opsional, `unitPrice >= 0` wajib).
     - *Bagian C (Suku Cadang — `spareparts[]`):* Tambah/hapus item dinamis (`name` wajib, `source`: `Dari Bengkel` / `Toko SERVIO` / `Milik Pelanggan Rp 0`, `specification` opsional, `qty >= 1`, `unitPrice >= 0` otomatis 0 jika milik pelanggan).
     - *Bagian D (Ringkasan & Metode Persetujuan):* Subtotal jasa + sparepart + Grand Total; pilih **`Persetujuan Langsung di Lokasi (IN_PERSON)`** (wajib centang `inPersonAgreed`) atau **`Kirim Pengajuan ke HP Pelanggan (REMOTE)`**.
  2. **Modal Persetujuan Lisan di Lokasi (`WorkerInPersonConsentModal`):**
     - Menampilkan `#orderNumber`, versi diagnosa, nama & nomor telepon pelanggan, `grandTotal`, checkbox wajib pernyataan teknisi **`workerDeclared`**, dan input catatan opsional `notes` → langsung memulai pengerjaan fisik.
  3. **Modal Selesai Pengerjaan (`WorkerFinishFormModal`):**
     - `beforePhotos`: Upload foto sebelum pengerjaan (**wajib minimal 1 foto `BEFORE`**; otomatis terisi bila sudah ada dari foto diagnosa).
     - `afterPhotos`: Upload foto sesudah pengerjaan (**wajib minimal 1 foto `AFTER`**).
     - `workSummary` (`textarea`, **wajib**).
     - `testResults` (`textarea`, **wajib**).
     - `notes` (`text`, opsional).
  4. **Modal Lapor Kendala Pembayaran / Lapangan:**
     - Pilihan kategori kendala (`issueKind` wajib, mis. `Kendala Pembayaran di Lokasi`, `Pelanggan Tidak di Tempat`, `Kerusakan di Luar Lingkup`), deskripsi (`description` wajib min 5 char), & lampiran foto bukti (`evidenceRefs` opsional).

- **Sub-Halaman Eksekusi Detail Tambahan (Material & Parameter Uji Teknis):**
  - **Pencatatan Material & Sparepart (`/worker/jobs/[jobId]/materials`):** Toggle status part terpasang vs retur ke bengkel (`USED` ↔ `RETURNED_TO_SHOP`), input tambah part (`name` min 2 char, `quantity >= 1`, `status`, `barcodeNew`, `serialOld`), serta 7 tab stasiun sparepart (`Ringkasan`, `Siapan Bengkel`, `Cari Toko Mitra`, `Rekomendasi`, `Pengiriman`, `Catatan Terpasang`, `Opsi Alternatif jika Kosong`).
  - **Pembacaan Alat Uji & Tanda Tangan Digital (`/worker/jobs/[jobId]/proof`):** Foto Before–After, input parameter uji (`voltage`, `currentAmpere`, `freonPsi`, `outputTemp`, `technicianNotes` min 10 char, checkbox `confirmedAllChecks`), dan area tanda tangan digital serah terima di layar oleh pelanggan.
- **Sub-Widget Modular:** `worker_job_detail_screen.dart`, `worker_status_hero_panel.dart`, `worker_diagnosis_sheet.dart`, `worker_in_person_consent_sheet.dart`, `worker_finish_work_sheet.dart`, `worker_report_issue_sheet.dart`, `worker_materials_screen.dart`, `worker_proof_readings_screen.dart`.

---

### 4.4 WORK-04: Tab `Chat` Worker (`/worker/chat`)
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil di daftar Inbox (Tab 3: `Chat`)** · **Disembunyikan saat masuk Ruang Obrolan aktif**.
- **Konten & Fitur:**
  - Inbox daftar percakapan dengan **Pelanggan** & **Provider Naungan** (badge role + naungan), search bar, badge unread.
  - Ruang obrolan dengan pesan teks, upload foto galeri, **Kamera Langsung**, centang status pesan, dan **Kartu Konteks Pekerjaan** (tap langsung membuka **WORK-03 Detail Pekerjaan**).
- **Sub-Widget Modular:** Menggunakan kembali shared modul `chat/` dengan mode peran `worker`.

---

### 4.5 WORK-05: Tab `Profil` (Shopee Hub Teknisi `/worker/profile`) & Panduan SOP (`/worker/guide`)
- **Akses & Bottom Bar:** **Telegram Bottom Bar Tampil (Tab 4: `Profil`)** *(disembunyikan saat masuk ke sub-halaman `/worker/guide`)*.
- **Konten Tab `Profil`:**
  1. **Header Profil Teknisi:** Avatar (tap untuk Upload/Ganti Foto maks 5MB atau Hapus Foto), Nama Teknisi, badge `Akun Terverifikasi`, `ID: WRK-...`, `Mitra Bengkel Induk`, dan tombol cepat **`🌙/☀️ Ganti Tema`**.
  2. **Toggle Ketersediaan Operasional:** Switch `Tersedia (AVAILABLE)` vs `Tidak Tersedia (UNAVAILABLE)`.
  3. **4 Kartu Metrik Kerja:** `Bengkel / Workshop`, `Jadwal Kerja Bengkel`, `Kontak WhatsApp & Email`, `Status Kehadiran Hari Ini`.
  4. **Blok Kompetensi Layanan:** Pohon hirarki *Kategori → Subkategori → Layanan Dikuasai* + badge ringkasan jumlah.
  5. **Blok Pelacakan Lokasi GPS:** Status aktif/non-aktif, info pembagian lokasi ke Provider, koordinat terakhir, akurasi GPS, dan tombol **`Aktifkan / Hentikan Pelacakan`**.
  6. **Menu Akses Cepat (Ala Shopee Hub):**
     - **`Buku Saku Panduan SOP & Batasan Wewenang`** (`/worker/guide`)
     - **`Riwayat Tugas & Performa`**
     - **`Ubah Kata Sandi / Keamanan`**
     - **`Keluar Akun`**.
- **Konten Sub-Halaman Panduan SOP (`/worker/guide` — Bottom Bar Disembunyikan):**
  - Diagram alur siklus 8 node (*Booking Pelanggan → Terima Provider → Service Order → Penugasan → 8 Langkah Eksekusi → Bukti → Konfirmasi → Escrow & Garansi*).
  - **4 Tab Interaktif:**
    1. `8 Langkah SOP`: Search bar + tombol `Buka Semua` / `Tutup Semua` + 8 Accordion langkah eksekusi lengkap (Tujuan, Konteks Wajib, Contoh Nyata, Aturan Mutlak, Tindakan Teknisi, Larangan Khusus, Tombol Dashboard, Langkah Berikutnya, Tips Ahli).
    2. `Batasan Wewenang`: Perbandingan 2 kolom — **10 Hak & Wewenang (BOLEH)** vs **10 Larangan Mutlak (TIDAK BOLEH)**.
    3. `Biaya & Sparepart`: Prinsip persetujuan eksklusif Customer, flowchart 4 tahap penyesuaian harga, mode hadir vs remote, 3 sumber sparepart, & aturan blokir.
    4. `Garansi & Uang Aman`: 4 kartu penjelasan pasca-kerja (Konfirmasi Pelanggan, Escrow, Sertifikat Garansi 30–90 Hari, Sengketa).
- **Sub-Widget Modular:** `worker_profile_hub_screen.dart`, `worker_competency_tree_card.dart`, `worker_gps_telemetry_card.dart`, `worker_guide_screen.dart`, `sop_step_accordion_card.dart`.

---

### 4.6 WORK-06: Pusat Notifikasi Worker (Ikon `🔔` Top Header)
- **Akses:** Ketuk ikon `🔔` pada Top Header Worker → layar/sheet Notifikasi Worker (Bottom Bar Disembunyikan).
- **Konten:** Tombol `"Tandai Semua Dibaca"`, filter (`Semua | Penugasan Baru | Persetujuan & Bayar | Garansi Rework`), daftar notifikasi (Tugas baru SLA 30 menit, Pelanggan menyetujui/menolak diagnosa, Pelanggan sudah melunasi tagihan sehingga siap Tutup Kunjungan, Penugasan ulang garansi) → tap langsung membuka **WORK-03 Detail Pekerjaan** terkait.
- **Sub-Widget Modular:** `worker_notifications_screen.dart`.

---

## BAGIAN 5 — INVENTARIS DATA MOCK LOKAL & CHECKLIST VERIFIKASI KETAT

### 5.1 Kebutuhan Modul Data Mock Lokal (`lib/data/mock/`)
Untuk membuat seluruh prototipe frontend hidup dan dapat diuji alurnya dari ujung ke ujung tanpa ketergantungan jaringan:
1. `mock_auth_users.dart` — Minimal 1 akun Customer (`Ahmad Fauzi`), 1 akun Worker (`Ahmad Teknisi`, `WRK-001`), dan 1 kode token undangan Worker simulasi (`INV-TECH-2026`).
2. `mock_categories_domains.dart` — 6 Kategori Besar Jasa + kategori Produk beserta daftar subkategori dan merek.
3. `mock_services.dart` — Minimal 8–12 layanan jasa lintas kategori (dengan variasi Gratis Survei vs Berbayar, Garansi 30–90 hari, SOP, ulasan & balasan Provider).
4. `mock_products.dart` — Minimal 8–12 produk sparepart lintas merchant (dengan variasi multiple varian, foto per varian, kompatibilitas, stok ready vs hampir habis vs habis, garansi).
5. `mock_providers_merchants.dart` — Profil bengkel Provider & toko Merchant beserta koordinat untuk kalkulasi jarak & radius pengiriman.
6. `mock_service_orders.dart` — Kumpulan order jasa simulasi yang mewakili berbagai tahapan (Belum Bayar Survei, Menunggu Jadwal, Teknisi OTW, Menunggu Persetujuan Diagnosa, Sedang Dikerjakan, Menunggu Pelunasan, Selesai, Dibatalkan).
7. `mock_product_orders.dart` — Kumpulan order barang simulasi (Belum Bayar, Diproses, Dikirim + manifest resi, Tiba + 4 foto POD, Selesai, Dibatalkan).
8. `mock_spay.dart` — Saldo S-Pay refund tersedia, saldo tertahan, riwayat refund, mutasi saldo, 2 rekening bank (1 verified, 1 pending), & riwayat pencairan.
9. `mock_after_sales.dart` — Garansi aktif (jasa & barang), pengajuan berjalan (termasuk kondisi SLA 72h & tawaran solusi alternatif), riwayat selesai/kedaluwarsa, data cek kelayakan retur, serta kasus mediasi komplain.
10. `mock_chat.dart` & `mock_ai_diagnosis.dart` — Daftar thread chat Customer & Worker (lengkap dengan kartu konteks) serta skenario respon terstruktur Smart Discovery AI.
11. `mock_maintenance_loyalty_history.dart` & `mock_worker_tasks.dart` — 3 aset maintenance (1 jatuh tempo), poin/tier & voucher loyalty, 4 logbook servis, daftar tugas Worker `05B` + pekerjaan garansi rework + kompetensi + materi 8 langkah SOP.

---

### 5.2 Checklist Verifikasi Ketat PRD (`Cross-Check Final`)

Setiap poin di bawah telah diperiksa ulang terhadap [docs/customer/](./customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md), [docs/worker/](./worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md), [docs/kebutuhan/](./kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md), [design.md](./design.md), [navigasi-menu.md](./navigasi-menu.md), dan [rules.md](./rules.md):

- [x] **1. Pembuka & Autentikasi Lengkap:** Splash Screen (`logo_servio.png` + wordmark + tagline), Onboarding 5 Slide 3D/Isometrik ala Gojek (Opsi B), Login 1-pintu, Register khusus Customer 2-langkah Ringkas + OTP, Lupa Kata Sandi 4-langkah, & Aktivasi Undangan Worker (`/auth/invitation`) tercakup penuh.
- [x] **2. Seluruh Halaman & Fitur Customer Tercakup (CUST-01 s/d CUST-27):**
  - Beranda Super-Home (Gojek 2x4 Kategori Besar + Shopee Header `Search/Keranjang/Chat` + S-Pay Bar + Feed 2-kolom) & Location Picker Cascading + GPS.
  - Direktori & Detail Kategori, Katalog & Detail Jasa (cek kota, SOP, garansi, ulasan), Katalog & Detail Produk (carousel 2-arah, varian, cek ongkir, kompatibilitas), Storefront Provider & Merchant, Pencarian Terpadu, & Tab `Tanya AI` Smart Discovery (foto/video/respon terstruktur/K3).
  - Daftar Booking, Wizard Booking 4-Langkah, Hub Tab `Pesanan` (Jasa & Barang), Detail Order Jasa (`25 sub-status`, 14 tahap, seluruh 6 modal termasuk Diagnosa & Sumber Sparepart), Live Tracking Teknisi, Quotation, Proof, Completion, & Pembayaran Jasa.
  - Keranjang Belanja, Multi-Merchant Checkout, Pembayaran Produk, Detail Order Barang (`05A`, POD 4 foto, & 9 modal), Tracking Pengiriman, & Dompet Refund S-Pay (4 tab, rekening bank, simulasi pencairan 2 tahap `min Rp 20.000`).
  - Tab `Notif` (4 kategori filter), Chat Realtime UI + Kamera + 6 Kartu Konteks, Pusat Garansi & Detail Garansi (`ClaimProgressTimeline`, bukti tambahan, solusi alternatif, resi retur), Kelayakan & Detail Retur, Komplain Mediasi, Rating & Ulasan, serta Tab `Akun` Hub ala Shopee (Blok *Pesanan Saya* + Profil + Buku Alamat CRUD + Keamanan + Maintenance + Loyalty + Logbook + Favorit + Rekomendasi + Support/How-It-Works/FAQ/Contact).
- [x] **3. Seluruh Halaman & Fitur Worker Tercakup (WORK-01 s/d WORK-06):**
  - Top Header + Toggle `Siap Bertugas` + Tab `Dashboard` (3 tab, 4 KPI, Hero Tugas Aktif, Antrean, Checklist APD K3).
  - Tab `Pekerjaan` (6 tab status `05B` + Pekerjaan Garansi Rework `Rp0` + Modal Tolak + Modal Selesai Garansi + Modal Detail Klaim + `ServiceOrderCard`).
  - Detail Pekerjaan `/worker/jobs/[jobId]` (13 cabang tahap, 14 stage banner, `WorkerDiagnosisFormModal`, `WorkerInPersonConsentModal`, `WorkerFinishFormModal` min 1 Before + 1 After, Lapor Kendala, Tutup Kunjungan, ringkasan hak tanpa potongan platform, plus sub-halaman Material & Pembacaan Alat Uji / Proof).
  - Tab `Chat` (Pelanggan & Provider + Kamera + Context Card), Tab `Profil` Shopee-Hub (Upload foto, Availability, Metrik, Kompetensi, GPS Telemetry, Ganti Tema), Buku Saku Panduan SOP 4-tab (`/worker/guide`), & Pusat Notifikasi Worker.
- [x] **4. Struktur Folder Project Flutter Tersusun Rapi & Modular:** Feature-First (`lib/core/theme/` tunggal, `lib/shared/`, `lib/data/mock/`, `lib/features/*`) siap menjaga setiap file `< 1000` baris.
- [x] **5. Kepatuhan Penuh pada `design.md`, `navigasi-menu.md`, & `rules.md`:** Light/Dark Mode, Telegram Floating Bottom Bar (5 tab Customer / 4 tab Worker), Glass 3-tier, `Sora` + `Plus Jakarta Sans`, Phosphor + Rive/Lottie, & modular `< 1000` baris ditegaskan di Bagian 1.
- [x] **6. Strict Frontend-Only Verification:** **ZERO** pembahasan backend, microservice port, Laravel/PHP, SQL, atau tabel database di seluruh isi `PRD_FRONTEND.md`.
- [x] **7. Workspace Integrity:** `servio_web_13/` dan `servio_mobile/lib/main.dart` tetap utuh tidak tersentuh.
