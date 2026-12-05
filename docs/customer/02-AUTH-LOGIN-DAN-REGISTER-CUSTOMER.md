# 02 — Autentikasi, Login, Register Customer & Validasi Backend

Dokumen ini memetakan secara lengkap seluruh alur autentikasi, **khususnya Login dan Register Customer**, pemulihan kata sandi, komponen alamat berjenjang (`AddressCascadingForm`), serta aturan validasi eksak di backend `identity-service` (`servio_web_13`).

---

## 1. Login (`/auth/login` & `/login`)

- **Route URL:** `/auth/login` (`/login` melakukan server redirect ke `/auth/login`)
- **Sumber Frontend:** `src/app/(public)/auth/login/page.tsx`, `src/lib/servioApi.ts` (`authApi.login`)
- **Sumber Backend:** `backend/services/identity-service/app/Http/Controllers/Api/AuthController.php` (`@login`)
- **Akses:** Publik (Guest).

### 1.1 Input Form & Validasi
| Field | Tipe | Wajib | Keterangan & Validasi |
| :--- | :--- | :--- | :--- |
| `email` | `email` / `text` | Ya | Dikirim sebagai `email` (backend menerima `identifier` atau `email`) |
| `password` | `password` / `text` | Ya | Ada toggle tampilkan/sembunyikan kata sandi (`showPassword`) |

### 1.2 Alur User & Penanganan Respon
1. Submit form → memanggil `ensureSanctumCsrf(true)` (`GET /sanctum/csrf-cookie`) lalu `POST /api/v1/auth/login`.
2. **Jika Sukses (HTTP 200 `IDENTITY_LOGIN_SUCCESS`):**
   - Menerima `token` (`servio_<40 chars>`), `session: { id, expires_at }`, dan `user` (`buildUserContext`).
   - Menyimpan 4 cookie (`max-age=604800`, `SameSite=Lax`): `servio_token`, `servio_session`, `servio_guest="0"`, `servio_active_role`.
   - Memanggil `loginWithUser(...)` dan redirect melalui `resolveRedirectPath(returnUrl, activeRole)`:
     - Jika ada `?returnUrl=` yang valid untuk role `CUSTOMER`, arahkan ke `returnUrl`.
     - Jika tidak ada, arahkan ke `getRoleDashboard(activeRole)` (untuk `CUSTOMER`, beranda `/` atau sesuai `roleNavigation`).
3. **Jika 401 (`IDENTITY_INVALID_CREDENTIALS`):** Menampilkan pesan error kredensial salah.
4. **Jika 403 Status Aplikasi Bisnis (`UNDER_REVIEW`, `REVISION_REQUIRED`, `REJECTED`):** Membuka modal status aplikasi mitra (`registrationNumber`, `reviewNote`, CTA ke `/registration/status?id=...`).
5. **Jika 403 `IDENTITY_VERIFICATION_REQUIRED` / `IDENTITY_ACCOUNT_SUSPENDED`:** Menampilkan pesan status akun belum aktif/ditangguhkan.
6. **Tombol Google OAuth (`#google-auth-btn`):** Saat ini menampilkan notifikasi bahwa konfigurasi live Google client secret belum tersedia di server (belum terhubung OAuth aktif).
7. **Link Modal Lupa Kata Sandi:** Membuka modal inline 3-step (`REQUEST` → `RESET` → `SUCCESS`), *namun lihat catatan gap di Bagian 6* karena backend hanya mendukung alur OTP pada halaman `/auth/forgot-password`.
8. **Link Footer:** Daftar (`/auth/register`), Cek Status Mitra (`/registration/status`).
9. **Panel Dev Quick-Login (khusus `NODE_ENV !== "production"` di Web):** Menyediakan 9 akun demo (password `"12345678"`), termasuk akun customer `customer@servio.id`.

---

## 2. Register Customer (`/auth/register` & `/register`)

