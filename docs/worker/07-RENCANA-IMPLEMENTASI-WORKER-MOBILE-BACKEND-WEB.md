# Fullstack Worker Portal Integration (Mobile ↔ Microservices ↔ Web Provider & Customer) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menghubungkan seluruh tampilan, aksi, card, detail card, chat, notifikasi, profil/foto profil, dan alur kerja Role Worker (`WORKER_TECHNICIAN`) di `servio_mobile` ke backend microservices (`:8001`, `:8007`, `:8009`, `:8010`), membersihkan 5 fitur non-aktif/tumpang-tindih, serta membangun backend dan integrasi lintas role (Worker Mobile ↔ Provider Web ↔ Customer Mobile & Web) untuk **Toggle Kesiapan**, **Check-In Shift Wajib GPS + Pengaturan Jam & Akumulasi**, **Pelacakan GPS Live + Peta Rute OSM/OSRM**, **Lapor Keterlambatan**, dan **Follow-Up Order Draft `Rp 0`**.

**Architecture:** Menggunakan **Pendekatan 1 (Domain Split)**: `identity-service` (`:8001`) memegang identitas, profil/avatar, naungan organisasi provider, kesiapan bertugas (`AVAILABLE`/`UNAVAILABLE`), absensi check-in shift wajib GPS + jadwal Provider, dan koordinat GPS radar teknisi; sedangkan `order-jasa-service` (`:8007`) memegang eksekusi `05B`, garansi rework `Rp 0`, upload media bukti kerja `/worker/media`, live tracking/delay kunjungan, dan Follow-Up Order Draft `Rp 0`. Seluruh endpoint dipanggil memakai `Authorization: Bearer <token>` (tanpa `X-Gateway-Key` di client) dengan `Idempotency-Key` pada mutasi `05B`, notifikasi via `:8010`, serta sinkronisasi UI lintas role pada Web Next.js (`servio_web_13`) dan Flutter (`servio_mobile`).

**Tech Stack:** Laravel 12 / PHP 8.2 + MySQL + PHPUnit (`servio_web_13/backend/services/*`), Next.js 16 + TypeScript (`servio_web_13/src`), Flutter / Dart `^3.9.2` + `http` + `flutter_map` + `latlong2` + `geolocator` + `image_picker` + `url_launcher` (`servio_mobile`), OSRM Public Routing API, OpenStreetMap Tiles, Laravel Reverb (`:8089`).

**Spec:** [06-DESAIN-INTEGRASI-WORKER-MOBILE-BACKEND-WEB.md](./06-DESAIN-INTEGRASI-WORKER-MOBILE-BACKEND-WEB.md)

---

## Global Constraints

- **Aturan Ukuran & Tema Flutter (`servio_mobile/AGENTS.md`):** Semua file `.dart` wajib `< 1000` baris (target sehat 150–400 baris), tidak ada hardcode warna/font/borderRadius di luar token `lib/core/theme/`, dan mendukung Light & Dark theme.
- **Autentikasi & Idempotency:** Seluruh request mobile memakai header `Authorization: Bearer <token>`. Mutasi `05B` (`respond`, `visit`, `diagnosis`, `consent`, `execution/finish`, `visit/close`, `issues`, `warranty-jobs/{id}/complete`, `delay`, `follow-up-draft`, `follow-up-confirm`) wajib menyertakan `Idempotency-Key` (16–128 karakter `[A-Za-z0-9_-]`).
- **Perbaikan Bug Kontrak Web & Payload:** Endpoint `/worker/tasks/{id}/issues` wajib mengirim `issue_kind` dan `evidence_refs` (bukan `issue_type`). Endpoint `/after-sales/business/cases` tidak boleh dipanggil oleh akun Worker.
- **Aturan Penugasan & Check-In:** Status Worker `UNAVAILABLE` (*Istirahat*) **memblokir** Provider menugaskan order baru (`422`), sedangkan `Check-In Shift` bersifat pencatatan absensi harian wajib GPS (*non-blocking* terhadap pekerjaan darurat/reguler dengan banner pengingat di Dashboard Worker).
- **Platform Scope `servio_mobile`:** Proyek saat ini memiliki target `android/` dan `web/` (tidak ada direktori `ios/`).
- **Stabilitas Offline Test & Verifikasi:** Semua unit/widget test Flutter wajib tetap lulus secara offline (`canUseRemote: false` saat diuji tanpa server live). Wajib menjalankan `phpunit`, `npx tsc --noEmit`, `flutter analyze`, dan `flutter test` setelah perubahan pada masing-masing lapisan.

## Review Focus

1. **Kebocoran Privasi GPS Pelanggan (`Task 2` & `Task 8`):** `GET /api/v1/order-jasa/orders/{id}/tracking` **wajib** mengembalikan `worker_location: null` apabila order belum berstatus `WORKER_ON_THE_WAY` atau sudah selesai (`COMPLETED`/`CANCELLED`/`DIAGNOSIS_SUBMITTED`), dan dilarang keras mengambil fallback dari `memberships.last_gps_*`. Dipastikan lewat PHPUnit test status pra-OTW vs OTW di `Task 2`.
2. **Keamanan & Isolasi Multi-Tenant Warranty Rework (`Task 2`):** `WorkerTaskController::warrantyJobs()` serta mutasi rework tidak boleh memakai fallback dev UUID (`acfdfc27-...`) atau mengizinkan teknisi dari provider lain menerima/menyelesaikan klaim garansi organisasi lain. Dipastikan lewat PHPUnit test cross-org (`403`) dan same-org claim di `Task 2`.
3. **Konsistensi Siklus Origin Order saat Follow-Up Draft (`Task 2` & `Task 8`):** Mengajukan `POST /worker/tasks/{id}/follow-up-draft` tanpa `DiagnosisVersion` wajib ditolak (`422`), dan bila origin order masih terbuka (`DIAGNOSIS_SUBMITTED`/`CONSENT_APPROVED`) backend otomatis menutup visit (`VISIT_CLOSED`) serta melepas `booking_active_assignments`; saat Customer mengonfirmasi jadwal (`POST /orders/{id}/follow-up-confirm`), order baru `Rp 0` (`diagnosis_fee_idr = 0`, `provider_decision_status = 'ACCEPTED'`) tercipta sekali saja (uji duplikasi `409`). Dipastikan lewat PHPUnit test E2E di `Task 2`.
4. **Deduplikasi Task, Zona Waktu WIB, & Perhitungan KPI Real (`Task 5` & `Task 6`):** Jika backend mengembalikan lebih dari satu `WorkerAssignmentAttempt` untuk `order.id` yang sama, `mapWorkerTask` wajib mendeduplikasi berdasarkan `order.id` dengan prioritas status `ASSIGNED`/`ACCEPTED`; pengelompokan tab `Hari Ini` vs `Terjadwal` memakai zona waktu `Asia/Jakarta` (UTC+7); dan KPI dashboard dihitung murni tanpa angka mock `+ 17`/`- 3`. Dipastikan lewat Dart unit test mapper & controller di `Task 5` & `Task 6`.
5. **Fallback OSRM Offline & GPS Izin Ditolak (`Task 7` & `Task 8`):** Apabila perangkat menolak izin lokasi saat tekan `Check-In Shift`, transaksi ditolak dengan arahan aktivasi GPS tanpa crash; apabila HTTP ke `router.project-osrm.org` gagal/timeout, `ServioRouteMapCard` tetap merender peta OpenStreetMap dengan garis rute lurus (*fallback polyline*) + jarak Haversine + tombol eksternal Google Maps. Dipastikan lewat widget & unit test di `Task 7` & `Task 8`.

