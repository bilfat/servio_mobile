# 06 — Desain & Arah Integrasi Fullstack Role Worker (Mobile ↔ Microservices ↔ Web Provider & Customer)

> **Status Dokumen:** Desain Teknis Final (*Pre-Implementation Blueprint*) — **Belum ada perubahan kode.**  
> **Pendekatan Terpilih:** **Pendekatan 1 (Domain Split `identity-service :8001` + `order-jasa-service :8007`)** dengan sinkronisasi lintas role ke **Provider Web** dan **Customer (Web & Mobile)**.  
> **Referensi Terkait:** [00-INDEX-DAN-ARSITEKTUR-WORKER.md](./00-INDEX-DAN-ARSITEKTUR-WORKER.md) · [05-KONTRAK-API-GAP-DAN-CHECKLIST-VERIFIKASI.md](./05-KONTRAK-API-GAP-DAN-CHECKLIST-VERIFIKASI.md)

---

## 1. Tujuan, Ruang Lingkup & Prinsip Arsitektur

Dokumen ini menjadi satu-satunya acuan arah pengerjaan untuk:
1. **Menyambungkan seluruh tampilan & alur Role Worker di `servio_mobile`** (mulai dari Header/Drawer, Dashboard, Card daftar tugas, Detail Card, Modal eksekusi `05B`, Garansi Rework, Chat Realtime, Notifikasi, hingga Profil & Foto Profil) ke **backend microservices (`api.php`)** secara nyata tanpa data mock.
2. **Membersihkan fitur dummy/tumpang-tindih** yang disepakati untuk dihapus agar alur Worker seragam dengan flow resmi `05B` website.
3. **Membangun backend & integrasi lintas role** untuk fitur baru yang disepakati (**Toggle Kesiapan**, **Check-In Shift Wajib GPS + Pengaturan Jam & Akumulasi Ketepatan Waktu**, **Pelacakan GPS Live + Peta Rute OpenStreetMap**, **Lapor Keterlambatan**, dan **Follow-Up Order Draft `Rp 0`**) supaya terhubung utuh ke **Provider Web** dan **Customer (Mobile & Web)**.

### Prinsip Pemisahan Domain Microservice (Pendekatan 1)
- **`identity-service` (`:8001`)**: Autentikasi, Undangan Worker, Profil & Avatar, Organisasi Provider Naungan, **Toggle Kesiapan Worker**, **Pengaturan Jam Check-In Provider & Absensi Shift Worker**, serta **Koordinat GPS Terakhir Worker untuk Radar Provider**.
- **`order-jasa-service` (`:8007`)**: Seluruh siklus **Order Jasa `05B`** & **Garansi Rework `Rp 0`**, **Upload Media Bukti Lapangan**, **Lapor Keterlambatan Perjalanan**, **Live Tracking GPS Order Aktif**, dan **Follow-Up Order Draft `Rp 0`**.
- **`chat-service` (`:8009`) + Laravel Reverb (`:8089`)**: Chat realtime Worker ↔ Pelanggan & Provider + upload gambar nyata.
- **`notification-service` (`:8010`)**: Notifikasi realtime lintas role (Worker, Provider, Customer) untuk seluruh event baru maupun existing.
- **`after-sales-service` (`:8008`) & `finance-service` (`:8006`)**: Tetap terhubung melalui komunikasi internal S2S yang sudah berjalan dari `:8007` (tidak perlu membuat route worker baru di `:8008` atau `:8006`).

---

## 2. Penjabaran Lengkap Fitur Worker: Mobile vs Web (Kondisi Saat Ini & Target Final)

### 2.1 Inventaris Halaman & Navigasi Worker