- **Route URL:** `/auth/register` (mendukung `?type=customer` — `/register` redirect ke `/auth/register`)
- **Sumber Frontend:** `src/app/(public)/auth/register/page.tsx`, `src/components/identity/AddressCascadingForm.tsx`
- **Sumber Backend:** `AuthController.php` (`@register`), `OtpKycController.php` (`@verifyChallenge`, `@resendChallenge`, `@submitCustomerNik`)
- **Akses:** Publik (Guest).

> **Catatan Ruang Lingkup Mobile:** Di web, `/auth/register` dimulai dari layar `SELECT` (pilih **Pelanggan** vs **Bisnis & Mitra**). Untuk aplikasi mobile **Customer**, alur langsung masuk ke **Registrasi Pelanggan (`type=customer`)** (sementara pendaftaran mitra bisnis diarahkan/ditangani terpisah atau via web).

### 2.1 Langkah 1 — Data Akun Dasar Pelanggan (`custStep === 1`)
| Field | Tipe | Wajib | Validasi & Keterangan |
| :--- | :--- | :--- | :--- |
| `fullName` | `text` | Ya | Nama lengkap pelanggan (`name` / `fullName` di backend) |
| `email` | `email` | Ya | Email aktif (backend: `nullable\|email\|max:191`, wajib salah satu `email`/`phone`) |
| `phone` | `tel` | Ya | Nomor WhatsApp / telepon aktif (backend: `nullable\|string\|max:20`) |
| `password` | `password` | Ya | Minimal **8 karakter** (backend: `required\|string\|min:8`) |
| `password_confirmation` | `password` | Ya | Harus sama persis dengan `password` |
| *(Tombol Google)* | Button | — | Menampilkan notice konfigurasi Google OAuth belum aktif |

### 2.2 Langkah 2 — Data Verifikasi Opsional & Alamat (`custStep === 2`)
| Field | Tipe | Wajib di UI | Validasi & Keterangan |
| :--- | :--- | :--- | :--- |
| `nik` | `text` (numeric) | Tidak (Opsional di UI) | 16 digit angka (`/^[0-9]{16}$/`) |
| `ktpFile` | `file` | Tidak (Opsional di UI) | Format `.jpg, .jpeg, .png, .pdf`, ukuran maks **5 MB** |
| `address` (`AddressCascadingForm`) | Composite | Tidak (`required={false}`) | Provinsi, Kota/Kabupaten, Kecamatan, Kelurahan/Desa, Kode Pos (6 digit), Alamat Jalan, RT/RW (maks 15 char), Patokan/Landmark, Koordinat Lat/Lng & Google Map preview |

- **Submit Langkah 2:**
  - Membentuk `FormData` dan mengirim `POST /api/v1/auth/register` (`authApi.registerCustomer(formData)`).
  - Menyimpan state verifikasi tertunda ke `sessionStorage` (`servio_pending_verification`, TTL 1 jam).
  - Backend membuat `User` dengan status **`VERIFICATION_REQUIRED`**, membuat `UserProfile`, memberikan role `CUSTOMER`, dan membuat `OtpChallenge` 6 digit (berlaku **300 detik**, cooldown kirim ulang **30 detik**, dikirim via email Brevo; untuk `@fixture.test` atau `+62812999*` kode deterministik `123456`).

### 2.3 Langkah 3 — Verifikasi Kode OTP (`custStep === 3`)
| Field | Tipe | Wajib | Validasi & Keterangan |
| :--- | :--- | :--- | :--- |
| `custOtp` | `text` (numeric) | Ya | 6 digit kode OTP (`ACCOUNT_VERIFICATION`) |

