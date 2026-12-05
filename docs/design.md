# SERVIO Mobile — Design System & UI Architecture Specification (`design.md`)

> **Platform:** Flutter (`servio_mobile`, Dart SDK `^3.9.2`, target Android & iOS)  
> **Cakupan Role:** **Customer (Pelanggan)** & **Worker (Teknisi Lapangan)**  
> **Arah Visual:** *Modern Precision & Trustworthy Glass* — memadukan sistem warna & tipografi resmi web `servio_web_13` dengan sentuhan *Liquid Glass* modern, navigasi bawah mengambang ala Telegram, ikon beranimasi, serta ilustrasi 3D/isometrik yang hidup.  
> **Status Dokumen:** Spesifikasi Desain & Token UI (belum ada implementasi kode Flutter; tidak mengubah `servio_web_13`).

---

## 1. Identitas Brand & Aset Visual Resmi

- **Tagline Resmi:** `"More Than Service, A Better Everyday."`
- **Aset Resmi (`docs/assets/`):**
  1. [logo_servio.png](./assets/logo_servio.png) — Logomark pita 3D merah–biru (`#F43F5E` → `#0F4C81`) tanpa teks. Pada **Splash Screen** dan **Header**, wajib dipasangkan dengan wordmark `"Servio"` (font `Sora Bold`) agar terbaca jelas.
  2. [logo-Spay.png](./assets/logo-Spay.png) — Logomark dompet 3D huruf `"S"` untuk identitas **Escrow & S-Pay**.
- **Bahasa UI:** Bahasa Indonesia (selaras dengan seluruh backend & web `servio_web_13`).

---

## 2. Rekomendasi Tech Stack & Library Pihak Ketiga (`pub.dev`)

Seluruh paket di bawah dipilih untuk Flutter modern (engine **Impeller**), ringan di 60–120fps, dan mendukung Light/Dark Mode:

| Kebutuhan | Rekomendasi Utama (`pub.dev`) | Alternatif / Pendukung | Alasan & Catatan Teknis |
| :--- | :--- | :--- | :--- |
| **Effect Glass & Liquid Glass** | **`liquid_glass_renderer`** | Built-in `BackdropFilter` + `ImageFilter.blur` | Menghasilkan efek refraksi tepi bevel & *specular highlight* ala iOS/Telegram via Impeller GPU shader (otomatis fallback ke `FakeGlass` pada perangkat non-GPU). Dipakai untuk elemen hero (Floating Bottom Bar & overlay kunci). |
| **Telegram-Style Bottom Bar** | **Custom Capsule Widget** berbasis `liquid_glass_renderer` + `flutter_animate` | `liquid_glass_bottom_navbar_plus` / `liquid_glass_bottom_nav` | Custom capsule memberi kontrol 100% terhadap: (1) kapsul mengambang *full-pill*, (2) *active oval pill* di belakang tab aktif, (3) badge pill merah `#F43F5E` seperti screenshot Telegram, dan (4) adaptasi dinamis 5 tab Customer vs 4 tab Worker. |
| **Icon Terbaru & Konsisten Web** | **`phosphor_flutter`** | `hugeicons`, `lucide_icons_flutter` | Selaras 100% dengan `@phosphor-icons/react` yang dipakai di web `servio_web_13`. Memiliki 6 weight (`Thin`, `Light`, `Regular`, `Bold`, `Fill`, `Duotone`) sehingga transisi tab aktif (`Regular` → `Fill`/`Duotone`) terlihat sangat rapi. |
| **Icon Beranimasi** | **`flutter_animate`** (pada ikon Phosphor) + **`lordicon`** | `flutter_lucide_animated`, `rive` | `flutter_animate` memberi efek *spring bounce*, *pulse*, dan *micro-shake* yang ringan pada setiap interaksi ikon; `lordicon` (atau `rive`) dipakai untuk ikon fitur kunci beranimasi penuh (Notifikasi, AI, Garansi, Sukses Bayar). |
| **3D & Animasi Interaktif** | **`rive`** (`.riv`) + **`flutter_animate`** | **`flutter_3d_controller`** (`.glb`/`.gltf`), **`lottie`**, **`model_viewer_plus`** | **Rive** sangat kecil (puluhan KB), 60–120fps native, dan memiliki *State Machine* sehingga ilustrasi 3D/isometrik di **5 Slide Onboarding** (`docs/kebutuhan/03`) bisa bereaksi halus terhadap *swipe* jari. Untuk objek 3D nyata yang bisa diputar 360° (opsional 1–2 showcase), gunakan `flutter_3d_controller`. |
| **Konsep Visual Isometrik** | **Rancangan Konsep `anatomy`** → produksi ke **Rive / Lottie / `.glb`** | `flutter_svg` untuk vektor statis | Objek isometrik presisi tinggi (unit AC, peta tracking, brankas S-Pay, sertifikat garansi) dirancang secara konseptual dengan prinsip `anatomy`, lalu diekspor ke format native Flutter (`.riv`/`.lottie`/`.glb`) agar tetap 60fps tanpa beban WebView di setiap slide. |
| **Tipografi** | **Local Font Bundling** (`Sora`, `Plus Jakarta Sans`, `Satisfy`) + `google_fonts` | — | File font dari `servio_web_13/src/fonts/` dibundel lokal di `assets/fonts/` (`.ttf`/`.otf`) agar Splash Screen & seluruh layar langsung ter-render instan (0ms) tanpa bergantung koneksi internet. |
| **Haptic & Shimmer** | Built-in `HapticFeedback` (`services.dart`) + `shimmer` / `flutter_animate` | — | Memberikan umpan balik sentuhan fisik halus saat pindah tab Bottom Bar atau konfirmasi aksi penting. |

