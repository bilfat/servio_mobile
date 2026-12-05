# 01 — Autentikasi, Undangan & Aktivasi Akun Worker

Dokumen ini menjelaskan alur lengkap bagaimana **Worker (`WORKER_TECHNICIAN`)** masuk ke sistem, mengaktifkan akun dari undangan bengkel/provider, aturan *Single Active Worker Invariant*, serta kontrak backend di `identity-service`.

> **Catatan Penting Bisnis:** Worker **TIDAK memiliki registrasi mandiri (self-register)** seperti Customer. Akun Worker dibuat/diundang oleh **Service Provider** melalui `/provider/workers` (`POST /api/v1/provider/workers`), lalu Worker mengaktifkan akun lewat tautan undangan atau langsung login jika akunnya sudah aktif.

---

## 1. Login Worker (`/auth/login`)

- **Sumber Frontend:** `src/app/(public)/auth/login/page.tsx`
- **Sumber Backend:** `POST /api/v1/auth/login` (`AuthController@login`)
- **Input Form:**
  - `email` (`email`, wajib)
  - `password` (`password` dengan toggle tampilkan/sembunyikan, wajib)
- **Alur Login & Redirect Worker:**
  1. Memanggil `authApi.login(email, password)` (mengambil CSRF cookie jika via browser web, atau langsung menerima `token` Bearer untuk mobile).
  2. Jika sukses (`200 IDENTITY_LOGIN_SUCCESS`), menerima `token` (`servio_...`), `session`, dan `user` dengan `activeRole: "WORKER_TECHNICIAN"`.
  3. Mengarahkan via `resolveRedirectPath(activeRole, returnUrl)`:
     - Jika ada `?returnUrl=` yang diawali `/worker`, arahkan ke `returnUrl`.
     - Jika tidak ada, arahkan ke **`/worker/dashboard`**.
- **Akun Demo Worker (Dev Stage di Web):**
  - Nama: `Ahmad Teknisi`, Email: `ahmad.teknisi@servio.id`, Password: `12345678`, Role: `WORKER_TECHNICIAN`, Tujuan: `/worker/dashboard`.
  - *Catatan Fallback Mock:* `resolveUserByEmail` di `servioApi.ts` mengecek string `"worker"`, bukan `"teknisi"`, sehingga jika backend mati dan jatuh ke mock fallback, email `ahmad.teknisi@servio.id` akan terdeteksi sebagai `CUSTOMER` kecuali cookie `servio_active_role` di-override seperti pada tombol Quick Login. Pada kondisi backend live, database mencocokkan email dengan tepat.

---

## 2. Aktivasi Undangan Worker — Alur Lengkap (`/auth/invitation`)

- **Route URL:** `/auth/invitation?token=<token>`
- **Sumber:** `src/app/(public)/auth/invitation/page.tsx`
- **Kapan Dipakai:** Saat Provider mengundang teknisi baru/eksternal. Link undangan berlaku **12 jam** sejak dikirim oleh Provider.
- **Alur Langkah Demi Langkah:**
  1. Aplikasi mengambil `token` dari query URL (atau user menempelkan link/token lalu diekstrak dengan regex `token=([a-zA-Z0-9_\-\.]+)`).
  2. Memanggil `GET /api/v1/invitations/{token}/preview` untuk memvalidasi token (`sha256` match, status `INVITED`, belum kedaluwarsa).
  3. Jika `invitePreview.kind === "WORKER"`, tampilan berubah menjadi *"Aktivasi Akun Teknisi Lapangan"* dan menampilkan banner informasi undangan:
     - Nama Bengkel Pengundang (`organization_name`)
     - Role (`role_name` = `"Teknisi Lapangan"`)
     - Email / Penerima (`masked_recipient` / `recipient_email`)
     - Nama Teknisi (`worker_name`)
     - Badge Kode Karyawan (`employee_id`, format `[InisialToko]-[NamaDepan]-[3Random]`)
  4. User mengisi form profil & keamanan, lalu submit `POST /api/v1/auth/invitation/complete`.
  5. Sukses → tampil banner `"Akun Teknisi Berhasil Diaktifkan!"` dan otomatis diarahkan ke `resData?.redirect_url || "/worker/profile"` (atau tombol `"Buka Profil Teknisi"`).