---

## Matriks Kelengkapan Crosscheck (`06-DESAIN` → Task Rencana Ini)

| Bagian di Dokumen `06` | Cakupan Teknis | Dikerjakan di |
| :--- | :--- | :--- |
| **3.1** Identity, Profil, Foto Asli, Hapus Foto, Ganti Password, Provider Naungan | `clear_avatar` di `:8001`, `AppUser`, `WorkerTopHeader`/`Shell`/`Profile` `Image.network` + `image_picker` | **Task 1, Task 5, Task 7** |
| **3.2** Flow Order `05B` Lengkap + Card/Detail Card + Upload Foto Nyata (`/worker/media`) | `/worker/media` di `:8007`, `mapWorkerTask` dedup `order.id`, seluruh field & foto keluhan/bukti, `issue_kind` | **Task 2, Task 3, Task 5, Task 6, Task 7** |
| **3.3** Garansi Rework `Rp 0` | Fix security/UUID `:8007`, lengkapi field `source_order`, hapus ketergantungan `/after-sales/business/cases`, status `COMPLETED` -> `done` | **Task 2, Task 5, Task 6, Task 7** |
| **3.4** Chat Realtime (`:8009` + Reverb `:8089`) | Ganti `ChatController.forWorker()` ke remote, `customerId` & `providerOwnerUserId` asli, `image_picker` chat media | **Task 2, Task 6, Task 7** |
| **4.1** Toggle Kesiapan (`Siap Bertugas` ↔ `Istirahat`) + Notif Provider + Block Assign | Kolom `memberships.availability_*`, `/v1/worker/availability`, `NotificationClient` `:8001`, block `422` di `:8007`, Web `/provider/workers` & `/worker/*`, Mobile toggle | **Task 1, Task 2, Task 3, Task 5, Task 6, Task 7** |
| **4.2** Check-In Shift Wajib GPS + Pengaturan Jam Provider + Akumulasi Ketepatan Waktu | Tabel `worker_check_ins`, kolom `organization_profiles`, `/worker/check-in(s)` & `/provider/attendance*`, Web `/provider/workers`, Mobile Dashboard & Profile | **Task 1, Task 3, Task 5, Task 6, Task 7** |
| **4.3** Pelacakan GPS Live + Peta Rute OSM (`flutter_map` + OSRM) | Kolom `service_visits` & `memberships`, `/worker/location`, `/worker/tasks/{id}/location`, `/orders/{id}/tracking`, Radar Web Provider, Customer Web & Mobile Live Tracking | **Task 1, Task 2, Task 3, Task 4, Task 6, Task 7, Task 8** |
| **4.4** Lapor Keterlambatan (Alasan + Durasi Menit) | `POST /worker/tasks/{id}/delay`, event `VISIT_DELAYED`, notif `:8010`, sheet Mobile + banner Customer/Provider | **Task 2, Task 3, Task 5, Task 6, Task 7, Task 8** |
| **4.5** Follow-Up Order Draft `Rp 0` | Aktivasi `FollowupOrderDraft`, `/worker/tasks/{id}/follow-up-draft` (proposal-only), `/orders/{id}/follow-up-confirm`, Web Customer & Mobile Customer/Worker | **Task 2, Task 3, Task 5, Task 6, Task 7, Task 8** |
| **5.1** Frontend-Only (SOP `/worker/guide` & Shortcut Google Maps) | Pertahankan statis SOP (update teks aturan Check-In/Delay) + `url_launcher` Google Maps | **Task 4, Task 7, Task 8** |
| **5.2** Penghapusan 5 Fitur Mobile (K3, Kompetensi, Sparepart `D1–D11`, Proof `/proof`, SOS) | Hapus file/widget/route/state + bersihkan test lama; pastikan absen di Customer | **Task 4** |

---

### Task 1: Backend `identity-service` (`:8001`) — NotificationClient, Reset Avatar, Availability, Check-In Shift GPS & Radar GPS