---

## 3. Sistem Warna Lengkap (Light Mode & Dark Mode)

### 3.1 Palet Light Mode (100% Menyesuaikan `servio_web_13/src/app/globals.css`)

| Token | Hex | Kegunaan |
| :--- | :---: | :--- |
| **`primary`** | `#0F4C81` | CTA utama, active tint, header hero |
| **`primaryDark`** | `#0B3860` | Pressed state tombol, gradient gelap |
| **`primaryLight`** | `#1A64A3` | Hover/highlight biru sekunder |
| **`secondary`** | `#F43F5E` | Badge notifikasi ala Telegram, aksen CTA penting, highlight promo |
| **`secondaryDark`** | `#E11D48` | Pressed state aksen rose |
| **`secondaryLight`** | `#FB7185` | Gradien & tint ringan |
| **`sky`** / **`skyLight`** | `#E0F2FE` / `#F0F9FF` | Latar stage visual Onboarding, badge info, chip lokasi |
| **`ivory`** / **`ivoryLight`** | `#FFF8F1` / `#FFFCF9` | Latar hangat kartu rekomendasi/fitur |
| **`background`** | `#FFFFFF` | Latar dasar layar bersih |
| **`surfaceSubtle`** | `#F8FAFC` | Latar halaman scrollable / section pemisah |
| **`surfaceSoft`** | `#F1F5F9` | Latar input pill, search bar, inactive chip |
| **`border`** | `#E2E8F0` | Garis tepi card & divider halus |
| **`textPrimary`** | `#172033` | Judul & isi teks utama |
| **`textSecondary`** | `#64748B` | Subjudul & deskripsi |
| **`textMuted`** | `#94A3B8` | Placeholder, timestamp, ikon non-aktif |
| **`textDisabled`** | `#CBD5E1` | State non-aktif |
| **`success`** / `Subtle` | `#10B981` / `#ECFDF5` | Status selesai, terverifikasi, disetujui |
| **`warning`** / `Subtle` | `#F59E0B` / `#FFFBEB` | Menunggu persetujuan, SLA berjalan, hati-hati |
| **`error`** / `Subtle` | `#EF4444` / `#FEF2F2` | Dibatalkan, gagal bayar, peringatan K3 |
| **`info`** / `Subtle` | `#8B5CF6` / `#F5F3FF` | Info AI Diagnosa, garansi, reputasi |

