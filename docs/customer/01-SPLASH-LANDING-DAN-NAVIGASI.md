# 01 — Splash/Loading, Navigasi Global, Landing Page & Halaman Info

Dokumen ini menganalisis seluruh komponen shell global, layar loading/splash, tampilan Landing Page (Guest & Authenticated Customer), pemilih lokasi (`LocationPickerModal`), kartu katalog reusable, dan halaman informasi publik pada `servio_web_13`.

---

## 1. Splash / Loading Screen (`ServioLoadingScreen`)

- **Sumber:** `src/components/feedback/ServioLoadingScreen.tsx`
- **Kapan Muncul:** Ditampilkan saat proses inisialisasi auth/context atau pemuatan penuh ekosistem Servio (atau preview di `/loading-preview`).
- **Props & Data:**
  - `message` (default: `"Menyiapkan Layanan..."`)
  - `subMessage` (default: `"Memuat data ekosistem SERVIO"`)
  - `fullScreen` (`boolean` — jika true menggunakan overlay `fixed inset-0 z-[9999]`)
  - `size` (`"sm" | "md" | "lg"`)
- **Konten UI yang Ditampilkan:**
  - Double rotating halo animasi (`framer-motion`)
  - Frosted shield dengan logo `/brand/logo.png`
  - Teks `message`, `subMessage`, dan shimmer progress bar.

---

## 2. Navigasi Global (`AppShell`, `Navbar`, `BottomNav`, `Footer`)

### 2.1 `AppShell` (`src/components/layout/AppShell.tsx`)
- Mengatur kapan `Navbar` dan `Footer` disembunyikan:
  - Halaman Auth (`/auth/*`, `/login`, `/register`): hide header/footer auth chrome standar.
  - Halaman Storefront (`/providers/*`, `/merchants/*`): menyembunyikan `<Navbar>` dan `<Footer>` agar fokus ke storefront mitra.
  - Halaman AI Discovery (`/smart-discovery`): menyembunyikan `<Navbar>` dan `<Footer>`, serta mengunci tinggi viewport (`h-[100dvh] max-h-[100dvh] overflow-hidden`).
  - Full-bleed layout (`p-0`): berlaku pada `/`, `/completion`, `/proof`, `/checkout`, `/payments`, `/returns/new`, `/products`, `/services`, `/merchants`, `/providers`, `/warranties`, `/orders/products/`, `/cart`, `/chat`.

### 2.2 `Navbar` (`src/components/navigation/Navbar.tsx`)
- **Bagian Kiri:** Logo `/brand/logo.png` + tulisan `"Servio"` (menuju `/` untuk guest/customer), plus chip `Diagnosa AI` (`/smart-discovery`) untuk `CUSTOMER`.
- **Menu Tengah (Guest):**
  1. `Beranda` (`/`)
  2. `Jasa` (`/services?city=...` dengan dot indikator GPS aktif)
  3. `Produk & Sparepart` (`/products`)
  4. `Gabung Mitra` (`/registration`)
  5. Dropdown `Cara Kerja & Bantuan`: `/how-it-works`, `/faq`, `/contact`, `/registration/status`
- **Menu Tengah (Customer):**
  1. `Home` (`/`)
  2. `Jasa` (`/services`)
  3. `Produk` (`/products`)
  4. `Chat` (`/chat`) — *Catatan: menampilkan badge angka hardcoded `"2"`*
  5. `Pesanan` (`/orders`)
  6. `Garansi & Perlindungan` (`/warranties`)
- **Bagian Kanan (Guest):**
  - Pill Lokasi aktif (klik membuka `LocationPickerModal`)
  - Ikon Pencarian (`/search`)
  - Tombol `Masuk` (`/auth/login`)
  - Dropdown `Daftar`: `Pelanggan` (`/auth/register?type=customer`), `Mitra` (`/registration`)