**Files:**
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Services/NotificationClient.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Models/WorkerCheckIn.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/WorkerOperationalController.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/ProviderAttendanceController.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/database/migrations/2026_12_11_000001_add_worker_operational_and_checkin_columns.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/database/migrations/2026_12_11_000002_create_worker_check_ins_table.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/config/services.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Models/Membership.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Models/OrganizationProfile.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/ProfileOrganizationController.php:290-415`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/WorkerInvitationController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Internal/InternalIdentityController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/routes/api.php`
- Test: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/tests/Feature/WorkerOperationalAndCheckInTest.php`

**Interfaces:**
- Produces (`:8001` APIs):
  - `PATCH /api/v1/profiles/me` menerima `clear_avatar: true` atau `photo_path: ""` untuk mereset `user_profiles.photo_path = null`.
  - `GET /api/v1/worker/availability` & `PATCH /api/v1/worker/availability` (`{ status: 'AVAILABLE'|'UNAVAILABLE' }`) -> mengembalikan `{ status, updated_at, organization_id, organization_name }` & mengirim notifikasi `:8010` (`worker.availability.changed`) ke Owner Provider.
  - `POST /api/v1/worker/check-in` (`{ latitude, longitude, accuracy_m?, location_label?, notes? }`) -> hitung `ON_TIME` vs `LATE` vs `organization_profiles.worker_checkin_time` + `worker_checkin_grace_minutes` (`Asia/Jakarta`), tolak duplikasi hari yang sama (`409 WORKER_ALREADY_CHECKED_IN`), notif Provider via `:8010`.
  - `GET /api/v1/worker/check-ins?month=&year=` -> mengembalikan `{ today_checkin, schedule_rule: { expected_time, grace_minutes, timezone }, summary: { total_days, on_time_count, late_count, punctuality_rate_percent }, items: [...] }`.
  - `GET /api/v1/worker/location` & `POST /api/v1/worker/location` (`{ is_tracking, latitude?, longitude?, accuracy_m?, address? }`) -> update `memberships.last_gps_*`.
  - `GET/PATCH /api/v1/provider/attendance-settings` (`{ worker_checkin_time: 'HH:mm', worker_checkin_grace_minutes: 0..120 }`) untuk role `SERVICE_PROVIDER`/`PROVIDER`.
  - `GET /api/v1/provider/workers/attendance-recap?month=&year=` -> daftar seluruh worker organisasi + akumulasi ketepatan waktu & `today_checkin`.
  - `WorkerInvitationController::listWorkers` menyertakan `availability_status`, `availability_updated_at`, `isOnline`, `is_gps_tracking`, `last_gps_lat`, `last_gps_lng`, `last_gps_address`, `last_gps_updated_at`, `today_checkin`.
  - `GET /internal/v1/users/{id}/access-context` & `GET /internal/v1/organizations/{id}/public-profile` memastikan `:8007` mendapat `availability_status` & `owner_user_id` provider.

- [ ] **Step 1: Write failing PHPUnit tests in `WorkerOperationalAndCheckInTest.php`**

Uji: (a) `PATCH /api/v1/profiles/me` dengan `clear_avatar: true` menghapus `photo_path`; (b) `PATCH /api/v1/worker/availability` ke `UNAVAILABLE` menyimpan DB & memicu `Http::fake` ke `:8010` `worker.availability.changed`; (c) `POST /api/v1/worker/check-in` tanpa `latitude`/`longitude` ditolak `422`, tepat waktu menghasilkan `ON_TIME`, lewat batas menghasilkan `LATE` + `late_minutes > 0`, check-in ke-2 hari yang sama ditolak `409`; (d) `GET/PATCH /api/v1/provider/attendance-settings` & `GET /api/v1/provider/workers/attendance-recap` menolak role non-provider/organisasi lain (`403`) dan mengembalikan akumulasi akurat; (e) `POST /api/v1/worker/location` memperbarui GPS yang terbaca di `GET /api/v1/provider/workers`.

- [ ] **Step 2: Run PHPUnit to verify tests fail**

Run: `cd "d:\website latihan\servio\servio_web_13\backend\services\identity-service" ; php artisan test tests/Feature/WorkerOperationalAndCheckInTest.php`
Expected: FAIL (routes & columns do not exist yet).

- [ ] **Step 3: Add migrations & update models (`Membership`, `OrganizationProfile`, `WorkerCheckIn`)**

Buat migrasi `2026_12_11_000001` (tambah `availability_status`, `availability_updated_at`, `is_gps_tracking`, `last_gps_lat`, `last_gps_lng`, `last_gps_accuracy_m`, `last_gps_address`, `last_gps_updated_at` pada `memberships`; tambah `worker_checkin_time`, `worker_checkin_grace_minutes`, `worker_checkin_timezone` pada `organization_profiles`) dan `2026_12_11_000002` (tabel `worker_check_ins` dengan unique index `(worker_user_id, work_date)`). Update `$fillable`/`$casts` pada `Membership`, `OrganizationProfile`, dan model baru `WorkerCheckIn`.

- [ ] **Step 4: Implement `NotificationClient.php`, avatar reset, `WorkerOperationalController`, `ProviderAttendanceController`, & payload updates**

Salin pola post-commit `NotificationClient` dari `:8007` ke `identity-service` (baca `config('services.notification')`), perbaiki `ProfileOrganizationController::updateMyProfile` agar mendukung `clear_avatar: true` / string kosong `photo_path`, implementasikan `WorkerOperationalController` + `ProviderAttendanceController`, lengkapi `WorkerInvitationController::formatWorkerPayload` dan `InternalIdentityController` (`availability_status`, `owner_user_id`), lalu daftarkan route di `routes/api.php` (termasuk alias `/v1/provider/workers` yang sudah dipakai web bila diperlukan).

- [ ] **Step 5: Run PHPUnit migration & full identity-service test suite**

Run: `cd "d:\website latihan\servio\servio_web_13\backend\services\identity-service" ; php artisan test`
Expected: PASS seluruh test existing + `WorkerOperationalAndCheckInTest` (0 failed).

---

### Task 2: Backend `order-jasa-service` (`:8007`) — Media Upload, Warranty Fix, Assign Guard, Tracking, Delay & Follow-Up Draft `Rp 0`

**Files:**
- Create: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Controllers/WorkerMediaController.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/database/migrations/2026_12_11_000001_add_tracking_and_delay_columns_to_service_visits.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Models/ServiceVisit.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Models/FollowupOrderDraft.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Contracts/IdentityServiceClientInterface.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Infrastructure/Identity/FakeIdentityServiceClient.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Services/ProviderDispatchService.php:40-75`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Services/WorkerLifecycleService.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Controllers/WorkerTaskController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Controllers/CustomerOrderController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Controllers/InternalOrderJasaController.php:120-190`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Resources/WorkerTaskResource.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Resources/CustomerOrderResource.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/routes/api.php`
- Test: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/tests/Feature/WorkerExtendedIntegrationTest.php`

**Interfaces:**
- Produces (`:8007` APIs):
  - `POST /api/v1/order-jasa/worker/media` (multipart `file` jpg/png/webp max 5MB + `purpose?: DIAGNOSIS|BEFORE|AFTER|WARRANTY|ISSUE`) -> simpan di disk `public` folder `worker_media`, kembalikan `{ url: '/storage/worker_media/...', path }`.
  - `GET /api/v1/order-jasa/worker/warranty-jobs` -> hapus `acfdfc27-...`, kembalikan job milik `worker_id = $actor->id` atau `(worker_id IS NULL AND provider_org_id = $actor->organizationId)` dengan tambahan relasi `sourceOrder` (`order_no`, `service_title`, `provider_name`, `customer_name`, `customer_phone`, `address_street`, `city_label`, `complaint_text`, `evidence_photos`); mutasi `accept`/`otw`/`start-work`/`complete` memvalidasi kepemilikan/organisasi.
  - `ProviderDispatchService::assignWorker` -> cek `availability_status` dari `IdentityServiceClient::verifyWorkerEligibility` (dan pastikan `FakeIdentityServiceClient` default mengembalikan `'availability_status' => 'AVAILABLE'` agar test existing lulus); tolak `422` bila worker berstatus `UNAVAILABLE` (*Istirahat*).
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/location` (`{ latitude, longitude, accuracy_m?, eta_minutes?, distance_km? }`) -> update `service_visits.last_worker_lat/lng/eta_minutes/distance_km`.
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/delay` (middleware `idempotency`, `{ delay_minutes: 5..240, reason: string }`) -> update `service_visits.delay_*`, buat `ServiceOrderEvent` (`VISIT_DELAYED`), kirim notif `:8010` ke Customer (`order_jasa.visit.delayed`) & Provider Owner.
  - `GET /api/v1/order-jasa/orders/{id}/tracking` -> otorisasi Customer pemilik / Provider org / Worker assigned. **Privacy rule:** `worker_location` hanya terisi jika `order.status` berada pada `WORKER_ON_THE_WAY` atau `WORKER_ARRIVED`, selain itu wajib `null`. Sertakan `destination` (`lat`, `lng`, `address`), `eta_minutes`, `distance_km`, `delay` (`minutes`, `reason`, `delayed_at`).
  - `POST /api/v1/order-jasa/worker/tasks/{assignment_id}/follow-up-draft` (middleware `idempotency`, `{ notes?, recommended_parts?: string[], recommended_slot?, recommended_date? }`) -> validasi `DiagnosisVersion` wajib sudah ada (`422` jika belum), buat `FollowupOrderDraft` (`status: 'DRAFT'`), jika origin order belum `VISIT_CLOSED` otomatis transisikan via `closeVisit` internal & lepas `booking_active_assignments`, kirim notif `:8010` (`order_jasa.followup.proposed`) ke Customer & Provider.
  - `POST /api/v1/order-jasa/orders/{id}/follow-up-confirm` (middleware `idempotency`, role `CUSTOMER`, `{ scheduled_start_at, scheduled_end_at?, notes? }`) -> kunci `FollowupOrderDraft` (`SELECT FOR UPDATE`), tolak jika bukan `DRAFT` (`409`) atau kedaluwarsa (`422`), buat `ServiceOrder` + `ServiceOrderBooking` + salinan `DiagnosisVersion` dengan `diagnosis_fee_idr = 0`, `diagnosis_fee_exemption_type = 'FOLLOWUP_REUSE'`, `original_order_id = origin_order_id`, `status = 'PAID_WAITING_DISPATCH'`, `provider_decision_status = 'ACCEPTED'`, set `draft.status = 'ACTIVATED'` & `activated_order_id`, notif Provider & Worker.
  - `WorkerTaskResource` & `CustomerOrderResource` menyertakan `provider_owner_user_id`, `follow_up_draft`, `visit.last_worker_lat/lng`, `visit.eta_minutes`, `visit.distance_km`, `visit.delay_minutes`, `visit.delay_reason`, `visit.delayed_at`.

- [ ] **Step 1: Write failing PHPUnit tests in `WorkerExtendedIntegrationTest.php`**

Uji: (a) upload gambar `/worker/media` validasi mime & return `/storage/worker_media/...`; (b) `warrantyJobs` menolak mutasi lintas organisasi (`403`) & tidak bocor UUID dev; (c) `assignWorker` gagal `422` jika worker `UNAVAILABLE`; (d) `/orders/{id}/tracking` menyembunyikan `worker_location` (`null`) saat `WORKER_ACCEPTED` dan menampilkannya saat `WORKER_ON_THE_WAY`; (e) `POST /delay` membuat event `VISIT_DELAYED` & update `eta_minutes`; (f) `follow-up-draft` gagal `422` tanpa diagnosis, berhasil membuat draft + menutup visit asal (`VISIT_CLOSED`), lalu Customer `follow-up-confirm` membuat order baru `Rp 0` (`PAID_WAITING_DISPATCH`, `provider_decision_status = 'ACCEPTED'`) dan panggilan ke-2 mengembalikan `409`.

- [ ] **Step 2: Run PHPUnit to verify tests fail**

Run: `cd "d:\website latihan\servio\servio_web_13\backend\services\order-jasa-service" ; php artisan test tests/Feature/WorkerExtendedIntegrationTest.php`
Expected: FAIL.

- [ ] **Step 3: Add `service_visits` tracking/delay migration & update `ServiceVisit`, `FollowupOrderDraft`**

Tambahkan 8 kolom lokasi/ETA/delay ke `service_visits` dan kelola pengisian atribut pada `FollowupOrderDraft` via `forceFill`/`forceCreate` yang aman di service layer (menjaga mass-assignment protection di model).

- [ ] **Step 4: Implement `WorkerMediaController`, Warranty Security Fix, `UNAVAILABLE` Dispatch Check, Tracking, Delay, & Follow-Up Flow**

Implementasikan controller, resource enrichment (`WorkerTaskResource` & `CustomerOrderResource`), serta routes baru di `order-jasa-service/routes/api.php` (pastikan route `POST /worker/media` di atas memiliki middleware `order_jasa.auth` & role Worker, serta mutasi memakai `order_jasa.idempotency`). Pastikan `storage:link` tersedia / path public disk terbaca di route HTTP lokal `:8007`.

- [ ] **Step 5: Run full `order-jasa-service` PHPUnit test suite**

Run: `cd "d:\website latihan\servio\servio_web_13\backend\services\order-jasa-service" ; php artisan test`
Expected: PASS seluruh test existing + `WorkerExtendedIntegrationTest` (0 failed).

---

### Task 3: Website (`servio_web_13`) — Proxy Rewrite, API Fixes, Provider Attendance & GPS Radar, Customer Live Tracking & Follow-Up Confirm

**Files:**
- Modify: `d:/website latihan/servio/servio_web_13/next.config.ts`
- Modify: `d:/website latihan/servio/servio_web_13/src/lib/servioApi.ts`
- Modify: `d:/website latihan/servio/servio_web_13/src/lib/orderJasaApi.ts`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/order-jasa/adapters/HttpOrderJasaRepository.ts:231-265,410-425`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/order-jasa/adapters/orderJasaMapper.ts`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/order-jasa/components/provider/ProviderAssignWorkerModal.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/app/(business)/provider/workers/page.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/app/(business)/worker/profile/page.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/app/(business)/worker/dashboard/page.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/tracking/useTracking.ts`
- Modify: `d:/website latihan/servio/servio_web_13/src/app/(customer)/tracking/service/[orderId]/page.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/order-jasa/components/common/FollowUpOrderDraftModal.tsx`
- Modify: `d:/website latihan/servio/servio_web_13/src/features/order-jasa/components/common/ServiceOrderDetailLayout.tsx`

