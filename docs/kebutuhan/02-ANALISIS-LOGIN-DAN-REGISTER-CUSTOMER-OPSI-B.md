# 02 — Analisis Fitur Login & Register Customer (Web vs Mobile Opsi B)

Dokumen ini membedah secara presisi seluruh kebutuhan data, alur, validasi, dan integrasi API untuk fitur **Login** (Customer & Worker) dan **Register Customer** berdasarkan implementasi aktual `servio_web_13` serta penyesuaian yang disepakati pada **Opsi B**.

---

## 1. Analisis Fitur LOGIN (1-Pintu untuk Customer & Worker)

Sumber acuan web: `src/app/(public)/auth/login/page.tsx`, `src/app/(public)/auth/forgot-password/page.tsx`, `src/app/(public)/auth/invitation/page.tsx`, `backend/services/identity-service/app/Http/Controllers/Api/AuthController.php`.

### 1.1 Data yang Dibutuhkan Saat Login
| Field | Tipe | Wajib | Aturan & Keterangan |
| :--- | :--- | :---: | :--- |
| `email` (atau `identifier`) | `email` / `text` | **Ya** | Email terdaftar (backend `AuthController@login` menerima `identifier` atau `email`) |
| `password` | `password` | **Ya** | Kata sandi akun (tampilkan tombol toggle lihat/sembunyikan *eye icon*) |

*(Catatan: Untuk mobile Flutter, tidak perlu mengirim cookie CSRF browser jika menggunakan header `Authorization: Bearer <token>` hasil respon login; cukup simpan `token` secara aman di `flutter_secure_storage` dan lampirkan di setiap request API).*

### 1.2 Alur Login & Respon Backend (`POST /api/v1/auth/login`)
1. **Sukses (`200 IDENTITY_LOGIN_SUCCESS`):**
   - Mengembalikan `token` (`servio_<40-char>`), `session: { id, expires_at }` (masa berlaku default 120 menit di `AuthSession`), dan objek `user` lengkap (`id`, `name`, `email`, `phone`, `status`, `activeRole`, `availableRoles`, `organizationName`, `workerProfile`, dll.).
   - **Auto-Routing berdasarkan `user.activeRole`:**
     - `CUSTOMER` → masuk ke **Home Customer** (atau `returnUrl` yang tertunda seperti Booking/Checkout/AI).
     - `WORKER_TECHNICIAN` → masuk ke **Dashboard Worker**.
     - *(Jika user login memakai role bisnis/ops lain selain Customer & Worker di aplikasi mobile ini, tampilkan layar informasi bahwa aplikasi mobile khusus untuk Pelanggan & Teknisi Lapangan, atau arahkan ke web portal).*
2. **Gagal Kredensial (`401 IDENTITY_INVALID_CREDENTIALS`):** Tampilkan pesan inline `"Email atau kata sandi salah"`.
3. **Status Belum Aktif / Bermasalah (`403`):**
   - `IDENTITY_VERIFICATION_REQUIRED` → Arahkan ke layar verifikasi OTP untuk menyelesaikan aktivasi.
   - `IDENTITY_ACCOUNT_SUSPENDED` → Tampilkan informasi akun sedang ditangguhkan.
   - `IDENTITY_APPLICATION_*` (akun pelamar mitra bisnis) → Informasikan status pendaftaran mitra dan arahkan untuk memantau di web portal mitra.