- **Bagian Kanan (Customer Terautentikasi):**
  - Ikon Keranjang (`/cart`) membaca count dari `localStorage` (`servio_customer_cart_v1`)
  - Lonceng Notifikasi: memanggil `GET /api/v1/notifications?limit=5` (`notificationsApi.getNotifications`) dan tombol `Tandai semua dibaca` (`notificationsApi.markAllAsRead()`)
  - Dropdown Profil: `Profil Akun` (`/profile`), `Garansi & Perlindungan` (`/warranties`), `Pengaturan` (`/settings` — *catatan: route `/settings` tidak ada di `src/app/`*), `Keluar` (`authApi.logout()`).
- **Drawer Mobile:** Mencerminkan link navigasi + kartu teaser terkunci `"Diagnosa AI Penuh"` untuk guest.

### 2.3 `BottomNav` (`src/components/navigation/BottomNav.tsx`) — *Referensi Tab Bar Mobile!*
- **Visibilitas:** Hanya tampil di mobile (`md:hidden`) untuk role `CUSTOMER` atau `WORKER_TECHNICIAN` yang sudah login; disembunyikan di `/smart-discovery`, `/chat`, `/worker/chat`.
- **5 Tab Role `CUSTOMER`:**
  1. `Beranda` → `/`
  2. `Eksplor` → `/search`
  3. `Pesanan` → `/orders` (mendukung `orderBadgeCount`)
  4. `Keranjang` → `/cart` (badge `cartBadgeCount ?? totalItemCount`)
  5. `Akun` → `/profile`

### 2.4 `Footer` (`src/components/layout/Footer.tsx`)
- **Trust Strip Atas:** `100% Escrow Aman`, `Mitra Terverifikasi KYC`, `Garansi 30–90 Hari`, `Bantuan 24/7`.
- **Info Perusahaan:** `PT Servio Teknologi Indonesia · KBLI 2026`, Hotline `1500-789`, Email `support@servio.id`, Jakarta Selatan.
- **4 Kolom Tautan:** `Layanan Jasa`, `Produk & Mitra`, `Fitur Pintar`, `Bantuan & Legal` + tombol `Kembali ke Atas`.

---

## 3. Location Picker Modal (`LocationPickerModal`)

- **Sumber:** `src/components/features/location/LocationPickerModal.tsx` & `LocationContext`
- **Akses:** Dari Navbar, Hero Landing/Home, Katalog Jasa/Produk, atau CTA di Detail Produk saat di luar jangkauan.
- **Alur & Konten UI:**
  1. **Alert Cakupan:** Informasi filter jarak real-time maksimal **80 km** dari lokasi terpilih.
  2. **Deteksi GPS Cepat:** Kartu dengan tombol `Gunakan GPS` (`detectGps()`), menampilkan spinner `"Mencari GPS..."` lalu menutup modal jika berhasil.
  3. **Buku Alamat Saya (khusus Customer terautentikasi jika `savedAddresses.length > 0`):**
     - Menampilkan daftar alamat tersimpan: `label`, badge `Utama` (`isDefault`), `recipientName`, `phone`, `addressLine`, `district`, `city`, `postalCode`.
     - Klik kartu → langsung memanggil `selectSavedAddress(addr)` dan menutup modal.
  4. **Form Tambah Alamat Baru (Toggle `Tambah Alamat Baru`):**
     - **Input yang dibutuhkan:**
       - `formLabel` (`text`, default `"Rumah"`, quick chips: `Rumah`, `Kantor`, `Apartemen`)
       - `formRecipient` (`text`, prefill `user?.name`)
       - `formPhone` (`text`, prefill `user?.phone`)
       - `<AddressCascadingForm required={true} showRtRw={true} showLandmark={true} showGoogleMap={false} layout="stacked" />`: `province`, `regency/city`, `district`, `village`, `postal_code`, `street_address`, `rt_rw`, `landmark`.
     - **Validasi:** `city` dan `street_address` wajib diisi (jika kosong tampil `formError` inline).
     - **Submit:** Jika customer login, memanggil `profileApi.createAddress(...)` → `refreshAddresses()` → set lokasi aktif ke `LocationContext`.
  5. **Footer Bar:** Menampilkan `location.displayName` + badge `GPS` (jika dari GPS) dan tombol `Selesai`.

