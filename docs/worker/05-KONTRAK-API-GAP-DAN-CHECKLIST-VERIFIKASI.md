# 05 — Kontrak API Backend, Temuan Gap & Checklist Verifikasi Worker

Dokumen ini merangkum kontrak validasi eksak di backend `order-jasa-service`, `identity-service`, dan `after-sales-service`, daftar *gap* / ketidaksesuaian yang ditemukan di `servio_web_13`, pemetaan Live API vs Mock, serta checklist verifikasi akhir.

---

## 1. Kontrak Eksak Backend `order-jasa-service` untuk Worker (`:8007`)

Middleware: `order_jasa.auth` + `order_jasa.role:WORKER,TECHNICIAN,WORKER_TECHNICIAN,ADMIN_OPERATIONS,ADMIN` (mutasi menggunakan middleware `idempotency`).

| Method & Endpoint | Validasi & Guard Backend | Efek Transisi Status |
| :--- | :--- | :--- |
| `GET /v1/order-jasa/worker/tasks` | Filter `worker_id = $actor->id`, `status` opsional, `per_page` `1..50` | Mengembalikan daftar `WorkerTaskResource` |
| `GET /v1/order-jasa/worker/tasks/{id}` | Cocokkan `id` atau `order_id` milik worker (`404 ORDER_JASA_TASK_NOT_FOUND`) | Detail tugas worker |
| `GET /v1/order-jasa/orders/{id}` | Mengizinkan `WORKER` jika cocok dengan `activeAssignment.attempt.worker_id` | Detail lengkap `ServiceOrder` (dipakai `/worker/jobs/[jobId]`) |
| `POST /v1/order-jasa/worker/tasks/{id}/respond` | `decision: required\|in:ACCEPT,REJECT`, `reason`, `notes`. Guard: attempt harus `ASSIGNED` (`422`) | `ACCEPT` → `WORKER_ACCEPTED`; `REJECT` → hapus assignment aktif, order kembali ke `PAID_WAITING_DISPATCH` |
| `POST /v1/order-jasa/worker/tasks/{id}/visit` | `action: required\|in:OTW,ARRIVED,START_DIAGNOSIS,START_EXECUTION`. `START_EXECUTION` wajib status di `['PRICE_APPROVED','CONSENT_APPROVED','DIAGNOSIS_APPROVED']` | `WORKER_ON_THE_WAY` → `WORKER_ARRIVED` → `DIAGNOSIS_IN_PROGRESS` → `EXECUTION_IN_PROGRESS` |
| `POST /v1/order-jasa/worker/tasks/{id}/diagnosis` | `findings: required\|string`, `work_items`, `part_items`, `diagnosis_photos`. Hanya part `PROVIDER`/`PROVIDER_SUPPLIED` yang masuk tagihan servis (`CUSTOMER_SUPPLIED`/`SERVIO_MERCHANT` harga Rp0 di `ServicePartItem`) | `version_no++`, `remote_response_due_at = +30m`, status `DIAGNOSIS_SUBMITTED` |
| `POST /v1/order-jasa/orders/{id}/consent` | `method: WORKER_RECORDED_IN_PERSON`, `decision: APPROVED\|REJECTED`, `statement_acknowledged: true`, `customer_present_reported: true`. Guard: `order.status === 'DIAGNOSIS_SUBMITTED'` | `APPROVED` → langsung `EXECUTION_IN_PROGRESS`; `REJECTED` → `CANCELLED` |
| `POST /v1/order-jasa/worker/tasks/{id}/execution/finish` | `summary: required`, `test_result: required`, `evidence: required\|array\|min:2` (wajib ada min 1 `BEFORE` & 1 `AFTER`). Guard: `order.status === 'EXECUTION_IN_PROGRESS'` | `execution.status = WORKER_FINISHED`, generate invoice pelunasan (`ExecutionBillingService`), status `WORKER_FINISHED` |
| `POST /v1/order-jasa/worker/tasks/{id}/visit/close` | `reason: nullable`. Guard: pembayaran harus `PAID`/`NOT_REQUIRED` (atau ada `OperationalIssue` berstatus `OPEN`) & `execution.status === 'WORKER_FINISHED'` | `visit.status = CLOSED`, `order.status = VISIT_CLOSED` |
| `POST /v1/order-jasa/worker/tasks/{id}/issues` | `issue_kind: required\|string`, `description: required\|min:5`, `evidence_refs: nullable\|array` | Membuat `OperationalIssue` berstatus `OPEN` |
| `GET /v1/order-jasa/worker/warranty-jobs` | Query `ServiceWarrantyJob` milik `$actor->id` (atau fallback dev ID) | Daftar pekerjaan garansi rework |
| `POST /v1/order-jasa/worker/warranty-jobs/{id}/accept\|otw\|start-work` | State rework | Update status (`ACCEPTED` → `OTW` → `IN_PROGRESS`) + callback S2S ke `after-sales-service` (`:8008`) |
| `POST /v1/order-jasa/worker/warranty-jobs/{id}/complete` | `completion_evidence: required\|string`, `notes: nullable` | `status = COMPLETED`, `completed_at`, callback S2S ke `after-sales-service` (`:8008`) |