4. **Fitur Pendukung pada Layar Login:**
   - **Lupa Kata Sandi (Wajib pakai alur OTP 4-Step `/auth/forgot-password`):**
     - *Penting:* Jangan tiru modal inline `/auth/login` web yang error karena mengharapkan token langsung. Gunakan alur yang sinkron dengan backend:
       1. Input `email` → `POST /api/v1/auth/forgot-password` (HTTP 202 anti-enumerasi).
       2. Input `otpCode` (6 digit) + resend timer 30s → `POST /api/v1/auth/password/verify-otp` → dapat `reset_grant` (berlaku 10 menit).
       3. Input `newPassword` (min 8) & `confirmPassword` → `POST /api/v1/auth/reset-password` (backend mencabut semua sesi lama).
       4. Layar sukses → kembali ke Login.
   - **Tautan Daftar Khusus Customer:** `"Belum punya akun? Daftar sebagai Pelanggan"` → masuk ke alur Register Customer.
   - **Tautan Aktivasi Teknisi (Worker):** `"Anda teknisi baru yang mendapat undangan bengkel? Aktivasi Akun Teknisi"` → layar input token undangan (`/auth/invitation` versi mobile) yang meminta `token`, `password` (min 8), `passwordConfirmation`, `display_name`, `phone`, `gender` (`LAKI_LAKI`/`PEREMPUAN`), `birth_date`, dan centang `sop_agreed` wajib (`POST /api/v1/auth/invitation/complete`).
   - **Google Sign-In (Opsional / Masa Depan):** Di web saat ini tombol Google OAuth belum terkonfigurasi client secret. Di mobile sebaiknya jangan ditampilkan aktif sebelum Google OAuth backend siap, atau tandai sebagai *Fase Lanjutan*.

---

## 2. Analisis Fitur REGISTER CUSTOMER (`Web Eksisting` vs `Mobile Opsi B`)

Sumber acuan web: `src/app/(public)/auth/register/page.tsx`, `src/components/identity/AddressCascadingForm.tsx`, `AuthController.php` (`@register`), `OtpKycController.php`.

### 2.1 Perbandingan Alur Web vs Mobile (`Opsi B`)

| Aspek | Di Web `servio_web_13` (Saat Ini) | Di Mobile `servio_mobile` (**Keputusan Opsi B**) |
| :--- | :--- | :--- |
| **Pilihan Role Awal** | User memilih `Pelanggan` vs `Bisnis & Mitra` (`Provider`, `Merchant`, `Supplier`). | **Langsung Form Pelanggan (`CUSTOMER`).** Tidak ada pilihan daftar Mitra Bisnis di aplikasi mobile ini. |
| **Langkah 1** | Data Akun Dasar (`fullName`, `email`, `phone`, `password`, `password_confirmation`) | **Sama — Data Akun Dasar** (`fullName`, `email`, `phone`, `password`, `password_confirmation`). |
| **Langkah 2** | Form Panjang: NIK (16 digit, opsional), Upload KTP (opsional), + Alamat Cascading Provinsi–Kelurahan & Peta. Baru kirim `POST /auth/register`. | **Langsung Kirim `POST /auth/register` lalu masuk ke Verifikasi OTP 6 Digit** (agar cepat, ringan, dan meminimalkan *drop-off* pengguna baru). |
| **Langkah 3** | Verifikasi OTP 6 digit + Auto-login + Submit NIK jika diisi. | **Selesai & Masuk Home Customer!** (Auto-login setelah OTP terverifikasi). |
| **Alamat & NIK/e-KTP** | Diisi di Step 2 saat daftar. | **Progressive Onboarding:** Diminta secara kontekstual saat Customer **Booking Jasa pertama**, **Checkout Produk pertama**, atau di menu **Profil & Buku Alamat**. |

### 2.2 Rincian Data yang Dibutuhkan Saat Register Customer (`Opsi B`)

#### A. Layar 1 — Data Akun Pelanggan
| Field | Tipe Input | Wajib | Validasi Client & Backend |
| :--- | :--- | :---: | :--- |
| `fullName` (`name`) | Text (Nama Lengkap) | **Ya** | Non-empty; sesuai nama pengguna untuk profil & penerima layanan |
| `email` | Email | **Ya** | Format email valid (`nullable\|email\|max:191` di backend; wajib ada minimal salah satu `email`/`phone`; email dipakai untuk kirim kode OTP via Brevo; 409 jika sudah terdaftar aktif) |
| `phone` | Telepon / WhatsApp (`+62` / `08...`) | **Ya** | Format nomor telepon valid (`max:20` di backend; dipakai untuk kontak teknisi/kurir saat order) |
| `password` | Password | **Ya** | Minimal **8 karakter** (`required\|string\|min:8`) + indikator kekuatan password & toggle mata |
| `password_confirmation` | Konfirmasi Password | **Ya** | Harus sama persis dengan `password` |
| `terms_agreed` *(saran UX)* | Checkbox Persetujuan | **Ya** *(rekomendasi)* | Menyetujui Syarat & Ketentuan serta Kebijakan Privasi Servio (tautkan ke ringkasan `/faq#terms` & `/faq#privacy`) |