---

## 4. Landing Page Utama (`/`)

- **Route URL:** `/`
- **Sumber:** `src/app/(public)/page.tsx`, `src/components/features/home/*`
- **Logika Pemilihan Tampilan (`HomePage`):**
  - Jika login & role operasional (`isOperationalRole(activeRole)`): auto-redirect ke `getRoleDashboard(activeRole)`.
  - Jika login & role `CUSTOMER`: render `<CustomerHomeView />`.
  - Jika Guest: render `<GuestHomeView />` di dalam `<GuestBackdropCanvas>`.

### 4.1 Tampilan Guest (`GuestHomeView`)
1. **Hero Section (2 Kolom, Gradient `#0F4C81`):**
   - **Konten Kiri:**
     - Trust chip (`Escrow S-Pay`) & AI anchor chip (`#uji-diagnosa-ai`)
     - Tagline: `"More Than Service, A Better Everyday."`
     - **Form Pencarian Utama:** Input teks `q` → submit ke `/search?q=...`
     - **Quick Keyword Pills:** `Cuci AC`, `Freon R32`, `Pipa Bocor`, `Tune Up Mobil`, `PCB Kulkas` (klik langsung mencari)
     - **Kontrol Lokasi:** Pill pilih lokasi (`openLocationModal()`), tombol `Aktifkan GPS` (`detectGps()`), status feedback `locationFeedback`
     - Micro-highlight bar kepercayaan
   - **Konten Kanan:** Ilustrasi `<HeroTechnicianIllustration />`.
2. **4-Langkah Perjalanan Layanan (`AnimatedServiceJourney.tsx`):**
   - Tautan `Detail Cara Kerja` (`/how-it-works`)
   - 4 Kartu: `01 Pilih Jasa / Konsultasi`, `02 Survei & Setujui Biaya`, `03 Pengerjaan & Bukti Foto`, `04 Escrow Cair & Garansi`.
3. **Interactive Customer Features Bento (`CustomerFeaturesBento.tsx`):**
   - 4 tab preview interaktif:
     - `SPAY`: Simulasi pelepasan dana escrow 3 tahap (`Rp 220.000`)
     - `QUOTE`: Simulasi persetujuan/penolakan kuotasi dengan potongan biaya survei (`- Rp 50.000`)
     - `PARTS`: 4 kartu sparepart SVG klikable (`Freon R32 Eco`, `Modul PCB Digital`, `Kompresor Inverter`, `Filter AC Anti-Bakteri`) menuju `/products?search=...`
     - `WARRANTY`: Toggle foto `BEFORE` / `AFTER` & pratinjau sertifikat garansi digital 30–90 hari.
4. **Sandbox Uji Diagnosa AI (`AiDiagnosticSandbox.tsx`, anchor `#uji-diagnosa-ai`):**
   - Maskot `<ServioBotVector />` + badge `Estimasi Terlindungi Escrow S-Pay`.
   - Tautan ke AI Penuh (`/smart-discovery`): bertuliskan `"Chat AI Penuh (Login Pelanggan)"` + ikon gembok untuk Guest.
   - **Input & Alur:** Input teks gejala + tombol `Uji AI` (simulasi delay 250ms dengan rule-based `analyzeSymptom(query, services)`) + 4 chip gejala cepat (`AC kamar netes air & tidak dingin`, `MCB listrik turun saat nyalakan alat`, `Kulkas 2 pintu atas dingin bawah tidak`, `Ban mobil kempes atau bocor halus`).
   - **Output yang Ditampilkan:** Badge tingkat urgensi, dugaan penyebab, rekomendasi layanan, estimasi biaya, rekomendasi sparepart, dan CTA ke `/services/${matchedLiveServiceId}` atau `/search?q=...`.