### Input Data yang Dibutuhkan (`/auth/invitation` untuk `kind === "WORKER"`)
| Field | Tipe | Wajib | Default / Validasi |
| :--- | :--- | :--- | :--- |
| `token` | `text` | Ya | Prefill dari query URL (bisa ditoggle tampil/sembunyi dengan `"Lihat Token"`) |
| `password` | `password` | Ya | Minimal **8 karakter** |
| `passwordConfirmation` | `password` | Ya | Harus sama persis dengan `password` |
| `display_name` | `text` | Ya | Prefill `data.worker_name` (jika bukan `"Teknisi"`), placeholder `"Nama sesuai KTP"` |
| `phone` | `tel` | Opsional di HTML | Prefill `data.phone` |
| `gender` | `select` | Ya | `"LAKI_LAKI"` (default) \| `"PEREMPUAN"` |
| `birth_date` | `date` | Ya | Default `"1998-05-12"` |
| `sop_agreed` | `checkbox` | **Wajib** | Harus dicentang (`"Anda wajib menyetujui SOP Kerja & Etika Layanan SERVIO..."`) |

---

## 3. Halaman Aktivasi Khusus Worker (`/worker/activate`)

- **Route URL:** `/worker/activate?token=<token>`
- **Sumber:** `src/app/(business)/worker/activate/page.tsx`
- **Role Guard:** Di-bypass oleh `(business)/layout.tsx` agar dapat dibuka tanpa sesi login.
- **Alur & Konten UI:**
  1. Memanggil `GET /api/v1/invitations/${token}/preview` untuk menampilkan ringkasan (`Bengkel Pengundang`, `Penerima`, `Role`).
  2. Menampilkan kotak peringatan **"Invarian Single Active Worker"**: menegaskan bahwa seorang teknisi hanya dapat aktif di **1 bengkel mitra** pada satu waktu.
  3. **Input Form (`#form-activate-worker`):**
     - `token` (`text`, wajib)
     - `password` (`password`, wajib, min `8` karakter)
     - `passwordConfirmation` (`password`, wajib, min `8` karakter)
  4. Submit memanggil `POST /api/v1/invitations/${token}/accept` dengan body `{ password }`.
  5. Sukses (`IDENTITY_INVITATION_ACCEPTED`) → tampil pesan sukses + tombol ke `/auth/login` + auto-redirect ke `/auth/login` setelah 2 detik.

> **Perbedaan `/auth/invitation` vs `/worker/activate`:**
> - `/auth/invitation` mengumpulkan data lengkap teknisi (`display_name`, `phone`, `gender`, `birth_date`, `sop_agreed`) dan memanggil `/auth/invitation/complete`, lalu redirect ke `/worker/profile`.
> - `/worker/activate` hanya mengirim `{ password }` ke `/invitations/{token}/accept` dan redirect ke `/auth/login`.
> - Keduanya ditangani oleh method backend yang sama: `WorkerInvitationController::acceptInvitation`. Untuk **mobile Flutter**, disarankan menyatukan menjadi 1 layar aktivasi undangan yang mencakup kelengkapan data profil + SOP agreement agar data teknisi langsung lengkap.

---

## 4. Kontrak Backend `WorkerInvitationController` (`identity-service`)

- **Preview (`GET /v1/invitations/{token}/preview`):**
  - Cocokkan `sha256($token)` dengan status `INVITED` dan `expires_at >= now()`. Jika gagal → `410 IDENTITY_INVITATION_EXPIRED`.
- **Accept (`POST /v1/invitations/{token}/accept` atau `/v1/auth/invitation/complete`):**
  - Transaksi DB dengan `lockForUpdate()`.
  - Jika sudah dipakai → `410 IDENTITY_INVITATION_ALREADY_USED`; jika dicabut → `410 IDENTITY_INVITATION_REVOKED`.
  - **Cek Single Active Worker Invariant:** Jika `Membership` dengan `kind = 'WORKER'` dan `status = 'ACTIVE'` sudah ada pada user tersebut → tolak dengan **`409 IDENTITY_WORKER_ACTIVE_PROVIDER_CONFLICT`**.
  - Menetapkan `User.status = 'ACTIVE'`, membuat `Membership` (`kind: 'WORKER'`, `status: 'ACTIVE'`), membuat/mengaktifkan `RoleAssignment` (`WORKER_TECHNICIAN`), memperbarui `UserProfile` (`display_name`, `gender`, `birth_date`, `photo_path`), mencatat log `IDENTITY_WORKER_SOP_ACCEPTED` jika `sop_agreed === true`, mengirim outbox event `identity.membership.activated.v1`, dan mengembalikan `redirect_url: '/worker/profile'`.