#### B. Layar 2 — Verifikasi Kode OTP
| Field | Tipe Input | Wajib | Aturan & Perilaku |
| :--- | :--- | :---: | :--- |
| `otpCode` | 6-Box PIN / Numeric | **Ya** | 6 digit angka (`ACCOUNT_VERIFICATION`), berlaku **300 detik (5 menit)**. |
| Tombol `Kirim Ulang OTP` | Action Button | — | Timer cooldown **30 detik** (`POST /api/v1/otp/challenges` atau resend). |

#### C. Data Pelengkap Tertunda (*Progressive — di Profil / Booking / Checkout*)
Meskipun tidak menghalangi pendaftaran awal di Opsi B, data berikut tetap wajib didokumentasikan karena dibutuhkan ekosistem `servio_web_13` saat bertransaksi:
1. **Buku Alamat (`POST /api/v1/me/addresses`):**
   - `label` (`Rumah`, `Kantor`, `Apartemen`, `Lainnya`), `recipientName`, `phone`, `province`, `city`/`regency`, `district`, `village`, `postal_code` (6 digit), `addressLine`/`street_address`, `rt_rw` (opsional), `landmark` (opsional), `latitude` & `longitude` (via GPS perangkat atau pin peta), `isDefault`.
   - Sumber wilayah memakai API Kemendagri Emsifa (`https://www.emsifa.com/api-wilayah-indonesia/api/...`).
2. **NIK & e-KTP (`POST /api/v1/identity/customer/nik`):**
   - `nik`: 16 digit angka (`/^[0-9]{16}$/`), bersifat **permanen / tidak bisa diubah** (*write-once*, 409 `IDENTITY_NIK_PERMANENTLY_LOCKED` jika sudah pernah disimpan).
   - `ktpFile`: JPG/JPEG/PNG/PDF, maks **5 MB**.

---

## 3. Catatan Teknis & Gap Backend yang Wajib Diperhatikan (`Opsi B`)

Dari pengecekan kode `AuthController.php` & `OtpKycController.php` di `servio_web_13`, terdapat 3 hal teknis penting yang harus dicatat untuk tim backend/integrasi nanti:
1. **Aturan Status `ACTIVE` Tanpa NIK (`OtpKycController@verifyChallenge`):**
   - Di backend saat ini, `verifyChallenge` baru mengubah `User.status` dari `'VERIFICATION_REQUIRED'` menjadi `'ACTIVE'` **jika `UserNikRecord` sudah ada**.
   - Karena pada **Opsi B** Customer mendaftar **tanpa mengisi NIK di awal**, backend `verifyChallenge` perlu disesuaikan agar akun `CUSTOMER` langsung berstatus `'ACTIVE'` setelah OTP valid (atau endpoint customer tidak memblokir user `VERIFICATION_REQUIRED` yang sudah `email_verified_at !== null`).
2. **ID Challenge OTP pada Respon Register (`AuthController@register`):**
   - Backend mengembalikan `verification.id` berupa UUID acak, bukan ID baris `OtpChallenge` yang sebenarnya. Oleh karena itu, klien mobile harus memverifikasi/mengirim ulang OTP menggunakan endpoint berbasis `identifier` (`/api/v1/auth/verification/verify` dan resend dengan email/identifier), **kecuali** backend diperbarui untuk mengembalikan `challenge_id` yang sebenarnya.
3. **Validasi Duplikat & Pembersihan Akun Menggantung:**
   - Backend otomatis menghapus akun `VERIFICATION_REQUIRED` yang belum terverifikasi lebih dari **1 jam** saat email yang sama mendaftar ulang, sehingga user yang gagal menyelesaikan OTP tetap bisa mendaftar kembali setelah jeda atau langsung lewat resend OTP.