5. **Preview Katalog Dual (`Eksplorasi Resmi Servio`):**
   - Toggle Tab: `JASA` vs `PRODUK`.
   - Grid kategori cepat dari `taxonomyApi.getCategories({ master_code: "JASA"|"PRODUK", status: "ACTIVE" })`.
   - Maksimal 4 kartu `<ServiceCard>` atau `<ProductCard>` dengan rating batch dari `afterSalesApi.public.getBatchRatingsSummary`.
6. **Dual CTA Section (khusus Guest):**
   - Kartu Daftar Pelanggan (`/register`, `/login`) & Kartu Daftar Mitra Bisnis (`/registration`).

### 4.2 Tampilan Customer Terautentikasi (`CustomerHomeView`)
- **Sumber:** `src/components/features/home/CustomerHomeView.tsx`
- **Seksyen & Data yang Ditampilkan:**
  1. **Personal Hero:** Badge akun terverifikasi, sapaan `"Halo, {userName}!"`, pemilih lokasi (`openLocationModal()`), tombol `Deteksi GPS`, form pencarian (`/search?q=...`).
  2. **Customer Control Center (3 Kartu Ringkasan):**
     - **Pesanan Aktif:** Fetch `orderJasaApi.listCustomerOrders({ per_page: 5 })` (ambil status non-terminal pertama selain `CANCELLED`/`COMPLETED`/`VOID`) dan `orderBarangApi.customer.getOrders("processing", 1, 5)`. Menampilkan nomor pesanan, judul/keluhan & tombol `"Pantau Live Tracker"` (`/orders/${id}`), atau empty state `"Standby"` + CTA `"Panggil Teknisi Sekarang"` (`/services`).
     - **Dompet S-Pay:** `<SPayBalanceCard>` menggunakan `useSPay()` (menampilkan `withdrawableBalance`, toggle mata sembunyikan saldo, link ke `/spay`).
     - **Garansi Digital Aktif:** Fetch `afterSalesApi.customer.getWarranties({ state: "active", per_page: 5 })`, menghitung `remainingWarrantyDays`, link ke `/warranties`.
  3. **Tindakan Cepat (6 Tile):**
     - `Panggil Teknisi` (`/services`), `Diagnosa AI` (`/smart-discovery`), `Beli Sparepart` (`/products`), `Aset Rumah Saya` (`/orders`), `Pusat Garansi` (`/warranties`), `Bantuan 24/7` (`/contact`).
  4. **Eksplorasi Katalog Lengkap:**
     - Fetch kategori aktif (`taxonomyApi.getCategories`), hingga 30 jasa (`publicCatalogApi.getCatalog({ limit: "30" })`), hingga 30 produk (`productsApi.list({ scope: "public", limit: 30 })`), dan batch rating (`afterSalesApi.public.getBatchRatingsSummary`).
     - Toggle tab `Jasa Teknisi ({count})` vs `Suku Cadang ({count})`, filter pill domain cepat (fallback `DEFAULT_SERVICE_DOMAINS`), grid kartu dengan kalkulasi jarak `getStoreDistance()`, dan CTA `"Lihat Semua"` ke `/services` atau `/products`.

---

## 5. Komponen Kartu Katalog Reusable

### 5.1 `ServiceCard` (`src/components/features/services/ServiceCard.tsx`)
- **Header Gambar:** Foto layanan (fallback ikon `<Tag>`), link ke `/services/${id}`, badge kanan-atas `Tersedia Garansi` (jika `warrantyEnabled || warrantyDays > 0`), badge kiri-bawah status survei (`Gratis Survei` / `Survei: Rp...` / `Survei Opsional`), badge kanan-bawah jarak GPS (`±X km`).
- **Body:** Pill kategori, judul jasa (link ke `/services/${id}`), box provider (nama + badge `Resmi`, link ke `/providers/${providerId}`), estimasi durasi (`Pengerjaan: X - Y Jam/Menit/Hari`), rating gabungan (`(service.rating + provider.rating) / 2` atau salah satu yang tersedia; `"Belum ada penilaian"` jika kosong), harga (`Rentang Biaya` atau `Mulai Dari` format `Rp`), tombol `Detail`.