**Interfaces:**
- Consumes: Semua endpoint baru & perbaikan dari `Task 1` (`:8001`) dan `Task 2` (`:8007`).
- Produces:
  - Next rewrite `/storage/worker_media/:path*` -> `http://127.0.0.1:8007/storage/worker_media/:path*`.
  - `servioApi.ts` `isIdentityRoute` mencocokkan `/worker/` & `/provider/attendance`; `workerApi` & `providerAttendanceApi` memanggil API live `:8001`.
  - `orderJasaApi.ts` menyediakan `getOrderTracking(orderId)`, `proposeFollowUpDraft(assignmentId, payload)`, `confirmFollowUpOrder(orderId, payload)`, `reportWorkerDelay(assignmentId, payload)`; `HttpOrderJasaRepository.reportPaymentIssue` mengirim `issue_kind` (bukan `issue_type`), dan `createFollowUpOrder` memanggil `confirmFollowUpOrder` nyata.
  - `/provider/workers`: badge `Siap Bertugas` / `Istirahat`, tombol **"Atur Jam Check-In"** (`PATCH /provider/attendance-settings`), tab **"Kehadiran & Ketepatan Waktu"** (tabel akumulasi `ON_TIME`/`LATE`/`%` + log GPS harian), dan **"Radar Lokasi Teknisi"** menampilkan posisi teknisi dengan link/peta OSM (`https://www.openstreetmap.org` / embed Leaflet/iframe OSM).
  - `ProviderAssignWorkerModal`: menonaktifkan teknisi berstatus `Istirahat` (`UNAVAILABLE`) dengan label jelas.
  - `/tracking/service/[orderId]` & `/orders/[orderId]` Customer: menampilkan posisi GPS live (jika `OTW`/`ARRIVED`), peta OSM, banner keterlambatan (`delay_reason` + `delay_minutes`), dan aktivasi `FollowUpOrderDraftModal` ke `confirmFollowUpOrder`.