| Layar / Route | Web (`servio_web_13`) | Mobile (`servio_mobile`) | Arah Perubahan |
| :--- | :--- | :--- | :--- |
| **Login & Role Guard** (`/auth/login`) | Live `:8001` | Live `:8001` | Pertahankan; pastikan redirect ke `/worker/dashboard` dan `AppUser` menyimpan `activeOrganization.name`, `employeeId`, `avatarUrl`. |
| **Aktivasi Undangan** (`/auth/invitation` & `/worker/activate`) | Live `:8001` | Live `:8001` | Pertahankan; pastikan setelah aktivasi & login seluruh controller worker langsung `syncRemote()`. |
| **Shell, Top Header & Sidebar Drawer** | `Navbar` + `RoleSidebar` (5 menu) | `WorkerTopHeader` + `WorkerShellScaffold` Drawer (5 menu) | Tampilkan **nama Provider naungan** (`activeOrganization.name`), **foto avatar asli** (`Image.network`), badge jumlah tugas masuk + chat belum dibaca, dan toggle **Siap Bertugas / Istirahat** yang live ke `:8001`. |
| **Dashboard Teknisi** (`/worker/dashboard`) | Live `:8007` (`OPERATIONAL`, `SCHEDULE`, `PERFORMANCE_SOP`) + readiness lokal | Mock `MockWorkerPortal` + 3 tab + `_OperationalFieldPanel` (Check-In & SOS) + K3 checklist | Sambungkan KPI, Hero Tugas Aktif, Antrean Hari Ini, & Papan Jadwal ke `:8007`; **hapus Checklist APD K3** dan **hapus Darurat SOS**; ubah **Check-In Shift** menjadi absensi harian wajib GPS (`:8001`) + riwayat ketepatan waktu; tambah info **Provider Naungan**. |
| **Pekerjaan Saya** (`/worker/jobs`) | Live `:8007` (6 tab `05B` + Rework) | Mock `MockWorkerPortal` (6 tab `05B` + Rework) | Sambungkan penuh ke `GET /worker/tasks` & `GET /worker/warranty-jobs` (`:8007`); lengkapi semua field pada `WorkerServiceOrderCard` & `WorkerWarrantyReworkCard`. |
| **Detail Pekerjaan & Eksekusi `05B`** (`/worker/jobs/[jobId]`) | Live `:8007` (`ServiceOrderDetailLayout` + 3 modal) + fallback legacy mock | Mock `MockWorkerPortal` + sheet eksekusi + `WorkerFollowUpDraftSheet` + `SimulatedRouteMapCard` | Sambungkan semua transisi & detail card ke `:8007`; **ganti `SimulatedRouteMapCard`** menjadi peta rute nyata (`flutter_map` + OSRM); **hapus link ke `/materials` & `/proof`**; tambahkan UI **Lapor Keterlambatan** & **Follow-Up Order `Rp 0`**; pakai `image_picker` untuk foto bukti. |
| **Material & Sparepart `D1–D11`** (`/worker/jobs/[jobId]/materials`) | Legacy Mock only (`DomainRepository`) | Mock (`WorkerMaterialsScreen` + 7 tab) | **HAPUS** dari navigasi & UI Mobile (input sparepart tetap di `WorkerDiagnosisSheet` sesuai alur resmi `05B`). |
| **Proof Readings & TTD** (`/worker/jobs/[jobId]/proof`) | Legacy Mock only (`DomainRepository`) | Mock (`WorkerProofReadingsScreen`) | **HAPUS** dari UI Mobile (bukti Before–After & hasil uji cukup lewat `WorkerFinishWorkSheet` sesuai `05B`). |
| **Chat Realtime** (`/worker/chat`) | Live `:8009` + `:8089` | Mock (`ChatController.forWorker()`) | Sambungkan ke `ChatApiService` (`:8009`) + `ReverbSocketClient` (`:8089`) + upload gambar `image_picker`; perbaiki `partnerId` agar memakai ID user asli pelanggan/provider, bukan `'cust-...'`. |
| **Notifikasi Teknisi** (`/worker/notifications`) | Live `:8010` (`Navbar`) | Live `:8010` (`WorkerNotificationController`) | Pertahankan; tambahkan deep-link/routing untuk tipe notif baru (keterlambatan, follow-up, availability/check-in). |
| **Buku Saku Panduan SOP** (`/worker/guide`) | Statis klien (4 tab) | Statis klien (4 tab `MockWorkerSopGuide`) | **Pertahankan sebagai Frontend-Only** (tetap statis, cukup perbarui teks jika ada aturan baru seperti Check-In / Delay). |
| **Profil & Portofolio** (`/worker/profile`) | Live foto & profil `:8001`, mock availability/GPS/kompetensi | Mock avatar, password, GPS, kompetensi, availability | Sambungkan foto profil (`image_picker` + `Image.network`), profil & **Provider naungan** (`:8001`), **Ganti Password** (`:8001`), **Toggle Kesiapan** (`:8001`), **Pelacakan GPS Live** (`:8001`), **Riwayat Check-In & Ketepatan Waktu** (`:8001`); **HAPUS `WorkerCompetencyTreeCard`** (dan pastikan tidak ada di Customer). |

---

## 3. Fitur Existing (Backend Sudah Ada di `api.php`) yang Disambungkan ke Mobile

Pada kelompok ini **tidak perlu membuat alur bisnis baru di backend** (hanya menyambungkan Mobile + merapikan bug kontrak/upload media agar gambar & detail card tampil penuh).

### 3.1 Identity, Profil, Foto Profil & Keamanan (`identity-service :8001`)
- **Endpoint yang dipakai:**
  - `GET /api/v1/auth/me` & `GET /api/v1/profiles/me` → memuat `name`, `email`, `phone`, `employee_id`, `photo_url`, `activeOrganization.id`, `activeOrganization.name`.
  - `POST /api/v1/profiles/me/avatar` (multipart `'file'`) → upload foto asli dari `image_picker` (galeri/kamera) → menyimpan `/storage/avatars/...`.
  - `PATCH /api/v1/profiles/me` → pembaruan profil / hapus foto *(perbaikan kecil di backend `ProfileOrganizationController::updateMyProfile`: izinkan reset `photo_path` saat `clear_avatar: true` atau `photo_path: ""` agar tombol "Hapus Foto Profil" persisten di DB, tidak hanya lokal)*.
  - `POST /api/v1/auth/password/change` → dipakai oleh `_WorkerPasswordForm` di `WorkerProfileHubScreen` melalui `session.changePassword(...)`.
- **Perubahan Tampilan Mobile:**
  - `WorkerShellScaffold` (Drawer), `WorkerProfileHubScreen`, dan `WorkerAssignedProfileCard` wajib merender foto profil asli menggunakan `Image.network(ApiConfig.resolveMediaUrl(user?.avatarUrl, baseUrl: ApiConfig.identityBaseUrl))` dengan fallback inisial bila `photo_url` masih `/brand/logo.png` atau null.
  - Menampilkan **Nama Provider Naungan** (`user.organizationName` / `activeOrganization.name`) secara eksplisit pada `WorkerTopHeader` / Drawer, `WorkerDashboardScreen` (sub-header identitas), dan `WorkerProfileHubScreen`.