---

## 2. Daftar Ketidaksesuaian, Bug & Gap pada `servio_web_13` (Penting untuk Mobile)

1. **Contract Mismatch `raiseWorkerIssue` (`orderJasaApi.ts` vs `WorkerTaskController::raiseIssue`):**
   - Frontend `orderJasaApi.raiseWorkerIssue` mengirim key `{ issue_type, description, photo_refs }`, sedangkan backend `WorkerTaskController::raiseIssue` memvalidasi **`issue_kind` (`required`)** dan `evidence_refs`. Di mobile Flutter, **gunakan `issue_kind` dan `evidence_refs`** agar tidak terkena error validasi `422`.
   - Selain itu, pada `ServiceOrderDetailLayout.tsx`, fungsi ini dipicu lewat `window.prompt(...)` standar browser.
2. **Endpoint `/worker/availability` & `/worker/schedule` Belum Ada di Backend:**
   - `/worker/profile` memanggil `GET/PATCH /api/v1/worker/availability`, namun route tersebut tidak terdaftar di `identity-service/routes/api.php` (sehingga menghasilkan 404).
   - Sementara toggle readiness `"Siap Bertugas"` ↔ `"Sedang Istirahat"` di `/worker/dashboard` hanya disimpan ke `localStorage` (`servio_worker_readiness`).
3. **Pelacakan GPS (Telemetry) Worker Belum Terhubung ke Backend:**
   - Tombol `"Aktifkan Pelacakan"` di `/worker/profile` hanya menyimpan sesi ke in-memory `DomainRepository` (Mock), tidak memanggil endpoint backend `trackingApi.createSession()`.
4. **Pemanggilan Endpoint After-Sales di `/worker/jobs`:**
   - `afterSalesApi.ts` tidak memiliki namespace `worker`; halaman `/worker/jobs` memanggil `useAfterSales()` yang menggunakan `afterSalesApi.business.getCases()` (`/after-sales/business/cases`) dan `merchantCompleteCase`, yang secara role backend dibatasi untuk `MERCHANT/PROVIDER` bukan `WORKER`. Sumber data garansi rework resmi untuk Worker adalah **`GET /v1/order-jasa/worker/warranty-jobs`**.
5. **Validasi Bukti Foto `finishExecution` (`WorkerFinishFormModal` vs Backend):**
   - Backend mewajibkan minimal 2 evidence (`>= 1 BEFORE` dan `>= 1 AFTER`). `HttpOrderJasaRepository.finishExecution` di web menambal dengan URL placeholder jika user tidak mengunggah foto after/before; di mobile Flutter sebaiknya **mewajibkan minimal 1 foto Before & 1 foto After** langsung di UI.
6. **Bug Kecil pada Fallback Mock Login & Error Boundary:**
   - `resolveUserByEmail` di `servioApi.ts` mengecek kata `"worker"` bukan `"teknisi"`, sehingga jika backend mati, `ahmad.teknisi@servio.id` jatuh ke `CUSTOMER`.
   - `src/app/(business)/error.tsx` memiliki tombol fallback statis ke `/provider/dashboard` meskipun error terjadi di `/worker/*`.
   - `Navbar.tsx` memiliki menu `Pengaturan` (`/settings`) yang halamannya tidak ada.
   - `ProfileOrganizationController::updateMyProfile` di backend mengabaikan `photo_path: ""`, sehingga tombol `"Hapus Foto"` di `/worker/profile` hanya menghapus dari `localStorage`.
   - `UniversalChatView.tsx` di `/worker/chat` memiliki 4 tab filter inbox (`ALL | ORDER | CATALOG | WARRANTY`) yang belum memfilter daftar percakapan, serta ikon telepon/menu-3-titik tanpa handler.
7. **Perbedaan Jalur Aktivasi Undangan (`/auth/invitation` vs `/worker/activate`):**
   - `/auth/invitation` mengisi profil lengkap (`display_name`, `phone`, `gender`, `birth_date`, `sop_agreed`), sedangkan `/worker/activate` hanya meminta `token` & `password`. Di mobile disarankan cukup **1 layar aktivasi undangan lengkap**.

---

## 3. Pemetaan Status: Live API vs Mock (Role Worker)