- [ ] **Step 1: Update `next.config.ts`, `servioApi.ts`, `orderJasaApi.ts`, `HttpOrderJasaRepository.ts`, & `orderJasaMapper.ts`**

Tambahkan rewrite `/storage/worker_media/:path*` di `next.config.ts`, perbaiki `isIdentityRoute` + endpoint di `servioApi.ts` & `orderJasaApi.ts`, perbaiki `issue_kind` dan `createFollowUpOrder` di `HttpOrderJasaRepository.ts`, serta map `follow_up_draft` & `visit.delay_*` di `orderJasaMapper.ts`.

- [ ] **Step 2: Integrate Provider Web (`/provider/workers` & `ProviderAssignWorkerModal`) and Worker Web (`/worker/profile`)**

Tambahkan UI pengaturan jam check-in, tab akumulasi ketepatan waktu, radar lokasi GPS teknisi, badge `Siap Bertugas` vs `Istirahat`, dan disable opsi teknisi `Istirahat` di `ProviderAssignWorkerModal`. Pastikan toggle kesiapan di `/worker/profile` & `/worker/dashboard` membaca/menyimpan API `:8001` nyata.

- [ ] **Step 3: Integrate Customer Web (`/tracking/service/[orderId]`, `FollowUpOrderDraftModal`, & `ServiceOrderDetailLayout`)**

Hubungkan `useTracking.ts` ke `GET /order-jasa/orders/{id}/tracking` (ganti SVG statis di halaman tracking dengan tampilan posisi OSM + ETA + banner delay), sambungkan `FollowUpOrderDraftModal` ke `confirmFollowUpOrder`, dan pastikan `ServiceOrderDetailLayout` menampilkan timeline `VISIT_DELAYED` serta gambar `completion_evidence` bila berupa URL media.

- [ ] **Step 4: Verify Web TypeScript & Production Build**

Run: `cd "d:\website latihan\servio\servio_web_13" ; npx tsc --noEmit ; npm run build`
Expected: Exit code `0` tanpa error type atau build error.

---

### Task 4: Mobile Foundation (`servio_mobile`) — Dependencies, Android Permissions & Cleanup 5 Fitur yang Dihapus

**Files:**
- Modify: `d:/website latihan/servio/servio_mobile/pubspec.yaml`
- Modify: `d:/website latihan/servio/servio_mobile/android/app/src/main/AndroidManifest.xml`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/router/route_names.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/router/app_router.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/models/worker_portal_models.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_dashboard_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_profile_hub_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_status_hero_panel.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_k3_checklist_tab.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/data/mock/mock_worker_portal.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_guide_screen.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_materials_screen.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_proof_readings_screen.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/controllers/worker_sparepart_station_store.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_sparepart_station_tabs.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_competency_tree_card.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/models/worker_sparepart_models.dart`
- Modify/Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/*_test.dart`

**Interfaces:**
- Produces:
  - `pubspec.yaml` menyertakan `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `url_launcher`.
  - `AndroidManifest.xml` menyertakan `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `CAMERA`, serta `<queries>` untuk skema `https`, `tel`, `geo`.
  - 5 fitur yang disepakati (**Checklist K3 6-item**, **Kompetensi Layanan**, **Sparepart Station `D1–D11`**, **Proof Readings `/proof`**, dan **Darurat SOS**) terhapus tuntas dari code & routes (`/materials` & `/proof` tidak lagi dapat dibuka).
  - `/worker/guide` (`WorkerGuideScreen`) tetap frontend-only dengan teks SOP diperbarui singkat mengenai Check-In Shift GPS & Lapor Keterlambatan.

- [ ] **Step 1: Audit grep & update affected existing worker tests before deletion**

Jalankan pencarian simbol `WorkerK3ChecklistItem`, `WorkerCompetencyTreeCard`, `WorkerMaterialsScreen`, `WorkerProofReadingsScreen`, `triggerEmergencySos`, `WorkerSparepartStationStore` di seluruh `lib/` dan `test/` agar tidak ada referensi yatim yang merusak kompilasi, lalu perbarui test lama (`worker_forms_materials_proof_parity_test.dart`, `worker_job_detail_legacy_parity_test.dart`, `worker_profile_guide_subpages_test.dart`, `worker_portal_models_routes_test.dart`).

- [ ] **Step 2: Add dependencies to `pubspec.yaml` and permissions to `AndroidManifest.xml`**