### 3.2 Seluruh Flow Order Jasa `05B` — Card, Detail Card, Diagnosis & Eksekusi (`order-jasa-service :8007`)
- **Endpoint yang disambungkan di `OrderJasaApiService` (`:8007`):**
  - `GET /api/v1/order-jasa/worker/tasks?per_page=50`
  - `GET /api/v1/order-jasa/worker/tasks/{assignment_id}` & `GET /api/v1/order-jasa/orders/{id}`
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/respond` (`ACCEPT` / `REJECT` + `reason`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/visit` (`OTW`, `ARRIVED`, `START_DIAGNOSIS`, `START_EXECUTION`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/diagnosis` (`findings`, `root_cause`, `recommended_actions`, `work_items`, `part_items`, `diagnosis_photos`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/orders/{id}/consent` (`method: WORKER_RECORDED_IN_PERSON`, `decision`, `statement_acknowledged: true`, `customer_present_reported: true`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/execution/finish` (`summary`, `test_result`, `evidence[]` min 1 `BEFORE` + min 1 `AFTER`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/visit/close` (`reason`, wajib `Idempotency-Key`)
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/issues` (**wajib pakai key `issue_kind` dan `evidence_refs`** sesuai `WorkerTaskController::raiseIssue`, jangan mengikuti bug `issue_type` di web)
- **Perbaikan Mapper & Tampilan Card/Detail Card Mobile (`order_jasa_json_mappers.dart`):**
  1. **Mapper `mapWorkerTask(Map<String, dynamic>)`**: membongkar struktur `WorkerTaskResource` (`assignment_id`, `status`, `assigned_at`, `response_due_at`, `schedule.start_at`, `visit`, `order{...}`) serta melakukan **deduplikasi berdasarkan `order.id`** (prioritaskan attempt `ASSIGNED`/`ACCEPTED` atau terbaru) seperti `HttpOrderJasaRepository.ts` di web.
  2. **Field Card & Detail Card yang sebelumnya belum di-map:**
     - `customerId` (`order.customer_id`) — dipakai untuk inisiasi chat ke pelanggan.
     - `customerName` & `customerPhone` (`order.recipient_snapshot.name` & `phone`) — ditampilkan di `WorkerActiveJobHero`, `WorkerServiceOrderCard`, `WorkerCustomerLocationCard`, & tombol Telepon/WhatsApp (`url_launcher` `tel:` / `https://wa.me/`).
     - `attachmentNames` / foto keluhan (`order.customer_media_refs`) — dirender sebagai `Image.network` bila path `/storage/...` atau `http...` (fallback `ServioPhotoPreviewArt` jika bukan URL).
     - `symptoms` (`order.symptoms`) & `brand` (`symptoms.brand`).
     - `scheduleIsoDate` (`schedule.start_at`) — agar pengelompokan tab **`Hari Ini`** vs **`Terjadwal`** serta badge `Hari Ini` / `Jadwal Terlewat` akurat sesuai zona waktu WIB (`Asia/Jakarta`).
     - `assignmentStatus`, `assignedAtLabel`, `responseDeadlineLabel`, `serviceMode`, `subcategoryName`, `serviceThumbnailUrl`.
     - **KPI Dashboard:** `completedMonthCount`, `fullRepairCompletedCount`, & `diagnosisOnlyCompletedCount` dihitung dari data real backend (hapus angka mock `+ 17` / `- 3`).
  3. **Upload Foto Nyata (`image_picker`):**
     - Karena `WorkerDiagnosisSheet`, `WorkerFinishWorkSheet`, dan `CompleteWarrantyReworkSheet` saat ini hanya memakai nama file preset string, perlu ditambah endpoint **`POST /api/v1/order-jasa/worker/media`** di `:8007` (menyimpan file gambar ke disk `public/storage/worker_media/...` dan mengembalikan URL `/storage/worker_media/...`, ditambah rewrite `/storage/worker_media/:path*` di `next.config.ts`) sehingga foto asli dari `image_picker` bisa diunggah dan dilihat oleh Worker, Customer, dan Provider via `Image.network`.

### 3.3 Pekerjaan Garansi Rework `Rp 0` (`order-jasa-service :8007`)
- **Endpoint yang disambungkan:**
  - `GET /api/v1/order-jasa/worker/warranty-jobs`
  - `POST /api/v1/order-jasa/worker/warranty-jobs/{id}/accept`
  - `POST /api/v1/order-jasa/worker/warranty-jobs/{id}/otw`
  - `POST /api/v1/order-jasa/worker/warranty-jobs/{id}/start-work`
  - `POST /api/v1/order-jasa/worker/warranty-jobs/{id}/complete` (`completion_evidence`, `notes`, wajib `Idempotency-Key`)
- **Penyesuaian Mapper & Backend:**
  - Samakan status `COMPLETED` dari backend dengan `WorkerReworkStatus.done`.
  - Lengkapi resource/response `warrantyJobs` di `WorkerTaskController` (join ringan dari `source_order_id` di `:8007`) agar `order_no`, `service_title`, `provider_name`, `customer_name`, `customer_phone`, `address_street`, `city_label`, `complaint_text`, dan `evidence_photos` ikut terkirim bersih ke mobile tanpa harus menembak `/after-sales/business/cases` (yang memang khusus role `MERCHANT`/`PROVIDER`).
  - *(Keputusan desain — Security & Ownership Fix):* Hapus hardcoded dev UUID `acfdfc27-9ba5-472f-bec1-3c372f47fff6` di `WorkerTaskController::warrantyJobs()` dan `InternalOrderJasaController::createWarrantyJob()`. Pada `createWarrantyJob()`, jika `worker_id` tidak dikirim dari `:8008`, isi otomatis dari `worker_id` order asal (`source_order_id`) atau biarkan `null`. Batasi `warrantyJobs()` hanya untuk `worker_id = $actor->id` atau job `worker_id IS NULL` milik `provider_org_id` yang sama, dan wajibkan validasi kepemilikan/organisasi pada mutasi `accept`/`otw`/`start-work`/`complete` (`accept` sekaligus mengunci `worker_id = $actor->id`).
  - *(Keputusan desain — Bukti Foto Garansi):* Field `completion_evidence` mendukung URL media hasil `/storage/worker_media/...`, dan tampilan Customer/After-Sales merendernya sebagai gambar apabila bernilai path/URL media.

### 3.4 Chat Realtime (`chat-service :8009` + Reverb `:8089`)
- **Wiring di `AppControllerRegistry`:**
  - Ganti `ChatController.forWorker()` menjadi instance `ChatController` yang terhubung ke `chatService` (`:8009`), `reverbClient` (`:8089`), `canUseRemote: () => hasLiveSession`, dan `currentUserIdProvider`.
  - Panggil `workerChatController.syncInboxRemote()` saat login Worker di `refreshLiveSessionSync()`.
  - Saat buka chat dari order (`WorkerJobsScreen` & `WorkerJobDetailScreen`), gunakan **`order.customerId`** (bukan `'cust-${order.id}'`) untuk chat Pelanggan, dan `providerOwnerUserId` (disediakan di `WorkerTaskResource` / `order`) untuk chat Provider Naungan, lalu inisiasi room via `POST /chat/conversations/initiate`.
  - Hubungkan `image_picker` pada picker galeri/kamera di `ChatRoomScreen` agar mengirim file nyata ke `POST /chat/upload-media`.

---

## 4. Fitur Tambahan Baru yang Dijadikan Backend & Terhubung Lintas Role (Worker ↔ Provider Web ↔ Customer Web & Mobile)

Berikut 5 fitur tambahan yang membutuhkan **endpoint baru / pengaktifan model di backend** serta integrasi UI di role terkait (**Worker Mobile**, **Provider Web**, dan **Customer Mobile & Web**).

### 4.1 Toggle Kesiapan Worker (`Siap Bertugas` ↔ `Istirahat`) + Notifikasi & Pantau di Provider Web
- **Alur Bisnis:**
  1. Worker menekan toggle `Siap Bertugas` / `Istirahat` di `WorkerTopHeader`, `WorkerShellScaffold` Drawer, atau `WorkerProfileHubScreen`.
  2. Backend menyimpan status kesiapan + waktu perubahan, lalu **mengirim notifikasi ke akun Owner Provider Naungan** via `notification-service` (`:8010`) — contoh: *"Ahmad Teknisi kini Siap Bertugas"* / *"Ahmad Teknisi sedang Istirahat"*.
  3. Di **Provider Web (`/provider/workers`)**, daftar teknisi menampilkan badge status kesiapan real-time (`Siap Bertugas` / `Istirahat`) beserta kapan terakhir diubah, sehingga Provider tahu siapa yang siap menerima penugasan.
- **Desain Backend (`identity-service :8001`):**
  - Migrasi kolom pada `memberships` (khusus `kind = 'WORKER'`): `availability_status` (`AVAILABLE` | `UNAVAILABLE`, default `AVAILABLE`), `availability_updated_at`.
  - Endpoint Worker (`identity.auth`):
    - `GET /api/v1/worker/availability` → mengembalikan `{ status, updated_at, organization_id, organization_name }`.
    - `PATCH /api/v1/worker/availability` → payload `{ status: 'AVAILABLE'|'UNAVAILABLE' }` → update DB + dispatch notifikasi `:8010` ke pemilik organisasi (`kind = 'OWNER'`) dengan `category: 'OPERATIONAL'`, `event_type: 'worker.availability.changed'`, `targetRoute: '/provider/workers'`.
  - Update `WorkerInvitationController::formatWorkerPayload` agar menyertakan `availability_status`, `availability_updated_at`, dan `isOnline` berbasis `availability_status === 'AVAILABLE' && status === 'ACTIVE'`.
- **Integrasi Web (`servio_web_13`):**
  - Tambahkan `/worker/availability` ke `isIdentityRoute` di `servioApi.ts` (sehingga web `/worker/profile` & `/worker/dashboard` juga memakai API nyata, bukan fallback mock/localStorage).
  - Update `/provider/workers/page.tsx` untuk menampilkan kolom/badge `Siap Bertugas` vs `Istirahat` dari data live API.
- **Keputusan Desain — Aturan Penugasan saat `Istirahat` (`UNAVAILABLE`):** Ketika Worker berstatus `UNAVAILABLE`, sistem **memblokir** Provider dari menugaskan order baru ke Worker tersebut (`422` pada `ProviderDispatchService::assignWorker` / `verifyWorkerEligibility`, serta opsi teknisi dinonaktifkan pada `ProviderAssignWorkerModal` dan ditandai `Istirahat` di `/provider/workers`). Tugas yang sudah diterima sebelumnya tetap dapat diselesaikan.

### 4.2 Check-In Staff Harian (Wajib GPS) + Pengaturan Jam oleh Provider + Akumulasi Ketepatan Waktu
- **Tujuan:** Mencatat absensi mulai shift kerja harian teknisi (berbeda dari tombol `ARRIVED` yang khusus saat tiba di rumah pelanggan).
- **Aturan Wajib GPS:**
  - Tombol `Check-In Shift` di `WorkerDashboardScreen` **wajib** mengambil koordinat GPS aktif dari perangkat (`geolocator`) dengan akurasi valid. Jika izin lokasi mati/ditolak, check-in ditolak dan muncul arahan mengaktifkan GPS.
  - Saat berhasil, sistem mencatat: **tanggal**, **jam check-in (WIB)**, **koordinat `latitude`, `longitude`, `accuracy_m`**, **alamat/area ringkas**, serta membandingkannya dengan **jam batas check-in yang diatur Provider** untuk menghasilkan status **`ON_TIME` (Tepat Waktu)** atau **`LATE` (Terlambat X menit)**.
- **Desain Backend (`identity-service :8001`):**
  - Migrasi 1 — kolom pada `organization_profiles`:
    - `worker_checkin_time` (`string(5)`, mis. `'08:30'`) & `worker_checkin_grace_minutes` (`integer`, mis. `15`) & `worker_checkin_timezone` (`'Asia/Jakarta'`).
  - Migrasi 2 — tabel `worker_check_ins`:
    - `id` (char 36 PK), `organization_id`, `membership_id`, `worker_user_id`, `work_date` (date, unique per `[worker_user_id, work_date]`), `checked_in_at` (datetime), `expected_time` (`HH:mm`), `grace_minutes`, `status` (`ON_TIME` | `LATE`), `late_minutes` (int), `latitude` (decimal 10,7), `longitude` (decimal 10,7), `accuracy_m` (int), `location_label` (string nullable), `notes` (string nullable).
  - Endpoint Worker (`identity.auth`, role `WORKER_TECHNICIAN`):
    - `POST /api/v1/worker/check-in` → payload `{ latitude (required|numeric), longitude (required|numeric), accuracy_m?, location_label?, notes? }` → cek jam batas dari `organization_profiles`, hitung `ON_TIME`/`LATE`, simpan record, kirim notifikasi ke Provider (`:8010`), kembalikan record + ringkasan akumulasi bulan berjalan.
    - `GET /api/v1/worker/check-ins?month=&year=` → mengembalikan:
      - `today_checkin` (apakah hari ini sudah check-in, jam, lokasi, status),
      - `schedule_rule` (`expected_time`, `grace_minutes`),
      - `summary` (akumulasi: `total_days`, `on_time_count`, `late_count`, `punctuality_rate_percent`),
      - `items[]` (riwayat log check-in harian masing-masing worker: tanggal, jam, lokasi, status).
  - Endpoint Provider (`identity.auth`, owner organisasi `PROVIDER`):
    - `GET /api/v1/provider/attendance-settings` & `PATCH /api/v1/provider/attendance-settings` (`worker_checkin_time`, `worker_checkin_grace_minutes`).
    - `GET /api/v1/provider/workers/attendance-recap?month=&year=` → daftar seluruh worker dengan akumulasi `total_check_ins`, `on_time_count`, `late_count`, `punctuality_rate`, `today_checkin` (jam + koordinat/lokasi hari ini), & rincian riwayat check-in per worker.
- **Integrasi Lintas Role:**
  - **Worker Mobile (`WorkerDashboardScreen` & `WorkerProfileHubScreen`):** Kartu `"Absensi Check-In Shift"` (tampilkan jam wajib dari Provider, status check-in hari ini + lokasi, tombol `Check-In Shift (Wajib GPS)`, dan ringkasan/riwayat ketepatan waktu pribadi `Tepat Waktu vs Terlambat`).
  - **Provider Web (`/provider/workers`):**
    1. Panel/Modal **"Atur Jam Check-In Teknisi"** (set jam masuk, mis. `08:30`, dan toleransi menit) yang langsung terhubung ke `PATCH /provider/attendance-settings`.
    2. Tab / Seksi **"Kehadiran & Ketepatan Waktu"** menampilkan tabel akumulasi per teknisi (Total Hadir, Tepat Waktu, Terlambat, `% Ketepatan Waktu`, Status & Lokasi Check-In Hari Ini) serta detail log harian per worker.
- **Keputusan Desain — Aturan Check-In Shift (Non-Blocking Attendance):** `Check-In Shift` bersifat pencatatan absensi & akumulasi ketepatan waktu (*non-blocking*): jika belum check-in, aplikasi menampilkan banner pengingat di Dashboard Worker tanpa memblokir penerimaan order darurat/`OTW`, sementara status ketepatan waktu (`ON_TIME` / `LATE` / `NOT_CHECKED_IN`) tercatat penuh untuk Provider di `/provider/workers`.

### 4.3 Pelacakan GPS Live + Peta Rute Interaktif (`flutter_map` + OSRM + `geolocator`)
- **Arah Integrasi 3 Role (Worker Mobile ↔ Backend ↔ Provider Web & Customer Web/Mobile):**
  1. **Worker Mobile (`geolocator` + `flutter_map`):**
     - Saat toggle GPS di `WorkerProfileHubScreen` aktif (atau saat worker dalam status `OTW` pada sebuah order), aplikasi mengirim lokasi berkala (interval mis. setiap 15–30 detik atau saat pindah >30m) ke backend.
     - Pada `WorkerJobDetailScreen` (`WorkerCustomerLocationCard` / sheet Peta Rute), mengganti `SimulatedRouteMapCard` dengan **Peta Rute OpenStreetMap nyata (`flutter_map`)**: menampilkan pin lokasi teknisi (live GPS), pin lokasi pelanggan (`address_snapshot.latitude/longitude`), garis rute jalan dari **OSRM** (`router.project-osrm.org` dengan fallback garis lurus bila offline), estimasi jarak (km) & ETA (menit), serta tombol sekunder `"Buka Navigasi Google Maps"` (`url_launcher`).
  2. **Backend:**
     - **`identity-service` (`:8001`)**:
       - Migrasi kolom pada `memberships` (atau tabel `worker_locations`): `last_gps_lat`, `last_gps_lng`, `last_gps_accuracy_m`, `last_gps_address`, `is_gps_tracking`, `last_gps_updated_at`.
       - Endpoint Worker: `POST /api/v1/worker/location` (`{ is_tracking, latitude, longitude, accuracy_m?, address? }`) + `GET /api/v1/worker/location`.
       - `WorkerInvitationController::listWorkers` menyertakan field GPS terbaru ini agar Provider bisa memantau seluruh teknisinya.
     - **`order-jasa-service` (`:8007`)**:
       - Migrasi kolom pada `service_visits`: `last_worker_lat`, `last_worker_lng`, `last_location_at`, `eta_minutes`, `distance_km`, `delay_minutes`, `delay_reason`, `delayed_at`.
       - Endpoint Worker: `POST /api/v1/order-jasa/worker/tasks/{id}/location` (`{ latitude, longitude, accuracy_m?, eta_minutes?, distance_km? }`) — update koordinat kunjungan aktif (`WORKER_ON_THE_WAY` / `WORKER_ARRIVED`).
       - Endpoint Customer/Shared: `GET /api/v1/order-jasa/orders/{id}/tracking` (atau melengkapi `GET /orders/{id}/timeline` + `CustomerOrderResource`) agar mengembalikan `worker_location: { lat, lng, updated_at }`, `destination: { lat, lng, address }`, `eta_minutes`, `distance_km`, dan info delay aktif.
  3. **Provider Web (`/provider/workers`):**
     - Menambahkan bagian/modal **"Radar Lokasi Teknisi"** (memakai peta Leaflet/OSM atau koordinat + pin link lokasi) yang membaca posisi GPS terbaru dari seluruh teknisi aktif yang sedang berbagi lokasi (`is_gps_tracking === true`) serta status order yang sedang dikerjakan.
  4. **Customer Mobile (`LiveServiceTrackingScreen`) & Customer Web (`/tracking/service/[orderId]`):**
     - **Customer Mobile:** Mengganti `SimulatedRouteMapCard` di `LiveServiceTrackingScreen` dengan **`flutter_map` + OSRM** yang polling berkala ke `GET /order-jasa/orders/{id}/tracking`, menampilkan pin teknisi bergerak, pin alamat rumah pelanggan, garis rute, ETA aktual, dan badge jika teknisi melaporkan keterlambatan.
     - **Customer Web (`/tracking/service/[orderId]`):** Mengupdate `useTracking.ts` (yang sebelumnya fallback mock karena `/tracking/*` belum ada di backend) agar membaca `GET /api/v1/order-jasa/orders/{id}/tracking`, dan menampilkan posisi/ETA live + peta OSM/Leaflet (atau status real-time + koordinat) menggantikan SVG statis saat ini.
- **Keputusan Desain Teknis *(Privacy & Background OTW)*:**
  - **Batas Privasi Customer:** `GET /order-jasa/orders/{id}/tracking` hanya mengembalikan `worker_location` dari `service_visits.last_worker_lat/lng` selama status order berada di fase perjalanan/kunjungan aktif (`WORKER_ON_THE_WAY` dan `WORKER_ARRIVED`), dan **tidak pernah** mengambil fallback dari `memberships.last_gps_*` ketika teknisi belum `OTW`.
  - **Tracking saat Navigasi Google Maps (`OTW`):** Tracking GPS pada `WorkerProfileHubScreen` berjalan saat aplikasi aktif (*foreground*), sedangkan selama order berstatus `WORKER_ON_THE_WAY`, stream `geolocator` di Android menggunakan `AndroidSettings(foregroundNotificationConfig: ...)` bawaan `geolocator` agar update lokasi ke Customer & Provider tetap hidup walaupun teknisi berpindah ke Google Maps eksternal atau mengunci layar.

### 4.4 Lapor Keterlambatan Perjalanan (Alasan + Durasi Menit)
- **Alur Bisnis:**
  - Saat status order `WORKER_ACCEPTED` atau `WORKER_ON_THE_WAY`, Worker dapat menekan **"Laporkan Keterlambatan"** di `WorkerJobDetailScreen` (dan `WorkerActiveJobHero`).
  - Modal meminta **Alasan Keterlambatan** (preset: *Macet lalu lintas*, *Hujan deras / cuaca*, *Kendala kendaraan*, *Pekerjaan sebelumnya mundur*, *Lainnya* + catatan) dan **Durasi Keterlambatan** (mis. 15 / 30 / 45 / 60 menit atau input menit).
- **Desain Backend (`order-jasa-service :8007`):**
  - Endpoint: `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/delay` (middleware `order_jasa.idempotency`), validasi: `delay_minutes: required|integer|min:5|max:240`, `reason: required|string|min:3|max:500`.
  - Efek: update `service_visits` (`delay_minutes`, `delay_reason`, `delayed_at`, `eta_minutes`), catat event `VISIT_DELAYED` di `service_order_events` (tampil di Timeline), dan kirim notifikasi ke **Customer** (`order_jasa.visit.delayed`) **dan Owner Provider** via `:8010`.
  - *(Keputusan desain — Laporan Berulang):* Jika Worker mengirim laporan keterlambatan lebih dari sekali pada visit yang sama, nilai `delay_minutes`, `delay_reason`, dan `eta_minutes` aktif diperbarui dengan laporan terbaru sementara setiap laporan tetap tercatat kronologis pada `service_order_events`.
- **Integrasi Lintas Role:**
  - **Worker Mobile:** Tombol & modal `WorkerReportDelaySheet` + tampil info keterlambatan di card/timeline.
  - **Customer Mobile (`ServiceOrderDetailScreen` & `LiveServiceTrackingScreen`) & Customer Web (`/orders/[orderId]` & `/tracking/service/[orderId]`):** Menampilkan banner peringatan keterlambatan (alasan + tambahan menit + ETA baru) dan riwayatnya di timeline.
  - **Provider Web (`/provider/orders/[orderId]`):** Tampil event keterlambatan pada timeline order & notifikasi Provider.

### 4.5 Follow-Up Order Draft `Rp 0` (Worker ↔ Pelanggan ↔ Backend)
- **Alur Bisnis:**
  - Ketika order gagal lanjut pada kunjungan pertama karena sparepart belum tersedia (atau butuh penjadwalan ulang tindakan lanjutan bebas biaya survei `Rp 0`), Worker dapat mengajukan **Draft Order Lanjutan** yang merangkum hasil diagnosa awal & daftar sparepart yang diperlukan.
  - Pelanggan menerima notifikasi dan melihat tawaran **"Lanjutkan Perbaikan (Bebas Biaya Survei Rp 0)"** di halaman detail order-nya, bisa **berkomunikasi via Chat** dengan teknisi/provider bila perlu, lalu **memilih tanggal & slot jam kunjungan lanjutan** untuk mengaktifkan order baru `Rp 0` (langsung masuk fase siap dikerjakan / dijadwalkan).
- **Desain Backend (`order-jasa-service :8007` — mengaktifkan tabel `followup_order_drafts` yang sudah ada di migrasi!):**
  - Model `FollowupOrderDraft` sudah ada di `app/Models/FollowupOrderDraft.php` dan tabel `followup_order_drafts` sudah ada di migrasi `2026_10_28_000018_create_followup_order_drafts_table.php` (`origin_order_id`, `customer_id`, `provider_org_id`, `diagnosis_version_id`, `service_offering_id`, `draft_snapshot`, `diagnosis_reuse_entitlement_hash`, `status`, `activated_order_id`, `eligibility_reason`, `expires_at`).
  - Endpoint baru di `:8007`:
    1. **Worker (`POST /api/v1/order-jasa/worker/tasks/{assignment_id}/follow-up-draft`)**: membuat `FollowupOrderDraft` (`status: 'DRAFT'`) dari diagnosis terbaru + catatan sparepart yang dibutuhkan + rekomendasi tanggal/slot, lalu kirim notifikasi `:8010` ke **Customer** (`order_jasa.followup.proposed`, `targetRoute: '/orders/{origin_order_id}'`) dan ke **Provider**. *(Keputusan desain — Prasyarat & Order Asal: Sesuai kolom `diagnosis_version_id NOT NULL` di migrasi, draft hanya dapat dibuat setelah `DiagnosisVersion` ada [status `DIAGNOSIS_SUBMITTED`, `CONSENT_APPROVED`, atau `VISIT_CLOSED`]. Jika order asal belum tertutup, backend otomatis menutup kunjungan asal ke `VISIT_CLOSED` [membebaskan `booking_active_assignments`] agar antrean worker tidak terkunci.)*
    2. **Shared Read (`CustomerOrderResource` & `WorkerTaskResource`)**: sertakan field `follow_up_draft` pada response order jika ada record `FollowupOrderDraft` untuk `origin_order_id`.
    3. **Customer (`POST /api/v1/order-jasa/orders/{id}/follow-up-confirm`)**: Customer memilih `scheduled_start_at` & `scheduled_end_at` → mengunci `FollowupOrderDraft` menjadi `ACTIVATED`, membuat `ServiceOrder` baru (`diagnosis_fee_idr = 0`, `diagnosis_fee_exemption_type = 'FOLLOWUP_REUSE'`, `original_order_id = origin_order_id`, `status = 'PAID_WAITING_DISPATCH'`, `provider_decision_status = 'ACCEPTED'`, `activated_order_id`), menyalin diagnosis/context ke order baru, dan mengirim notifikasi ke Provider & Worker. *(Keputusan desain — Siklus Order Baru: Order lanjutan `Rp 0` langsung siap di-dispatch Provider tanpa perlu survei berbayar lagi dan tetap memakai alur resmi `05B` [`OTW → ARRIVED → START_DIAGNOSIS` konfirmasi akhir → `consent` → `execution/finish`] agar tagihan sparepart/jasa tetap valid di `ConsentService` & `ExecutionBillingService`.)*
- **Integrasi Lintas Role:**
  - **Worker Mobile:** `WorkerFollowUpDraftSheet` diubah menjadi **proposal-only** (isi catatan, daftar sparepart yang dibutuhkan, opsional rekomendasi jadwal, & tombol `"Chat Pelanggan"`) mengirim ke `/follow-up-draft` (tidak lagi memicu `confirmFollowUpDraft` langsung dari sisi worker).
  - **Customer Mobile (`FollowUpBookingSheet` di `ServiceOrderDetailScreen`) & Customer Web (`FollowUpOrderDraftModal` di `/orders/[orderId]`):** Menampilkan data draft real dari backend `follow_up_draft`, tombol Chat, dan saat dikonfirmasi memanggil `POST /orders/{id}/follow-up-confirm` lalu membuka detail order baru `Rp 0`.

---

## 5. Fitur yang Dibiarkan Frontend-Only (Tanpa Backend) & Fitur yang Dihapus

### 5.1 Dibiarkan Frontend-Only (Tidak Perlu Backend)
1. **Buku Saku Panduan SOP (`/worker/guide` — `WorkerGuideScreen`):** Berisi 4 tab konten referensi aturan operasional (`8 Langkah SOP`, `Batasan Wewenang`, `Biaya & Sparepart`, `Garansi & Uang Aman`). Sifatnya dokumentasi statis di aplikasi (cukup dikelola sebagai data statis klien di web & mobile).
2. **Shortcut `"Buka di Google Maps"` (`url_launcher`):** Membuka aplikasi Google Maps eksternal menggunakan koordinat tujuan pelanggan (`latitude, longitude`) sebagai pelengkap peta internal `flutter_map` — murni aksi sisi perangkat.

### 5.2 Dihapus Total dari Mobile Worker (dan Dipastikan Tidak Tampil di Customer)
1. **Checklist APD & Peralatan K3 (6 item)** pada Tab 3 `WorkerDashboardScreen` (`WorkerK3ChecklistTab` bagian checklist dihapus; Tab 3 dirampingkan menjadi Performa & Alur 14 Tahap atau dipindah/disesuaikan agar bersih).
2. **Kompetensi Layanan Worker (`WorkerCompetencyTreeCard`)** pada `WorkerProfileHubScreen` (beserta `MockWorkerPortal.createInitialCompetencies()` & modelnya). *Hasil audit: halaman Customer web & mobile sudah dipastikan tidak menampilkan data kompetensi worker.*
3. **Stasiun Sparepart `D1–D11` (`/worker/jobs/:jobId/materials` — `WorkerMaterialsScreen`)** beserta tombol `"Kelola Sparepart & Material"` di `WorkerStatusHeroPanel` dan `WorkerSparepartStationStore`.
4. **Proof Readings & Tanda Tangan Digital (`/worker/jobs/:jobId/proof` — `WorkerProofReadingsScreen`)**.
5. **Darurat SOS** (`triggerEmergencySos`, `clearEmergencySos`, `_SosPromptDialog`) pada `_OperationalFieldPanel` di `WorkerDashboardScreen`.

---

## 6. Peta Rencana Dampak Kode & Urutan Gelombang Pengerjaan (Untuk Langkah Selanjutnya)

### 6.1 Peta Area yang Akan Disentuh
1. **Backend (`servio_web_13/backend/services/`):**
   - `identity-service` (`:8001`): migrasi `availability_status` & `worker_gps_*` pada `memberships`, `worker_checkin_time/grace` pada `organization_profiles`, tabel `worker_check_ins`; controller & routes `api.php` untuk `/worker/availability`, `/worker/check-in`, `/worker/check-ins`, `/worker/location`, `/provider/attendance-settings`, `/provider/workers/attendance-recap`; update `WorkerInvitationController::formatWorkerPayload` & `ProfileOrganizationController::updateMyProfile`.
   - `order-jasa-service` (`:8007`): migrasi `last_worker_lat/lng`, `eta_minutes`, `distance_km`, `delay_*` pada `service_visits`; controller & routes `api.php` untuk `/worker/media`, `/worker/tasks/{id}/location`, `/worker/tasks/{id}/delay`, `/worker/tasks/{id}/follow-up-draft`, `/orders/{id}/tracking`, `/orders/{id}/follow-up-confirm`; lengkapi `WorkerTaskResource`, `CustomerOrderResource`, & `warrantyJobs`.
   - `notification-service` (`:8010`): tidak butuh perubahan struktur (sudah terima event dinamis via `/internal/v1/notifications`).
2. **Website (`servio_web_13/src` & `next.config.ts`):**
   - `next.config.ts` & `servioApi.ts` & `orderJasaApi.ts`: rewrite `/storage/worker_media/*`, route matcher `isIdentityRoute` untuk `/worker/*` & `/provider/attendance*`, perbaiki payload `raiseWorkerIssue` (`issue_kind`).
   - **Provider Web (`/provider/workers` & `/provider/orders/[orderId]`):** UI setting jam check-in, tabel akumulasi ketepatan waktu & riwayat check-in per worker, badge kesiapan real-time (`Siap Bertugas` / `Istirahat`), radar lokasi GPS teknisi, dan tampilan event keterlambatan.
   - **Customer Web (`/tracking/service/[orderId]` & `/orders/[orderId]`):** sambungkan `useTracking` ke `/order-jasa/orders/{id}/tracking`, tampilkan peta/posisi live + info keterlambatan, dan sambungkan `FollowUpOrderDraftModal` ke `/order-jasa/orders/{id}/follow-up-confirm`.
   - **Worker Web (`/worker/profile`, `/worker/dashboard`):** sambungkan toggle kesiapan ke `/worker/availability` agar sinkron dengan mobile & Provider Web.
3. **Mobile (`servio_mobile/`):**
   - `pubspec.yaml`: tambah `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `url_launcher`.
   - `lib/features/worker_portal/` & `worker_dashboard/` & `lib/shared/`: hapus fitur yang dibuang; buat `WorkerApiService` (`:8001` & `:8007`); sambungkan `WorkerPortalController`, `AppControllerRegistry`, `workerChatController`, `WorkerProfileHubScreen` (foto profil asli + Provider naungan + ganti password), seluruh card & detail card `05B` + Rework, peta rute `flutter_map` + OSRM, Check-In Shift wajib GPS + riwayat ketepatan waktu, Lapor Keterlambatan, & Follow-Up Draft.
   - `lib/features/service_orders/` (Customer Mobile): update `LiveServiceTrackingScreen` memakai `flutter_map` + OSRM + live koordinat & info delay dari `/orders/{id}/tracking`, serta sambungkan `FollowUpBookingSheet` ke `/orders/{id}/follow-up-confirm`.

### 6.2 Urutan Eksekusi (Setelah Dokumen Ini Disetujui)
1. **Gelombang 1 — Pembersihan UI & Koneksi Fitur Existing (`05B`, Rework, Chat, Profil & Foto):**
   - Bersihkan 5 fitur yang dihapus di mobile, pasang `image_picker`, sambungkan `05B` + Rework + Chat + Profil/Avatar/Password + Provider Naungan, tambahkan `/worker/media` di `:8007`.
2. **Gelombang 2 — Backend & Lintas Role Fitur Tambahan:**
   - Implementasi backend + mobile + web untuk: Toggle Kesiapan + Notif Provider, Check-In Shift Wajib GPS + Pengaturan Jam & Akumulasi di Provider Web, GPS Live + Peta Rute OSM (`flutter_map` + OSRM) di Worker/Provider/Customer, Lapor Keterlambatan, dan Follow-Up Order Draft `Rp 0`.

---

### Checklist Kesiapan Sebelum Masuk `writing-plans`
- [x] Pemisahan tegas Fitur Existing vs Fitur Tambahan vs Frontend-Only vs Dihapus
- [x] Verifikasi seluruh endpoint & tabel database di `identity-service` (`:8001`), `order-jasa-service` (`:8007`), `chat-service` (`:8009`), dan `notification-service` (`:8010`)
- [x] Pemetaan dampak lintas role: **Worker Mobile**, **Provider Web**, **Worker Web**, dan **Customer (Web & Mobile)**
- [x] Nol perubahan kode dilakukan selama tahap desain ini
