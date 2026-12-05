# 04 — Checklist Verifikasi Kelengkapan Analisis Kebutuhan (`docs/kebutuhan/`)

Dokumen ini menjadi daftar periksa (*cross-check*) menyeluruh terhadap seluruh instruksi pengguna untuk tahap **Splash Screen, Landing Page (Onboarding), Login & Register Customer** sebelum lanjut ke tahap `design.md` maupun implementasi.

---

## Checklist Verifikasi (`Cross-Check`)

- [x] **Langkah 1 — Analisis Login & Register Customer dari website (`servio_web_13`):**
  - Data & alur **Login** (`email`/`identifier`, `password`, 1-pintu Customer & Worker, Lupa Password OTP 4-langkah, Aktivasi Undangan Worker, status error 401/403, token Bearer) → tercatat lengkap di [02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md](./02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md).
  - Data & alur **Register Customer** (perbandingan Web 3-Step vs Mobile **Opsi B** 2-Step Ringkas + Progressive Address/NIK + gap teknis `OtpKycController` & `AuthController`) → tercatat lengkap di [02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md](./02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md).
- [x] **Langkah 2 — Analisis keseluruhan ekosistem Servio (semua 11 role & fitur) beserta tujuan, manfaat, dan keuntungan bagi Customer:**
  - Seluruh 11 role (`CUSTOMER`, `WORKER_TECHNICIAN`, `SERVICE_PROVIDER`, `MERCHANT`, `SUPPLIER`, `ADMIN_OPERATIONS`, `FINANCE_PAYMENT_OPS`, `CUSTOMER_SUPPORT`, `STAFF`, `CEO_PRODUCT_OWNER`, `SYSTEM_DEVELOPER`) beserta fitur utama & dampak perlindungannya terhadap Customer → tercatat lengkap di [01-ANALISIS-EKOSISTEM-11-ROLE-DAN-MANFAAT-CUSTOMER.md](./01-ANALISIS-EKOSISTEM-11-ROLE-DAN-MANFAAT-CUSTOMER.md).
- [x] **Langkah 3 — Rekomendasi konsep & isi konten Landing Page / Onboarding:**
  - Mengakomodasi konsep geser/carousel ala referensi Gojek dengan tata letak bersih, tombol aksi **Opsi B** (`Masuk`, `Daftar Pelanggan`, `Jelajahi Sebagai Tamu`), serta tautan halus aktivasi Worker → tercatat di [00](./00-INDEX-KEBUTUHAN-AWAL-MOBILE.md) & [03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md](./03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md).
  - Konten 5 slide disusun informatif & membangun kepercayaan sebelum pelanggan mendaftar (Solusi All-in-One → Diagnosa AI → Tracking & Persetujuan Biaya → Escrow S-Pay → Garansi 30–90 Hari & Mediasi) → tercatat di [03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md](./03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md).
  - Menyebutkan konsep visual bagian atas Onboarding berbentuk **3D / isometrik beranimasi yang hidup** (pemanfaatan skill `anatomy` / stack animasi mobile untuk dibahas detail di `design.md`) → tercatat di [00](./00-INDEX-KEBUTUHAN-AWAL-MOBILE.md) & [03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md](./03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md).
- [x] **Langkah 4 — Rekomendasi Splash Screen menggunakan aset di `docs/assets/`:**
  - Memeriksa dan merujuk [logo_servio.png](file:///d:/website%20latihan/servio/servio_mobile/docs/assets/logo_servio.png) (plus [logo-Spay.png](file:///d:/website%20latihan/servio/servio_mobile/docs/assets/logo-Spay.png)), menambahkan rekomendasi pasangan wordmark `"Servio"` + tagline `"More Than Service, A Better Everyday."`, koreografi animasi, serta logika pengecekan sesi & status onboarding → tercatat di [00](./00-INDEX-KEBUTUHAN-AWAL-MOBILE.md) & [03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md](./03-KONSEP-SPLASHSCREEN-DAN-ONBOARDING.md).
- [x] **Langkah 5 — Disimpan di `docs/kebutuhan/` tanpa implementasi kode & tanpa mengubah `servio_web_13`:**
  - Seluruh file berada di `d:\website latihan\servio\servio_mobile\docs\kebutuhan\`, `servio_mobile/lib/main.dart` tetap utuh, dan `servio_web_13` tidak disentuh.