Tambahkan paket `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `url_launcher` dan jalankan `flutter pub get`. Tambahkan permission lokasi, foreground location, kamera, & `<queries>` pada `AndroidManifest.xml`.

- [ ] **Step 3: Delete removed feature files & clean references in controller, screens, router, & mock**

Hapus 6 file fitur terbuang, bersihkan method/state terkait dari `WorkerPortalController`, `WorkerPortalModels`, `WorkerStatusHeroPanel`, `WorkerK3ChecklistTab` (ubah nama/fokus hanya menjadi tab Performa & 14 Tahap SOP), `WorkerDashboardScreen`, `WorkerProfileHubScreen`, `AppRouter`, `RouteNames`, dan `MockWorkerPortal`. Perbarui teks statis di `WorkerGuideScreen`. Pastikan tidak ada kode Customer yang menampilkan kompetensi worker.

- [ ] **Step 4: Run `flutter analyze` & existing test suite**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter analyze ; flutter test`
Expected: 0 analyzer errors, seluruh test lulus.

---

### Task 5: Mobile Models, Mappers & Services (`servio_mobile`) — `WorkerIdentityApiService`, `OrderJasaApiService` Worker Methods, Mappers Lengkap & `AppUser`

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/models/worker_operational_models.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/services/worker_identity_api_service.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/models/app_user.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/services/auth_api_service.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/models/service_order_models.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/services/order_jasa_api_service.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/services/order_jasa_json_mappers.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/models/worker_portal_models.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_api_and_mapper_test.dart`

**Interfaces:**
- Produces:
  - `AppUser.fromBackendJson`: mem-parsing `activeOrganization['id']`, `activeOrganization['name']` -> `organizationId` / `organizationName`, `employee_id` -> `employeeId`, `photo_url` -> `avatarUrl`.
  - `AuthApiService.updateProfile(..., bool clearAvatar = false)`: mendukung pengiriman `clear_avatar: true` ke `PATCH /profiles/me`.
  - `WorkerIdentityApiService` (`:8001`):
    - `Future<WorkerAvailabilitySnapshot> fetchAvailability()`
    - `Future<WorkerAvailabilitySnapshot> updateAvailability({required bool isAvailable})`
    - `Future<WorkerCheckInOverview> fetchCheckIns({int? month, int? year})`
    - `Future<WorkerCheckInRecord> submitCheckIn({required double latitude, required double longitude, int? accuracyMeters, String? locationLabel, String? notes})`
    - `Future<WorkerGpsTelemetryState> updateLocation({required bool isTracking, double? latitude, double? longitude, int? accuracyMeters, String? address})`
  - `OrderJasaApiService` (`:8007`) metode Worker & Tracking/Follow-Up:
    - `Future<List<ServiceOrderModel>> fetchWorkerTasks({String? status, int perPage = 50})`
    - `Future<ServiceOrderModel> fetchWorkerTaskDetail(String assignmentIdOrOrderId)`
    - `Future<String> uploadWorkerMedia({List<int>? fileBytes, String? filePath, required String fileName, String? purpose})`
    - `Future<ServiceOrderModel> respondWorkerTask({required String assignmentId, required String decision, String? reason, String? notes})`
    - `Future<ServiceOrderModel> advanceWorkerVisit({required String assignmentId, required String action})`
    - `Future<ServiceOrderModel> submitWorkerDiagnosis({required String assignmentId, required Map<String, dynamic> payload})`
    - `Future<ServiceOrderModel> recordInPersonConsent({required String orderId, required String decision})`
    - `Future<ServiceOrderModel> finishWorkerExecution({required String assignmentId, required Map<String, dynamic> payload})`
    - `Future<ServiceOrderModel> closeWorkerVisit({required String assignmentId, required String reason})`
    - `Future<void> raiseWorkerIssue({required String assignmentId, required String issueKind, required String description, List<String> evidenceRefs = const []})`
    - `Future<void> updateWorkerTaskLocation({required String assignmentId, required double latitude, required double longitude, int? accuracyMeters, int? etaMinutes, double? distanceKm})`
    - `Future<ServiceOrderModel> reportWorkerDelay({required String assignmentId, required int delayMinutes, required String reason})`
    - `Future<ServiceOrderModel> proposeFollowUpDraft({required String assignmentId, required Map<String, dynamic> payload})`
    - `Future<List<WorkerWarrantyReworkModel>> fetchWarrantyJobs()`
    - `Future<WorkerWarrantyReworkModel> warrantyAction({required String jobId, required String action, String? completionEvidence, String? notes})`
    - `Future<ServiceOrderTrackingSnapshot> fetchOrderTracking(String orderId)`
    - `Future<ServiceOrderModel> confirmFollowUpDraft({required String orderId, required String scheduledStartAt, String? scheduledEndAt, String? notes})`
  - `order_jasa_json_mappers.dart`: fungsi `deduplicateAndMapWorkerTasks(List<Map<String, dynamic>> raw)` & `mapWorkerTask(Map<String, dynamic>)` + `mapWarrantyRework(Map<String, dynamic>)` yang memetakan seluruh field card & detail card (`customerId`, `customerName`, `customerPhone`, `providerOwnerUserId`, `attachmentNames`, `symptoms`, `brand`, `scheduleIsoDate`, `followUpDraft`, `delayMinutes`, `delayReason`, `latitude`, `longitude`, dst.).

- [ ] **Step 1: Write failing unit tests in `worker_api_and_mapper_test.dart`**

Uji dengan `MockClient` & JSON fixture persis struktur `WorkerTaskResource`: (a) deduplikasi 2 `WorkerAssignmentAttempt` untuk `order.id` yang sama memilih attempt `ASSIGNED`/`ACCEPTED`; (b) seluruh field (`customerId`, `customerPhone`, `customer_media_refs`, `symptoms`, `brand`, `scheduleIsoDate`, `providerOwnerUserId`, `follow_up_draft`, `visit.delay_*`) ter-map utuh; (c) `mapWarrantyRework` mengubah `COMPLETED` -> `WorkerReworkStatus.done` dan mengisi field `source_order`; (d) `raiseWorkerIssue` mengirim key `issue_kind` (bukan `issue_type`) dan `Idempotency-Key`; (e) `WorkerIdentityApiService` mengirim/mem-parse `/worker/availability`, `/worker/check-in`, `/worker/check-ins`, dan `/worker/location`.

- [ ] **Step 2: Run tests to verify failure**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter test test/features/worker_portal/worker_api_and_mapper_test.dart`
Expected: FAIL.

- [ ] **Step 3: Create `worker_operational_models.dart`, `worker_identity_api_service.dart`, and extend `AppUser`, `AuthApiService`, `ServiceOrderModel`, `OrderJasaApiService`, `order_jasa_json_mappers.dart`**

Implementasikan model dan mapper lengkap dengan penanganan null/format yang defensif. Pastikan semua file baru tetap ringkas (`< 450` baris).