### 3.2 Palet Dark Mode — *Deep Navy-Slate* (Saran Penyesuaian dari Warna Web)

Menggunakan warna gelap bernuansa biru malam (*Midnight Navy-Slate*) alih-alih hitam pekat `#000000`, agar harmonis dengan identitas `#0F4C81` dan tetap nyaman dipandang malam hari maupun oleh teknisi lapangan:

| Token | Hex Dark Mode | Penyesuaian & Alasan Kontras |
| :--- | :---: | :--- |
| **`background`** | `#090E1A` | Latar dasar gelap bernuansa navy dalam |
| **`surfaceCard`** | `#111A2C` | Permukaan card standar (naik 1 tingkat dari background) |
| **`surfaceElevated`** | `#1A263E` | Modal, bottom sheet, input aktif (dasar glass di opacity `0.72`) |
| **`surfaceSoft`** | `#162035` | Search bar & chip non-aktif |
| **`border`** | `#24324D` | Garis tepi halus (atau putih `0.12` pada komponen glass) |
| **`primaryFilled`** | `#0F4C81` / `#1A64A3` | Tetap mempertahankan biru Servio untuk background tombol filled (teks `#FFFFFF`) |
| **`primaryBright`** | `#3898EC` | **Wajib dinaikkan** untuk teks link, ikon tab aktif di Bottom Bar Telegram, dan border fokus (karena `#0F4C81` terlalu gelap di atas `#090E1A`) |
| **`secondary`** | `#FB7185` | Varian rose sedikit lebih terang agar tajam di atas gelap (badge Telegram tetap `#F43F5E` dengan teks `#FFFFFF`) |
| **`textPrimary`** | `#F8FAFC` | Teks judul & body utama (nyaman tanpa silau ekstrem) |
| **`textSecondary`** | `#94A3B8` | Subjudul & deskripsi |
| **`textMuted`** | `#64748B` | Placeholder & label sekunder |
| **`success`** | `#34D399` | Tint latar `#34D399` opacity `0.15` |
| **`warning`** | `#FBBF24` | Tint latar `#FBBF24` opacity `0.15` |
| **`error`** | `#F87171` | Tint latar `#F87171` opacity `0.15` |
| **`info`** | `#A78BFA` | Tint latar `#A78BFA` opacity `0.15` |

### 3.3 Gradien Brand & Mekanisme Switcher Tema
- **Brand Gradient:** `LinearGradient(#F43F5E → #0F4C81, 135°)` untuk tombol aksen spesial AI / S-Pay / progress bar.
- **Ambient Glow Mesh (Background Onboarding & Home Hero):**
  - *Light Mode:* Putih `#FFFFFF` dengan radial halus `#E0F2FE` (50%), `#FFF8F1` (60%), dan `#F43F5E` (4%).
  - *Dark Mode:* `#090E1A` dengan radial halus `#0F4C81` (25%) dan `#F43F5E` (8%).
- **Tombol Ganti Tema Gelap (`ThemeModeSwitcher`):**
  - Mendukung **3 mode**: `Ikuti Sistem` (`ThemeMode.system`), `Terang` (`ThemeMode.light`), `Gelap` (`ThemeMode.dark`).
  - Disimpan secara persisten di storage lokal (`shared_preferences`) dan dapat diakses cepat dari toggle chip di halaman **Profil** (Customer & Worker) serta ikon cepat di header **Beranda / Onboarding**.

---

## 4. Sistem Tipografi & Skala Ukuran Font (`sp`)