### 5.2 `ProductCard` (`src/components/features/products/ProductCard.tsx`)
- **Header Gambar:** Foto produk (`object-contain`, fallback `<Package>`), link ke `/products/${productId}`, badge stok kanan-atas (`Habis`, `Sisa X`, atau `Siap`).
- **Body:** Pill kategori, badge `Tersedia Garansi` (parsing `warrantyPolicy`), judul produk, nama toko + jarak (`distanceStr`), tag kompatibilitas (jika ada), jumlah varian & merek (`{N} Varian • {brandName}`), rating pill (`"Belum ada penilaian"` jika 0), rentang/harga resmi (`Rp`), dan tombol `+ Keranjang` (`onAddToCart`, disabled jika stok habis) atau `Detail`.

### 5.3 `ProviderCard` (`src/components/features/providers/ProviderCard.tsx`)
- Avatar inisial (`avatarInitials`), nama mitra (`/providers/${id}`), badge `Terverifikasi`, rating (`rating.toFixed(1)`) & jumlah `completedJobs servis selesai`, jam operasional, `Radius {workRadiusKm} km ({city})`, chip keahlian (`specialties`), tombol `Lihat Profil` (`/providers/${id}`) dan `Booking Teknisi`.

---

## 6. Halaman Informasi Publik (`/how-it-works`, `/faq`, `/contact`)

### 6.1 Cara Kerja (`/how-it-works`)
- **Sumber:** `src/app/(public)/how-it-works/page.tsx` (Statis, tanpa API).
- **Konten:** `<PageHeader>` breadcrumb, kartu explainer `"Standar Operasional 4 Langkah"`, 4 kartu detail (`01 Cari Layanan & Diagnosa Cepat`, `02 Jadwalkan & Amankan Uang Pembayaran`, `03 Pengerjaan Teknisi Terstandar`, `04 BAST Digital, Garansi & Selesai`), dan CTA jaminan Escrow menuju `/services`.

### 6.2 FAQ & Perlindungan Garansi (`/faq`)
- **Sumber:** `src/app/(public)/faq/page.tsx` (Statis, 12 item `FAQS_DATA`, tanpa API).
- **Input & Interaksi:**
  - `searchQuery` (input teks filter pertanyaan/jawaban + tombol `Reset`)
  - 6 filter pill kategori: `ALL`, `WARRANTY`, `ESCROW`, `SERVICE`, `PARTS`, `PARTNERS`
  - Accordion FAQ (`expandedFaqId`, default `"faq-w-1"`)
- **Konten:** Hero + search, 4 pilar perlindungan konsumen, banner 3 langkah klaim garansi, accordion 12 FAQ, empty state pencarian, dan CTA ke `/contact` & `/how-it-works`.

### 6.3 Hubungi Kami (`/contact`)
- **Sumber:** `src/app/(public)/contact/page.tsx`
- **4 Kartu Channel:** Live Chat (`/chat/conv-order-normal-progress`), WhatsApp Resmi (`wa.me/6281198765432`), Call Center Darurat (`tel:1500789`), Email (`mailto:support@servio.id`).
- **Form Tiket Bantuan:**
  - Input: `name` (`required`), `email` (`email`, `required`), `phone` (`tel`, opsional), `category` (`select`: `SERVICE_ORDER | PAYMENT_ESCROW | WARRANTY_CLAIM | PARTS_RETURN | PARTNERSHIP | OTHER`), `orderId` (opsional), `subject` (opsional), `message` (`textarea`, `required`), file lampiran (`image/*,.pdf`, hanya membaca nama file).
  - **Perilaku Submit:** Simulasi `setTimeout` 900ms menghasilkan nomor tiket acak `SRV-TCK-XXXXXX` (belum memanggil API backend).
- **Sidebar:** Tabel SLA respon, alamat kantor (`Menara Servio Indonesia`, Jakarta Selatan), banner tautan ke `/faq`.