- [ ] **Step 4: Run tests to verify pass**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter test test/features/worker_portal/worker_api_and_mapper_test.dart`
Expected: PASS.

---

### Task 6: Mobile Controllers & Realtime Wiring (`servio_mobile`) — Live `WorkerPortalController`, `WorkerLocationSyncHelper`, Live `workerChatController`, & `AppControllerRegistry`

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/services/worker_location_sync_helper.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/controllers/worker_order_transitions.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/controllers/worker_notification_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/state/app_controller_registry.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/state/app_session_controller.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_portal_controller_test.dart`

**Interfaces:**
- Consumes: `WorkerIdentityApiService` & `OrderJasaApiService` (`Task 5`), `ChatController` (`:8009` + `:8089`).
- Produces:
  - `WorkerPortalController({List<ServiceOrderModel>? initialOrders, OrderJasaApiService? orderJasaApi, WorkerIdentityApiService? workerIdentityApi, bool Function()? canUseRemote, WorkerLocationSyncHelper? locationHelper})` — tetap backward-compatible untuk test offline bila parameter baru null / `canUseRemote: false`.
  - Metode async live pada `WorkerPortalController`: `syncRemote()`, `toggleAvailability()`, `submitDailyCheckIn()`, `loadCheckInRecap({int? month, int? year})`, `toggleGpsTracking()`, `uploadMedia()`, `respondAssignment()`, `triggerVisitAction()`, `submitDiagnosis()`, `recordInPersonConsent()`, `finishExecution()`, `closeVisit()`, `submitPaymentIssue()`, `submitTripDelay()`, `proposeFollowUpDraft()`, `acceptWarrantyRework()`, `otwWarrantyRework()`, `startWarrantyRework()`, `completeWarrantyRework()`.
  - KPI real (`completedMonthCount`, `fullRepairCompletedCount`, `diagnosisOnlyCompletedCount`) dihitung murni dari `_orders` (nol mock `+ 17`/`- 3`).
  - `WorkerLocationSyncHelper`: membaca posisi `geolocator` (`LocationPermission` check; memicu `AndroidSettings(foregroundNotificationConfig: ...)` ketika `isOtwActive == true`) dan menembak `:8001/worker/location` + `:8007/worker/tasks/{id}/location`.
  - `AppControllerRegistry`: mengganti `ChatController.forWorker()` menjadi instance `ChatController` terhubung ke `:8009` + Reverb `:8089`, menginjeksikan `orderJasaService` + `workerIdentityService` ke `workerPortalController`, menyinkronkan `workerPortalController.syncRemote()` + `workerChatController.syncInboxRemote()` + `workerNotifController.syncRemote()` saat Worker login di `refreshLiveSessionSync()`, dan mereset semua state worker saat `resetForLogout()`.

- [ ] **Step 1: Write failing unit tests in `worker_portal_controller_test.dart`**

Uji: (a) mode live (`canUseRemote: true` dengan fake API services) `syncRemote()` memuat tugas real, availability, check-in recap, dan rework; (b) KPI dashboard tidak mengandung offset `+ 17`/`- 3` (ketika order selesai = 2, `completedMonthCount == 2`); (c) `submitDailyCheckIn()` gagal rapi dan mengembalikan pesan instruksi bila GPS permission ditolak tanpa memanggil endpoint; (d) `toggleAvailability()` memanggil `PATCH /worker/availability` dan memperbarui state `isAvailable`; (e) transisi `05B`, `submitTripDelay()`, dan `proposeFollowUpDraft()` memanggil endpoint remote lalu me-refresh state order.

- [ ] **Step 2: Run unit test to verify failure**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter test test/features/worker_portal/worker_portal_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `WorkerLocationSyncHelper`, refactor `WorkerPortalController` + KPI & `WorkerOrderTransitions`, update `WorkerNotificationController` & `AppControllerRegistry`**

Sambungkan semua aksi di `WorkerPortalController` ke API bila `canUseRemote()` bernilai `true` (dengan error handling ramah pengguna + `isBusy`/`errorMessage` state), perbaiki mapping routing notifikasi di `WorkerNotificationController` untuk tipe `visit.delayed`, `followup.proposed`, `worker.availability`, `worker.checkin`, serta hubungkan penuh di `AppControllerRegistry`.

- [ ] **Step 4: Run controller tests & `flutter analyze`**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter analyze ; flutter test test/features/worker_portal/worker_portal_controller_test.dart`
Expected: PASS.

---

### Task 7: Mobile UI Integration — Worker Shell, Dashboard, Check-In Shift GPS, Profile + Foto + Password, Cards, Detail, `image_picker`, Delay, Follow-Up Proposal & Chat

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_report_delay_sheet.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_checkin_attendance_card.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/shared/layouts/worker_shell_scaffold.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/shared/widgets/worker_top_header.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_dashboard_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_jobs_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_job_detail_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_profile_hub_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_active_job_hero.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_service_order_card.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_warranty_rework_card.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_job_detail_cards.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_diagnosis_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_finish_work_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_follow_up_draft_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/complete_warranty_rework_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/screens/worker_notifications_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/chat/widgets/camera_capture_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/chat/screens/chat_room_screen.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_dashboard_notifications_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_jobs_screen_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_job_detail_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/worker_portal/worker_chat_profile_guide_parity_test.dart`

**Interfaces:**
- Consumes: `WorkerPortalController` & `workerChatController` (`Task 6`), `ServioRouteMapCard` (`Task 8` atau interface callback).
- Produces:
  - Header/Drawer menampilkan **foto profil nyata** (`Image.network` + fallback inisial), **Nama Provider Naungan** (`session.currentUser?.organizationName`), badge jumlah tugas masuk & unread chat live, dan toggle **`Siap Bertugas` ↔ `Istirahat`** terhubung live.
  - `WorkerDashboardScreen` & `WorkerCheckinAttendanceCard`: banner pengingat non-blocking bila belum check-in hari ini, tombol `Check-In Shift (Wajib GPS)`, tampilan jam wajib Provider, status hari ini + lokasi, serta ringkasan/riwayat ketepatan waktu bulanan (`ON_TIME` vs `LATE`).
  - `WorkerJobsScreen`, `WorkerJobDetailScreen`, `WorkerServiceOrderCard`, `WorkerWarrantyReworkCard`, `WorkerJobDetailCards`: render seluruh data card/detail (`Image.network` untuk foto keluhan/diagnosis/before-after, `tel:`/`https://wa.me/`, tombol **"Laporkan Keterlambatan"** membuka `WorkerReportDelaySheet`), tombol chat menggunakan `order.customerId` & `order.providerOwnerUserId` (`initiateConversation`).
  - `WorkerDiagnosisSheet`, `WorkerFinishWorkSheet`, `CompleteWarrantyReworkSheet`, `CameraCaptureSheet`: memakai `image_picker` (kamera/galeri nyata) dan mengunggah via `/worker/media` atau `/chat/upload-media` (pertahankan fallback test/override agar widget test offline tetap mudah dijalankan).
  - `WorkerFollowUpDraftSheet`: diubah menjadi **proposal-only** (catatan + daftar sparepart yang dibutuhkan + opsi slot rekomendasi + tombol `"Chat Pelanggan"`).
  - `WorkerProfileHubScreen`: upload & hapus foto profil (`image_picker` + `clear_avatar`), Ganti Password nyata ke `:8001`, info Provider Naungan, Toggle Kesiapan, Toggle GPS Tracking + koordinat, dan ringkasan Check-In Shift.