- **Font Display / Heading / Nominal Angka:** **`Sora`**
- **Font Body / Form / Label:** **`Plus Jakarta Sans`**
- **Font Aksen Dekoratif (opsional):** **`Satisfy`**

| Level | Font & Weight | Ukuran (`sp`) | Line Height | Letter Spacing | Pemakaian |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Display Hero** | `Sora Bold` (700) | `28 – 30` | `1.20` | `-0.5` | Saldo S-Pay, total angka hero dashboard |
| **H1 / Page Title** | `Sora Bold` (700) | `22 – 24` | `1.25` | `-0.3` | Headline 5 slide Onboarding, judul layar utama |
| **H2 / Section Title** | `Sora SemiBold` (600) | `18` | `1.30` | `-0.2` | Judul seksi Beranda, judul Bottom Sheet & Modal |
| **H3 / Card Title** | `Sora SemiBold` (600) | `15 – 16` | `1.35` | `0.0` | Judul layanan/produk, judul kartu order/tugas |
| **Body Primary** | `Plus Jakarta Sans Regular/Medium` | `14` | `1.50` | `0.0` | Paragraf, deskripsi keluhan, chat bubble, isi input |
| **Body Secondary** | `Plus Jakarta Sans Regular` | `13` | `1.45` | `0.0` | Subjudul kartu, ringkasan alamat, info teknisi |
| **Caption / Helper** | `Plus Jakarta Sans Medium` | `12` | `1.40` | `0.1` | Tanggal, jam jadwal, catatan kaki form |
| **Micro / Nav Label** | `Plus Jakarta Sans SemiBold` | `10.5 – 11` | `1.20` | `0.2` | Label tab Bottom Bar, pill status *(jangan < `10sp`)* |

- **Aturan `TabularFigures` (`FontFeature.tabularFigures()`):** Wajib aktif pada seluruh harga (`Rp`), rincian biaya, saldo S-Pay, dan *countdown timer* (batas bayar 6 jam, SLA 72 jam, cooldown OTP 30 detik) agar lebar angka tidak goyang saat berdetak.

---

## 5. Sistem Spacing, Radius Card & Elevation (`dp`)

### 5.1 Skala Spacing (Kelipatan `4dp` / `8dp`)
- `4dp` (`xs`): Jarak ikon & teks dalam chip, jarak antar elemen rapat.
- `8dp` (`sm`): Jarak antar item dalam 1 kartu, gap vertikal antar elemen form.
- `12dp` (`md`): Padding internal tombol, gap antar chip filter.
- `16dp` (`lg`): Padding standar sisi layar (*horizontal screen margin*) & padding dalam card.
- `20dp` (`xl`): Padding kartu hero / modal / bottom sheet.
- `24dp` (`2xl`): Jarak antar section besar di satu halaman.
- **Bottom Safe Clearance:** Setiap halaman yang menampilkan Telegram Floating Bottom Bar wajib memberi *bottom scroll padding* tambahan (`~96dp + MediaQuery.paddingOf(context).bottom`) agar kartu paling bawah tidak pernah tertutup bar mengambang.

### 5.2 Skala Radius (`dp`) & Aturan *Concentric Radius*
- **`8dp`:** Badge kecil, tag kategori, thumbnail mini.
- **`14dp`:** Input text field, tombol aksi standar, dropdown.
- **`16dp`:** **Card Standar** (kartu Jasa, Produk, Order, Tugas Worker, Rekening S-Pay).
- **`24dp`:** **Card Hero / Featured**, Dialog Modal, sudut atas Bottom Sheet.
- **`28dp`:** **Stage Visual 3D Onboarding** (`docs/kebutuhan/03`).
- **`999dp` (Full Pill):** **Telegram Floating Bottom Bar**, Search Pill Hero, CTA Onboarding ala Gojek, Status Badge Pill.
- **Aturan Concentric Radius:** Elemen bersarang di dalam card mengikuti rumus **`radiusDalam = radiusLuar - padding`**. Contoh: Card beradius `16dp` dengan padding `8dp` memakai thumbnail beradius `8dp` (`16 - 8`); stage `28dp` dengan padding `12dp` memakai kartu dalam `16dp`.