- **Alur Langkah 3:**
  1. Menampilkan email/tujuan pengiriman OTP dan timer hitung mundur **30 detik** untuk tombol `"Kirim Ulang Kode"` (`authApi.resendOtp`).
  2. Jika API mengembalikan `debugOtp` (mode dev), tampil chip autofill sekali klik.
  3. Submit OTP memanggil `authApi.verifyCode(custOtp, "ACCOUNT_VERIFICATION", email, challengeId)` (`POST /otp/challenges/{id}/verify` atau fallback `/auth/verification/verify`).
  4. Setelah OTP terverifikasi:
     - Melakukan **auto-login** via `authApi.login(custData.email, custData.password)`.
     - Jika `custData.nik` diisi pada Langkah 2, memanggil `authApi.submitCustomerNik(custData.nik)` (`POST /api/v1/identity/customer/nik`).
     - Menghapus `servio_pending_verification` dari `sessionStorage` dan mengarahkan ke `/?welcome=1`.

> **Temuan Penting Backend Register Customer:**
> 1. `AuthController@register` tidak memproses field `nik` maupun `ktpFile` dari `FormData` saat register awal; pengiriman NIK baru terjadi terpisah di Langkah 3 melalui `/identity/customer/nik` (hanya jika diisi).
> 2. `OtpKycController@verifyChallenge` hanya mengubah `User.status` menjadi `'ACTIVE'` **apabila `UserNikRecord` sudah ada**. Artinya, jika pelanggan melewati pengisian NIK opsional di Langkah 2, status user tetap `'VERIFICATION_REQUIRED'` (bukan `'ACTIVE'`) meskipun OTP berhasil! Perlu diperhatikan saat mendesain alur mobile & status onboarding customer.
> 3. `AuthController@register` mengembalikan `verification.id` berupa UUID acak (bukan ID baris `OtpChallenge` sebenarnya), sehingga verifikasi OTP memakai endpoint fallback `/auth/verification/verify` berbasis `identifier`.

---

## 3. Komponen Alamat Berjenjang (`AddressCascadingForm`)

- **Sumber:** `src/components/identity/AddressCascadingForm.tsx`
- **Dipakai di:** Register Customer Step 2 (`/auth/register`), Modal Tambah/Edit Alamat (`/profile`), Modal Pilih Lokasi (`LocationPickerModal`).
- **Sumber Data Wilayah:** API Publik Emsifa Kemendagri (`https://www.emsifa.com/api-wilayah-indonesia/api/{provinces|regencies|districts|villages}/*.json`) dengan caching in-memory (`emsifaCache`) dan tombol muat ulang jika fetch gagal (`apiError`).
- **Daftar Field & Logika:**
  1. `province` (`select`) — Mengubah provinsi mereset `regency`, `district`, `village`.
  2. `regency` / Kota/Kabupaten (`select`) — Mengubah kota mereset `district`, `village`.
  3. `district` / Kecamatan (`select`) — Jika cocok dengan tabel `KNOWN_POSTAL_CODES`, otomatis mengisi `postal_code`.
  4. `village` / Kelurahan/Desa (`select`)
  5. `postal_code` (`text` numeric-only, maks `6` karakter)
  6. `street_address` (`textarea`) — Saat diedit di mode peta, melakukan `forwardGeocodeAddress` (debounce `900ms`) untuk memperbarui koordinat peta.
  7. `rt_rw` (`text`, maks `15` karakter, opsional saat `showRtRw=true`)
  8. `landmark` / Patokan (`text`, opsional saat `showLandmark=true`)
  9. **Integrasi GPS & Peta (saat `showGoogleMap=true`):**
     - Tombol `"Gunakan GPS"` (`getCurrentGpsPosition()` + `reverseGeocodeLocation(lat, lng)`) otomatis mengisi provinsi, kota, kecamatan, kode pos, jalan, serta `latitude`/`longitude`.
     - Preview `<iframe>` Google Maps embed & tombol `"Buka Google Maps"`.

---

## 4. Pemulihan Kata Sandi (`/auth/forgot-password` & `/auth/reset-password`)