### A. Sudah Live Microservices
- Login & Aktivasi Undangan Worker (`/auth/login`, `/auth/invitation`, `/worker/activate`) → `identity-service` (`:8001`)
- Upload Avatar & Baca Profil (`/worker/profile` avatar & `/profiles/me`) → `identity-service` (`:8001`)
- Dashboard & Antrean Pekerjaan `05B` (`/worker/dashboard`, `/worker/jobs`) → `order-jasa-service` (`:8007`)
- Detail Pekerjaan & Eksekusi Lapangan `05B` (`/worker/jobs/[jobId]` untuk order non-legacy: Terima/Tolak, OTW, Arrived, Diagnosis + Sparepart, In-Person Consent, Start Execution, Finish Execution Before/After, Close Visit) → `order-jasa-service` (`:8007`)
- Pekerjaan Garansi Rework (`/worker/jobs` kartu garansi: Accept, OTW, Start Work, Complete) → `order-jasa-service` (`:8007`) + S2S ke `after-sales-service` (`:8008`)
- Chat Realtime Pelanggan & Provider (`/worker/chat`) → `chat-service` (`:8009`) + Laravel Reverb WS (`:8089`)

### B. Masih Mock / Lokal / Belum Tersambung Backend
- Toggle Kesiapan (`servio_worker_readiness`) & Checklist APD K3 di `/worker/dashboard` (lokal)
- Toggle Availability (`/worker/availability` 404) & GPS Telemetry (`DomainRepository`) & Tree Kompetensi (`DomainRepository`) di `/worker/profile`
- Panduan SOP (`/worker/guide` — statis klien, memang konten panduan)
- Alur Legacy `SRV-*`/`SC-*`/`WRK-*` di `/worker/jobs/[jobId]` (`WorkerDiagnosisDecisionWorkspace`, `WorkerSparepartStation`), `/worker/jobs/[jobId]/materials`, dan `/worker/jobs/[jobId]/proof` (`DomainRepository` in-memory mock).

---

## 4. Checklist Verifikasi Kelengkapan Analisis Worker (`Cross-Check`)

Semua item di bawah telah diverifikasi terhadap file sumber aktual di `d:\website latihan\servio\servio_web_13` dan dicatat ke dalam `d:\website latihan\servio\servio_mobile\docs\worker\`:

- [x] **Layout, Role Guard & Navigasi Global Worker** (`(business)/layout.tsx`, `loading.tsx`, `error.tsx`, `AppShell`, `Navbar`, `RoleSidebar`, `BottomNav` 4 tab, `roleNavigation.ts`, `/worker/schedule` redirect) → tercatat di `00`
- [x] **Autentikasi, Undangan & Aktivasi Worker** (`/auth/login` redirect & demo account, `/auth/invitation` alur `kind=WORKER` + seluruh field + SOP agreement, `/worker/activate` bypass guard + Single Active Worker Invariant, backend `WorkerInvitationController`) → tercatat di `01`
- [x] **Worker Dashboard (`/worker/dashboard`)** (header + readiness toggle, 3 tab, 4 KPI, hero `activeJob` + tombol kontekstual, antrean hari ini, filter & search tab jadwal, performa & checklist APD K3, 14 tahapan ringkas) → tercatat di `02`
- [x] **Worker Profile (`/worker/profile`)** (upload/hapus foto avatar `workerPhotoHelper` + `/profiles/me/avatar`, toggle availability, 4 metrik operasional, pohon kompetensi layanan, kontrol pelacakan lokasi GPS) → tercatat di `02`
- [x] **Worker Guide (`/worker/guide`) & Chat (`/worker/chat`)** (4 tab SOP + search + accordion 8 langkah + wewenang + biaya/sparepart + garansi; `UniversalChatView` `currentEntityRole="worker"`, Reverb WS, kamera, 6 kartu konteks) → tercatat di `02`
- [x] **Worker Jobs (`/worker/jobs`) & `ServiceOrderCard`** (6 tab `TUGAS_MASUK`, `HARI_INI`, `TERJADWAL`, `BERLANGSUNG`, `SELESAI`, `RIWAYAT`; state machine `05B` + Warranty Rework Jobs; 4 metrik; modal Tolak Penugasan, modal Laporan Selesai Garansi + 3 preset foto, modal Detail Klaim + Lightbox) → tercatat di `03`
- [x] **Worker Job Detail (`/worker/jobs/[jobId]`), Eksekusi `05B` & Alur Legacy** (`ServiceOrderDetailLayout`, 13 state di `CurrentOrderStatusPanel`, 14-stage `ServiceOrderStageBanner`, `WorkerDiagnosisFormModal`, `WorkerInPersonConsentModal`, `WorkerFinishFormModal`, kendala pembayaran, ringkasan hak teknisi, serta `LegacyWorkerJobDetail`, `WorkerDiagnosisDecisionWorkspace`, `WorkerSparepartStation`, `/materials`, `/proof`) → tercatat di `04`
- [x] **Kontrak Backend, Gap/Mismatch & Pemetaan Live vs Mock + Verifikasi Tidak Mengubah `servio_web_13`** → tercatat di `05`