### 5.3 Elevation & Shadow
- **Light Mode:** Jangan gunakan bayangan hitam pekat (`Colors.black`). Gunakan **Soft Blue-Tinted Shadow** berbasis `#0F4C81` (selaras `.shadow-servio-sm/md/lg` di web):
  - `shadowSm`: `Offset(0, 2)`, blur `8`, `#0F4C81` opacity `0.05`
  - `shadowMd`: `Offset(0, 8)`, blur `18`, `#0F4C81` opacity `0.08`
  - `shadowLg` (Floating Bar / Modal): `Offset(0, 14)`, blur `28`, `#0F4C81` opacity `0.12`
- **Dark Mode:** Kurangi shadow, gantikan pemisahan kedalaman dengan **border 1px halus** (`#24324D` atau putih `0.10–0.14` pada glass) + perbedaan luminance layer (`#090E1A` → `#111A2C` → `#1A263E`).

---

## 6. Aturan Efek Glass (`Glassmorphism & Liquid Glass`)

Agar tampilan terasa mewah tanpa mengorbankan performa maupun keterbacaan teks:

| Tier Permukaan | Implementasi | Parameter Visual | Aturan Pemakaian |
| :--- | :--- | :--- | :--- |
| **Tier 1: Solid Surface** | `Container` / `Card` solid + border `1dp` | Light: `#FFFFFF` + `#E2E8F0`; Dark: `#111A2C` + `#24324D` | Seluruh kartu daftar panjang (katalog, list order, form input) agar *scrolling* tetap 120fps. |
| **Tier 2: Frosted Glass Overlay** | `ClipRRect` + `BackdropFilter` | Blur `sigma: 16`, Light: `#FFFFFF` (`0.78`) + border `#FFFFFF` (`0.60`); Dark: `#1A263E` (`0.72`) + border `#FFFFFF` (`0.12`) | Sticky header bar, floating checkout/cart bar, kartu status overlay di atas peta tracking. *(Maksimal 2 lapisan blur aktif bersamaan per layar).* |
| **Tier 3: Liquid Glass Hero** | **`liquid_glass_renderer`** | Refraksi tepi bevel + *specular glint* + blur dinamis | Khusus **Telegram Floating Bottom Bar** dan tombol/pill hero spesial di atas ilustrasi berwarna. |

---

## 7. Spesifikasi Telegram-Style Floating Bottom Bar

Mengacu langsung pada screenshot Telegram yang diberikan user, dengan penyesuaian tema Servio:

### 7.1 Anatomi Visual
- **Posisi & Ukuran:** Mengambang di bawah layar (`margin horizontal: 16dp`, `margin bottom: max(12dp, safeAreaBottom)`), tinggi `64dp`, sudut **`999dp` (Full Pill)**.
- **Permukaan:** `Tier 3 Liquid Glass` (Light: kaca putih frosted `rgba(255,255,255,0.78)` + bayangan biru lembut; Dark: kaca gelap translucent `rgba(22,32,53,0.78)` + garis glint putih tipis di sisi atas seperti pada gambar Telegram).
- **Tab Item & Active Oval Pill:**
  - Setiap item berisi **Ikon (`22–24dp`)** + **Label pendek 1 kata (`10.5sp`)**.
  - Tab aktif dibungkus **Active Oval Pill Highlight** (`borderRadius: 999dp`, Light: `#0F4C81` opacity `0.10`; Dark: `#FFFFFF` opacity `0.12` — persis seperti oval highlight pada tab *Chats* di screenshot Telegram!).
  - Warna ikon & label aktif: `#0F4C81` (Light) / `#3898EC` (Dark). Non-aktif: `#475569` (Light) / `#CBD5E1` (Dark).