### 4.1 Lupa Kata Sandi — Alur OTP 4 Langkah (`/auth/forgot-password`)
- **Sumber:** `src/app/(public)/auth/forgot-password/page.tsx`
- **Alur & Input:**
  1. **Step 1 (Email):** Input `email` (`required`) → `POST /api/v1/auth/forgot-password`. Backend selalu mengembalikan HTTP 202 anti-enumerasi (`"Jika akun terdaftar, kode pemulihan telah dikirimkan."`), lalu lanjut ke Step 2 dengan cooldown 30 detik.
  2. **Step 2 (OTP 6 Digit):** Input `otpCode` (6 digit numeric) + tombol `"Kirim Ulang"` → `POST /api/v1/auth/password/verify-otp` → menghasilkan `reset_grant` (berlaku 10 menit).
  3. **Step 3 (Password Baru):** Input `newPassword` (min 8 karakter) & `confirmPassword` (harus cocok) → `POST /api/v1/auth/reset-password` (mengirim `reset_grant`, `new_password`, `confirm_password`). Backend mereset password, menaikkan `authz_version`, dan mencabut semua sesi login aktif.
  4. **Step 4 (Sukses):** Halaman konfirmasi + tombol `"Masuk Sekarang"` ke `/auth/login`.

### 4.2 Reset Password Langsung via Token Email (`/auth/reset-password`)
- **Sumber:** `src/app/(public)/auth/reset-password/page.tsx`
- **Input:** `token` (prefill dari query `?token=`), `password` (min 8), `passwordConfirmation` (harus cocok).
- **Alur:** Submit `authApi.resetPassword(...)` → tampil pesan sukses → auto-redirect ke `/auth/login` setelah 2,5 detik.

---

## 5. Halaman Auth Lainnya & Batas Registrasi Bisnis (Referensi Batasan)

| Route | Tujuan & Role | Ringkasan |
| :--- | :--- | :--- |
| `/auth/invitation` | Aktivasi undangan **STAFF** & **WORKER_TECHNICIAN** (bukan customer) | Input/query `token`, preview undangan (`GET /invitations/{token}/preview`), set password (dan data worker `workerName`, `phone`, `gender`, `birthDate`, `sopAgreed` jika `kind === "WORKER"`). |
| `/registration` | Info Pendaftaran **Mitra Bisnis** (Provider Jasa, Merchant, Supplier) | Tidak untuk customer; mengarahkan ke `/auth/register?type=provider\|merchant\|supplier`. |
| `/registration/status` | Pelacak status pengajuan **Mitra Bisnis** | Cari dengan nomor registrasi `APP-XXXX`, telepon, atau email; mendukung upload revisi dokumen saat status `REVISION_REQUIRED`. |

---

## 6. Kontrak Token, Session & Ketidaksesuaian yang Ditemukan

1. **Sanctum CSRF & Bearer Token:**
   - Web memanggil `GET /sanctum/csrf-cookie` sebelum mutasi (`POST/PATCH/PUT/DELETE`) dan melampirkan `X-XSRF-TOKEN` + cookie `servio_token` (`Authorization: Bearer servio_...`).
   - Untuk **Flutter Mobile**, `AuthenticateIdentitySession.php` sudah mendukung `Authorization: Bearer <token>` langsung dari hasil `token` pada `POST /v1/auth/login`, `X-Session-Token`, atau query param (masa berlaku sesi di backend `120` menit di `AuthSession`).
2. **Ketidaksesuaian Modal Lupa Password di `/auth/login`:**
   - Modal inline pada `/auth/login` mengharapkan `res.data?.token` langsung dari `forgotPassword`, padahal backend sengaja tidak mengembalikan token (202 anti-enumerasi). **Untuk mobile, gunakan alur 4-step OTP seperti di `/auth/forgot-password`**.
3. **Skema Validasi Client Auth:**
   - `src/lib/validation/schemas.ts` belum memiliki Zod schema untuk form Auth; validasi form di web masih inline React state + validasi server Laravel (`422`).