- [ ] **Step 1: Update & write widget tests for Check-In card, Provider naungan header, `WorkerReportDelaySheet`, proposal-only Follow-Up, real chat partner ID, and profile photo actions**

Tambahkan skenario widget test pada test worker portal yang sudah ada sehingga setiap tampilan & sheet baru teruji secara otomatis.

- [ ] **Step 2: Implement Header/Drawer (`WorkerShellScaffold`, `WorkerTopHeader`), `WorkerCheckinAttendanceCard`, & `WorkerDashboardScreen`**

Perbarui tampilan memakai token `context.servioColors` & `context.servioText` (ingat `< 1000` baris per file).

- [ ] **Step 3: Implement `WorkerReportDelaySheet`, update Cards/Detail (`WorkerServiceOrderCard`, `WorkerJobDetailCards`, `WorkerJobDetailScreen`), `image_picker` sheets, `WorkerFollowUpDraftSheet`, `WorkerProfileHubScreen`, & Chat media**

Hubungkan seluruh interaksi button/modal di job list, job detail, profile hub, dan chat ke controller live (`async` loading indicator + `FloatingToast` feedback).

- [ ] **Step 4: Run worker widget tests & `flutter analyze`**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter analyze ; flutter test test/features/worker_portal/`
Expected: PASS.

---

### Task 8: Mobile Interactive OSM Maps (`flutter_map` + OSRM) & Cross-Role Customer Screens (`LiveServiceTrackingScreen` & `FollowUpBookingSheet`) + Final Verification

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/shared/services/osrm_route_service.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/shared/widgets/servio_route_map_card.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/worker_portal/widgets/worker_job_detail_cards.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/screens/live_service_tracking_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/screens/service_order_detail_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/widgets/follow_up_booking_sheet.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/widgets/tracking_status_sections.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/controllers/service_order_controller.dart`
- Delete: `d:/website latihan/servio/servio_mobile/lib/features/service_orders/widgets/simulated_route_map_card.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/shared/widgets/servio_route_map_card_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/service_orders/tracking_and_cycle_screens_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/service_orders/tracking_orders_parity_test.dart`

**Interfaces:**
- Consumes: `OrderJasaApiService.fetchOrderTracking`, `OrderJasaApiService.confirmFollowUpDraft` (`Task 5`), `WorkerLocationSyncHelper` (`Task 6`).
- Produces:
  - `OsrmRouteService.fetchRoute({required LatLng origin, required LatLng destination, http.Client? client})` -> mengembalikan `OsrmRouteResult(points, distanceKm, durationMinutes, isFallbackStraightLine)` dengan fallback otomatis garis lurus + Haversine jika OSRM offline/error.
  - `ServioRouteMapCard` (`FlutterMap` + `TileLayer` OSM + `PolylineLayer` + `MarkerLayer` pin teknisi & pin pelanggan + estimasi km/ETA + tombol `"Buka Navigasi Google Maps"` via `url_launcher`).
  - `LiveServiceTrackingScreen` (Customer): polling setiap 15 detik ke `/order-jasa/orders/{id}/tracking`, merender `ServioRouteMapCard`, banner keterlambatan (*"Teknisi terlambat +X menit — Alasan: ..."*), dan jarak/ETA aktual.
  - `ServiceOrderDetailScreen` & `FollowUpBookingSheet` (Customer): menampilkan banner tawaran Follow-Up `Rp 0` dari `order.followUpDraft`, tombol Chat, pemilihan tanggal/jam yang menembak `POST /orders/{id}/follow-up-confirm`, lalu membuka detail order baru `Rp 0`; plus banner delay & timeline `VISIT_DELAYED`.

- [ ] **Step 1: Write failing tests for `OsrmRouteService` (straight-line fallback), `ServioRouteMapCard`, Customer `LiveServiceTrackingScreen` delay banner, & `FollowUpBookingSheet` confirm**

Pastikan test `ServioRouteMapCard` & `OsrmRouteService` berjalan deterministik menggunakan `MockClient` (tanpa memanggil internet sungguhan saat `flutter test`).

- [ ] **Step 2: Run tests to verify failure**

Run: `cd "d:\website latihan\servio\servio_mobile" ; flutter test test/shared/widgets/servio_route_map_card_test.dart test/features/service_orders/tracking_and_cycle_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `OsrmRouteService`, `ServioRouteMapCard`, replace `SimulatedRouteMapCard`, update Customer `LiveServiceTrackingScreen`, `ServiceOrderDetailScreen`, & `FollowUpBookingSheet`**

Hapus `SimulatedRouteMapCard` setelah semua rujukan di Worker (`WorkerCustomerLocationCard`) & Customer (`LiveServiceTrackingScreen`) diganti `ServioRouteMapCard`.

- [ ] **Step 4: Full Cross-Stack Verification Gate**

Jalankan seluruh verifikasi lintas proyek setelah edit terakhir:
1. `cd "d:\website latihan\servio\servio_web_13\backend\services\identity-service" ; php artisan test`
2. `cd "d:\website latihan\servio\servio_web_13\backend\services\order-jasa-service" ; php artisan test`
3. `cd "d:\website latihan\servio\servio_web_13" ; npx tsc --noEmit ; npm run build`
4. `cd "d:\website latihan\servio\servio_mobile" ; flutter analyze ; flutter test`
5. Pastikan setiap file `.dart` tetap `< 1000` baris (`Measure-Object -Line`), tidak ada data mock aktif di path live Worker, dan cek checklist di `06-DESAIN-INTEGRASI-WORKER-MOBILE-BACKEND-WEB.md`.
Expected: Seluruh unit/feature/widget test, static analyzer, & build lulus dengan **0 error / 0 failure**.