- **Badge Pill Merah (Ala Telegram):**
  - Posisi: pojok kanan atas ikon.
  - Warna: `#F43F5E` (or `#EF4444` untuk alert urgent), teks `#FFFFFF` `10sp Bold`, bentuk pill `999dp` (mendukung angka seperti `2`, `9+`, atau tanda `!` untuk aksi mendesak).

### 7.2 Konfigurasi Tab per Role, Top Header & Aturan Tampil
- **Role `CUSTOMER` (5 Tab Bottom Bar + Top Header ala Shopee):**
  - **Top Header Customer:** `Search Bar (+ 📷 AI)` | `🛒 Keranjang (badge)` | `💬 Chat (badge)` + bar `📍 Lokasi GPS` di bawahnya.
  - **Bottom Bar Customer (5 Tab):**
    1. `Beranda` (Phosphor `house`) — Super-Home ala Gojek (S-Pay bar + Grid 6 Kategori Besar + Feed 2-kolom ala Shopee)
    2. `Tanya AI` (Phosphor `sparkle`) — Smart Discovery AI (`/smart-discovery`)
    3. `Pesanan` (Phosphor `receipt` + badge jumlah order aktif/butuh aksi) — Order Jasa `05B` & Order Barang `05A`
    4. `Notif` (Phosphor `bell` + badge jumlah belum dibaca) — Update Pesanan, Diagnosa, Garansi, S-Pay, Maintenance & Promo
    5. `Akun` (Phosphor `userCircle`) — Personal Hub ala Shopee (*Pesanan Saya*, S-Pay, Garansi, Maintenance, Logbook, Alamat, Keamanan, Tema, Bantuan)
- **Role `WORKER_TECHNICIAN` (4 Tab Bottom Bar — persis proporsi screenshot Telegram!):**
  - **Top Header Worker:** Identitas Teknisi & Bengkel Naungan | Toggle **`Siap Bertugas (Online)` ↔ `Istirahat`** | Ikon **`🔔 Notif`**.
  - **Bottom Bar Worker (4 Tab):**
    1. `Dashboard` (Phosphor `house`) — 4 KPI, Hero Tugas Aktif, Antrean Hari Ini, Checklist APD K3, Shortcut SOP
    2. `Pekerjaan` (Phosphor `wrench` + badge tugas masuk/hari ini) — 6 Tab `05B` + Garansi Rework
    3. `Chat` (Phosphor `chatCircleText` + badge unread) — Chat Realtime Pelanggan & Provider
    4. `Profil` (Phosphor `userCircle`) — Shopee Hub Teknisi (Foto, Kompetensi, GPS Telemetry, Buku Saku Panduan SOP, Tema, Keamanan)
- **Layar di mana Bottom Bar DISEMBUNYIKAN:** Splash Screen, Onboarding, Login/Register/OTP/Aktivasi, Ruang Chat (`/chat`, `/worker/chat`), serta halaman aksi terfokus (*Booking Wizard*, *Cart*, *Checkout*, *Payment Gateway*, *Detail Order/Kerjaan*, *Detail Produk/Jasa*, *Storefront*). *(Catatan: Rincian lengkap konten tiap menu tersedia di [navigasi-menu.md](./navigasi-menu.md)).*

---

## 8. Spesifikasi Ikon, Animasi & 3D

1. **Pola Ikon (`phosphor_flutter`):**
   - State normal: `PhosphorIconsRegular` (stroke rapi).
   - State aktif / terpilih: transisi ke `PhosphorIconsFill` atau `PhosphorIconsDuotone` disertai animasi *scale spring* (`1.0 → 1.14 → 1.0`, `180ms`) via `flutter_animate`.
2. **Ikon Beranimasi Khusus (`lordicon` / `rive`):**
   - Dipakai pada titik momen emosional: Lonceng notifikasi berdering saat ada pesan/order baru, AI Sparkle/Bot berdenyut, Ikon Sukses Pembayaran, & Perisai Garansi S-Pay.
