# 00 — Index & Ringkasan Keputusan Brainstorming (Splash, Onboarding, Login & Register Customer)

> **Fase:** Brainstorming & Analisis Kebutuhan Awal Aplikasi Mobile (`servio_mobile` — Flutter)  
> **Keputusan Terpilih:** **Opsi B** (Alur Pembuka ala Gojek: `Splash Screen` → `Onboarding Carousel` → `Masuk / Daftar Pelanggan / Jelajahi sebagai Tamu`, dengan **Register Customer Ringkas 2-Langkah** dan **Login 1-Pintu untuk Customer & Worker**).  
> **Batasan:** Dokumen kebutuhan & desain konsep; **belum ada implementasi kode Flutter** dan **tidak ada perubahan pada `servio_web_13`**.

---

## 1. Daftar Dokumen (`docs/kebutuhan/`)

| File | Isi & Cakupan |
| :--- | :--- |
| [00-INDEX-KEBUTUHAN-AWAL-MOBILE.md](./00-INDEX-KEBUTUHAN-AWAL-MOBILE.md) | Ringkasan keputusan Opsi B, diagram alur gerbang awal aplikasi, dan daftar aset resmi di `docs/assets/` |
| [01-ANALISIS-EKOSISTEM-11-ROLE-DAN-MANFAAT-CUSTOMER.md](./01-ANALISIS-EKOSISTEM-11-ROLE-DAN-MANFAAT-CUSTOMER.md) | Analisis menyeluruh **11 role & seluruh fitur** `servio_web_13`, serta pemetaan **tujuan, manfaat, perlindungan, dan keuntungan nyata bagi Customer** |
| [02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md](./02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md) | Analisis detail data & alur **Login** (1-pintu Customer & Worker + Lupa Password + Aktivasi Undangan Worker) serta **Register Customer** (perbandingan Web 3-Step vs Mobile Opsi B 2-Step Ringkas + Progressive Address/NIK + gap backend) |
| [03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md](./03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md) | Rekomendasi matang **Splash Screen** (berbasis `docs/assets/logo_servio.png`) & **Landing Page / Onboarding** (5 slide informatif bergaya carousel ala Gojek, konsep visual 3D/isometrik beranimasi dengan catatan untuk `design.md`, copywriting penumbuh kepercayaan, dan CTA Opsi B) |
| [04-CHECKLIST-VERIFIKASI-KEBUTUHAN.md](./04-CHECKLIST-VERIFIKASI-KEBUTUHAN.md) | Checklist verifikasi akhir untuk memastikan seluruh arahan, fitur, role, data, dan aset sudah tercatat lengkap |

---

## 2. Alur Gerbang Pembuka Aplikasi (`Opsi B`)

```text
[Buka Aplikasi]
      │
      ▼
┌──────────────────────────────────────────────────────────┐
│ 1. SPLASH SCREEN                                         │
│ - Tampilkan logo resmi (docs/assets/logo_servio.png)     │
│ - Wordmark "Servio" + Tagline                            │
│ - Cek penyimpanan lokal: token sesi & flag onboarding    │
└─────┬──────────────────────┬───────────────────────┬─────┘
      │ Ada token valid      │ Token tidak ada,      │ Token tidak ada,
      │ (GET /auth/me)       │ sudah pernah          │ belum pernah
      │                      │ onboarding            │ onboarding
      ▼                      ▼                       ▼
┌───────────────┐   ┌─────────────────┐    ┌───────────────────────────┐
│ Routing Role: │   │ Layar Login /   │    │ 2. LANDING / ONBOARDING   │
│ - CUSTOMER    │   │ Pintu Masuk     │◄───┤ - Carousel 5 Slide 3D/    │
│   -> Home     │   │ (bisa ke Guest  │    │   Isometrik Beranimasi    │
│ - WORKER      │   │  Home atau      │    │ - Tombol:                 │
│   -> Worker   │   │  Register Cust) │    │   • Masuk                 │
│   Dashboard   │   └─────────────────┘    │   • Daftar Pelanggan      │
└───────────────┘                          │   • Jelajahi Dulu (Tamu)  │
                                           └───────────────────────────┘
```

---

## 3. Aset Visual Resmi Tersedia (`docs/assets/`)

1. **`docs/assets/logo_servio.png`** (`1.14 MB`, PNG)
   - Bentuk: Ikon 3D pita gradien merah muda-merah (`#F43F5E`) ke biru tua (`#0F4C81`) yang membentuk dua figur/bola saling terhubung (melambangkan koneksi terpercaya antara Pelanggan dan Mitra/Teknisi).
   - Catatan desain: Gambar hanya berisi **logomark** tanpa teks nama brand. Oleh karena itu, pada Splash Screen & Header Onboarding perlu dipasangkan dengan **wordmark `"Servio"`** (font `Sora`) agar identitas merek terbaca jelas.
2. **`docs/assets/logo-Spay.png`** (`823 KB`, PNG)
   - Bentuk: Ikon dompet 3D pita merah–biru membentuk huruf `"S"` dengan kancing pengaman.
   - Penggunaan: Dapat dijadikan referensi visual/ikon pada slide Onboarding tentang **Escrow & S-Pay** serta di halaman dompet refund S-Pay.

---

## 4. Ringkasan Pilihan Desain yang Disepakati (`Opsi B`)

- **Bahasa Utama:** Bahasa Indonesia (konsisten dengan seluruh ekosistem web `servio_web_13`; tagline brand tetap `"More Than Service, A Better Everyday."`).
- **Landing Page = Onboarding (Pra-Login/Register):** Carousel geser interaktif seperti referensi Gojek, menggunakan visual atas berkonsep **3D / isometrik beranimasi** (detail teknik/stack seperti `anatomy` / Lottie / Rive / CustomPainter akan dibahas khusus pada `design.md`).
- **Pintu Masuk Setelah Onboarding:**
  - **Masuk (Login 1-Pintu):** Melayani **Customer** dan **Worker** dari satu form (`email` + `password`), sistem otomatis mengarahkan sesuai `activeRole` dari `POST /api/v1/auth/login` (+ tautan khusus *"Punya link undangan teknisi? Aktivasi di sini"* untuk Worker baru).
  - **Daftar (Khusus Customer):** **Register Ringkas 2-Langkah** (`Data Akun` → `OTP 6 Digit`), sedangkan pengisian **Alamat Lengkap** & **NIK/e-KTP** ditunda (*progressive*) ke Profil atau saat Booking/Checkout pertama agar konversi pendaftaran tidak berat.
  - **Jelajahi Dulu (Mode Tamu / Guest):** Pelanggan bisa langsung melihat Katalog Jasa, Katalog Produk, Kategori, Storefront Mitra, dan FAQ terlebih dahulu; login/daftar baru diminta saat menekan *Pesan Jasa*, *Tambah Keranjang/Checkout*, *Chat*, atau *Diagnosa AI Penuh*.