3. **Visual 3D & Isometrik (`rive` / `flutter_3d_controller`):**
   - **Splash Screen:** Animasi scale + fade `logo_servio.png` (`easeOutBack`), diikuti slide-up wordmark `"Servio"` & tagline.
   - **5 Slide Onboarding (`docs/kebutuhan/03`):** Stage atas `28dp` berisi objek 3D/isometrik `.riv` yang terhubung ke `PageController` sehingga rotasi/elemennya merespons *swipe* horizontal secara *real-time*.
   - **Detail Produk / S-Pay:** Mendukung transisi *Hero Animation* pada foto produk & animasi angka berputar (*count-up*) saat saldo S-Pay dimuat.

---

## 9. Standar Motion & Haptic Feedback

### 9.1 Durasi & Kurva Animasi (Selaras Web `globals.css`)
| Kategori | Durasi | Kurva | Contoh Penggunaan |
| :--- | :---: | :--- | :--- |
| **Instant / Micro** | `80ms – 120ms` | `Curves.easeOut` | Tekan tombol (*scale 0.97*), toggle checkbox/switch |
| **Fast** | `180ms` | `Curves.easeOutCubic` | Pergeseran *Active Pill* di Telegram Bottom Bar, ganti tab |
| **Default** | `220ms` | `Cubic(0.16, 1, 0.3, 1)` | Buka/tutup kartu expandable, filter chip |
| **Comfort / Sheet** | `280ms – 360ms` | `Curves.easeOutQuart` | Munculnya Modal Bottom Sheet, transisi antar halaman |
| **Hero / Onboarding** | `450ms – 600ms` | `Curves.easeOutBack` | Animasi Splash Screen, masuknya elemen slide Onboarding |

### 9.2 Peta Haptic Feedback & Reduced Motion
- **Tab Bottom Bar / Pill Filter:** `HapticFeedback.selectionClick()`
- **Tambah ke Keranjang / Kirim Pesan / Toggle Readiness Worker:** `HapticFeedback.lightImpact()`
- **Persetujuan Biaya / Bayar / Konfirmasi Kerja Selesai / Tolak Tugas:** `HapticFeedback.mediumImpact()`
- **Aksesibilitas Motion:** Menghormati `MediaQuery.disableAnimationsOf(context)` — jika aktif, matikan animasi berulang/paralaks dan ganti dengan *fade* instan.

---

## 10. Sistem Komponen State Global & Pola Interaksi Mobile

1. **Loading State:**
   - Daftar & kartu: **Shimmer Skeleton** beradius sama persis dengan card target (Light: `#F1F5F9` → `#E2E8F0`; Dark: `#111A2C` → `#1E293B`).
   - Aksi penuh layar (checkout/payment check): Overlay glass transparan dengan logo/spinner Servio.
2. **Empty State:** Ilustrasi ikon lembut (`64dp`), judul singkat (`H3`), deskripsi 1–2 baris mengapa kosong, dan maksimal 1 tombol CTA pemulihan (mis. `"Cari Layanan"` atau `"Reset Filter"`).
3. **Error & Offline State:** Banner slim di atas layar saat offline; Error card dengan pesan jelas + tombol `"Coba Lagi"`.
4. **Feedback Toast / Floating Alert:** Pill mengambang di atas Bottom Bar (`margin bottom` dinamis) dengan ikon status (`Success`/`Warning`/`Error`) yang hilang otomatis dalam `3 detik`.
5. **Bottom Sheet Standar (Pengganti Modal Web di Mobile):**
   - Seluruh modal web yang padat (Filter Katalog, Pilih Alamat, Pilih Varian Produk, Pilih Sumber Sparepart, Form Diagnosa Worker) diadaptasi di mobile menjadi **Modal Bottom Sheet** dengan radius atas `24dp`, drag handle bar `36x4dp` di atas, dan tombol CTA sticky di bawah.

---

## 11. Aksesibilitas & Adaptasi Khusus Mode Worker vs Customer

### 11.1 Standar Aksesibilitas Umum
- **Minimum Touch Target:** Semua tombol, ikon klikable, dan tab minimal **`48 x 48dp`**.
- **Rasio Kontras:** Minimal **`4.5:1`** untuk teks normal dan **`3:1`** untuk teks besar/ikon aktif (baik di Light maupun Dark Mode, terutama teks di atas lapisan Glass).
- **Dynamic Text Scaling:** Layout kartu harus mendukung `textScaler` tanpa *overflow* (`Flexible` / `Expanded` + `maxLines` terukur).

### 11.2 Penyesuaian Khusus Role Worker (Teknisi Lapangan)
- **Keterbacaan Outdoor (Sinar Matahari):** Di layar kerja aktif (`/worker/dashboard` & `/worker/jobs/[jobId]`), tombol aksi dominan (*Terima Tugas*, *Mulai OTW*, *Tiba di Lokasi*, *Selesai Pengerjaan*) wajib memakai **solid fill kontras tinggi** (`#0F4C81` / `#10B981` / `#F59E0B` dengan teks `#FFFFFF` Bold), **bukan** tombol transparan/glass tipis agar tetap jelas terbaca teknisi di luar ruangan.
- **Persistent Readiness Pill:** Header Dashboard Worker selalu menampilkan status **Online (`#10B981`) / Istirahat (`#F59E0B`)** yang mudah dijangkau 1 tap.
- **Keamanan Data:** Jangan tampilkan komponen potongan biaya platform pada ringkasan pekerjaan Worker (sesuai aturan tampilan `ServiceOrderDetailLayout` role `WORKER` di `docs/worker/04`).

---

## 12. Checklist Verifikasi Kelengkapan `design.md`

- [x] **1. Effect Glass:** Strategi 3-tier termasuk `liquid_glass_renderer` & aturan performa `BackdropFilter`
- [x] **2. Bottom Bar ala Telegram:** Kapsul mengambang *full-pill*, glass blur, active oval pill, badge pill merah, 5 tab Customer vs 4 tab Worker
- [x] **3. Icon Modern & Beranimasi:** `phosphor_flutter` (selaras web) + `flutter_animate` + `lordicon` / `rive`
- [x] **4. 3D & Animasi:** `rive` State Machine untuk Onboarding 5 slide + opsi `flutter_3d_controller` & konsep `anatomy`
- [x] **5. Warna Web:** 100% selaras token `#0F4C81`, `#F43F5E`, `#E0F2FE`, `#FFF8F1`, netral & semantik dari `globals.css`
- [x] **6. Saran Tema Gelap (Dark Mode):** Palet *Deep Navy-Slate* (`#090E1A`, `#111A2C`, `#1A263E`) + penyesuaian `#3898EC` & `#FB7185` untuk kontras + 3-mode Theme Switcher
- [x] **7. Font Terbaik:** `Sora` + `Plus Jakarta Sans` (+ `Satisfy` opsional) dengan local font bundling
- [x] **8. Skala Ukuran Font (`sp`):** Lengkap dari Display Hero (`28–30sp`) hingga Micro Nav Label (`10.5–11sp`) + `TabularFigures`
- [x] **9. Radius Card (`dp`):** `8`, `14`, `16`, `24`, `28`, `999` + aturan *Concentric Radius*
- [x] **10. 6 Tambahan Penting yang Disetujui:** Aturan GPU Glass, Spacing & Bottom Clearance, Motion & Haptics, Komponen State Global, Aksesibilitas & Tabular Figures, serta Adaptasi Khusus Role Worker
- [x] **Integritas Workspace:** Diselaraskan dengan [navigasi-menu.md](./navigasi-menu.md), tanpa implementasi kode Flutter dan tanpa mengubah `servio_web_13`.
