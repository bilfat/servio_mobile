# 04 — Detail Pekerjaan (`/worker/jobs/[jobId]`), Eksekusi 05B & Alur Legacy

Dokumen ini memetakan seluruh alur detail pekerjaan teknisi pada `/worker/jobs/[jobId]` — mencakup alur utama **Live 05B** (`ServiceOrderDetailLayout`, 13 state panel, 3 modal eksekusi teknisi) maupun alur **Legacy/Mock** (`LegacyWorkerJobDetail`, `WorkerDiagnosisDecisionWorkspace`, `WorkerSparepartStation`, `/materials`, `/proof`) yang masih ada di codebase `servio_web_13`.

---

## 1. Resolusi Halaman Detail Pekerjaan (`/worker/jobs/[jobId]`)

- **Route URL:** `/worker/jobs/[jobId]`
- **Sumber:** `src/app/(business)/worker/jobs/[jobId]/page.tsx`
- **Logika Cabang:**
  1. **Jalur Live 05B (Utama):** Mencari `rawJobId` pada `useOrderJasa().orders` atau memanggil `fetchOrderById(rawJobId)` (`GET /api/v1/order-jasa/orders/{id}`). Jika ditemukan → merender `<ServiceOrderDetailLayout order={active05B} role="WORKER" backHref="/worker/jobs" />`.
  2. **Jalur Legacy Mock (`LegacyWorkerJobDetail`):** Hanya aktif jika order `05B` tidak ditemukan **DAN** `rawJobId` diawali `"SRV-"`, `"SC-"`, atau `"WRK-"` (membaca `domainRepository` in-memory mock).
  3. **Tidak Ditemukan:** `<EmptyState title="Tugas Teknisi Tidak Ditemukan" />` + link kembali ke `/worker/jobs`.

---

## 2. Alur Eksekusi Live `05B` (`ServiceOrderDetailLayout` — `role="WORKER"`)

- **Sumber:** `ServiceOrderDetailLayout.tsx`, `CurrentOrderStatusPanel.tsx`, `ServiceOrderStageBanner.tsx`
- **Sinkronisasi Live:** Polling tiap **2 detik** selama order belum selesai/batal & tidak ada modal terbuka (`shouldPausePolling`), plus `BroadcastChannel("servio_order_jasa_channel")` dan `storage` event.

### 2.1 State Machine 13 Tahap di `CurrentOrderStatusPanel` (`role === "WORKER"`)
1. **`CANCELLED` / `REJECTED`:** Kartu bahaya dengan alasan pembatalan & info refund S-Pay pelanggan (tanpa tombol aksi).
2. **`COMPLETED`:** Kartu sukses `"Pesanan Selesai & Garansi Resmi Aktif"` / `"Pesanan Selesai & Pekerjaan Tuntas"`.
3. **`ASSIGNED` / `ASSIGNED_PENDING`:** Kartu peringatan SLA **30 Menit**; tombol **Terima Tugas** (`acceptAssignment`) & **Tolak Tugas** (buka `showWorkerRejectModal`).
4. **`WORKER_ACCEPTED` / `SCHEDULED`:** Terpisah antara `Terjadwal (date)` vs `Siap Berangkat (Hari Ini)`; tombol **Mulai Perjalanan** (`startTrip` → `POST .../visit { action: "OTW" }`).
5. **`WORKER_OTW` / `ON_THE_WAY`:** Menampilkan tujuan & kontak pelanggan; tombol **Saya Sudah Tiba di Lokasi** (`arriveAtLocation` → `POST .../visit { action: "ARRIVED" }`).
6. **`WORKER_ARRIVED`:** Kartu siap periksa; tombol **Mulai Pemeriksaan Unit** (membuka `WorkerDiagnosisFormModal`).
7. **`DIAGNOSING`:** Kartu pemeriksaan unit; tombol **Buka Form Diagnosis & Harga** (membuka `WorkerDiagnosisFormModal`).
8. **`WAITING_CUSTOMER_CONSENT`:** Menunggu persetujuan biaya dari pelanggan; tombol **Catat Persetujuan di Lokasi** (membuka `WorkerInPersonConsentModal`).
9. **`PRICE_APPROVED` / `IN_PERSON_CONSENT_RECORDED`:** Biaya disetujui; tombol **Mulai Pengerjaan Fisik** (`startExecution` → `POST .../visit { action: "START_EXECUTION" }`).
10. **`EXECUTING` / `EXECUTION_IN_PROGRESS`:** Perbaikan berlangsung; tombol **Selesaikan Pengerjaan Fisik** (membuka `WorkerFinishFormModal`).
11. **`WORK_FINISHED` / `EXECUTION_PENDING` / `PAYMENT_OVERDUE`** *(saat pelunasan belum `PAID`)*: Menunggu pelunasan pelanggan. Di bawahnya tampil banner **Laporkan Kendala** (`window.prompt` alasan → memanggil `reportPaymentIssue(order.id, reason)` dan `endVisit(order.id)`).
12. **`WAITING_WORKER_CLOSE_VISIT` / `execPayment.status === "PAID"`** *(sebelum `VISIT_CLOSED`)*: Pelunasan lunas; tombol **Akhiri Kunjungan (Tutup Kunjungan)** (`endVisit` → `POST .../visit/close` → `VISIT_CLOSED`).
13. **`VISIT_CLOSED` / `AWAITING_CUSTOMER_CONFIRMATION`:** Kunjungan ditutup, menunggu konfirmasi pelanggan dengan SLA **72 Jam Auto-Confirm**.

### 2.2 Konten UI yang Ditampilkan pada Detail Order Jasa Worker
- **Top Bar:** Link kembali (`/worker/jobs`), badge opsional `GARANSI — PEKERJAAN ULANG`, `#orderNumber`, status pill, link **Chat Pelanggan** & **Chat Provider** (`/worker/chat?...`).
- **14-Stage Animated Lifecycle Banner (`ServiceOrderStageBanner`):** Stepper horizontal collapsible dengan narasi khusus teknisi (`descriptionWorker`) dari `BOOKING_CREATED` sampai `COMPLETED`.
- **Kolom Kiri:** Panel status hero (`CurrentOrderStatusPanel`), kartu batal/refund (jika ada), banner kendala bayar di lokasi, kartu Profil Teknisi Bertugas Resmi, kartu Hasil Pemeriksaan & Rincian Biaya (`Buka Rincian Penuh` → `DiagnosisReviewModal` mode `readOnly`), kartu Bukti Hasil Pekerjaan & Pengujian (foto before/after, `workSummary`, `testResults`), serta **Ringkasan Pekerjaan Teknisi** (*khusus role `WORKER`: hanya menampilkan Status Pengerjaan, Nilai Jasa & Bahan Disetujui, dan Total Nilai Pengerjaan — menyembunyikan potongan biaya platform/S-Pay*).
- **Kolom Kanan (Sticky):**
  1. Alamat Pengerjaan & Pelanggan (`recipientName`, `phone`, `fullAddress`, `city`, `notes`, `schedule.date`, `schedule.timeSlot`)
  2. Layanan Dipesan & Garansi (`thumbnailUrl`, `subcategoryName`, `serviceMode`, `title`, `providerName`, `warrantyDurationDays`)
  3. Keluhan & Gejala Kerusakan (`complaint.description`, `symptoms` chips, `complaint.photos` klikable).

---

## 3. Tiga Modal Utama Eksekusi `05B` Teknisi

### 3.1 `WorkerDiagnosisFormModal` (`src/features/order-jasa/components/worker/WorkerDiagnosisFormModal.tsx`)
- **Bagian A (Pemeriksaan & Temuan):**
  - `findings` (`textarea`, **wajib**, fallback default jika kosong)
  - `rootCause` (`text`, opsional)
  - `recommendedActions` (`text`, opsional)
  - `damagePhotos` (`file`, `accept="image/*"`, `multiple` — dikompresi di klien maks 1280px JPEG 0.75 menjadi base64, bisa dihapus)
- **Bagian B (Daftar Tindakan Pekerjaan — `workItems[]`):**
  - Dinamis `+ Tambah Pekerjaan`: `title` (**wajib**), `description` (opsional), `unitPrice` (`number >= 0`, **wajib**), `qty` tetap `1`. *(Jika kosong saat submit, `buildDiagnosisPayload()` menyisipkan default `"Jasa Perbaikan & Servis Standar"` Rp 100.000).*
- **Bagian C (Suku Cadang & Komponen — `spareparts[]`):**
  - Dinamis `+ Tambah Suku Cadang`: `name` (**wajib**), `source` (`select`: `"PROVIDER"` Dari Bengkel, `"MERCHANT_05A"` Toko SERVIO, `"CUSTOMER"` Milik Pelanggan — Rp0), `specification` (opsional), `qty` (`>= 1`), `unitPrice` (`>= 0`, dikunci `0` bila `source === "CUSTOMER"`).
- **Bagian D (Ringkasan & Metode Persetujuan):**
  - Menampilkan `workTotal`, `sparepartTotal`, `grandTotal`.
  - Radio metode: **`IN_PERSON`** (default, wajib centang `inPersonAgreed`) vs **`REMOTE`**.
  - Submit `IN_PERSON` → memanggil berurutan `submitDiagnosis` → `recordInPersonConsent` (`POST /order-jasa/orders/{id}/consent`) → `startExecution`.
  - Submit `REMOTE` → memanggil `submitDiagnosis` (`POST /order-jasa/worker/tasks/{id}/diagnosis`) → status menjadi `WAITING_CUSTOMER_CONSENT`.

### 3.2 `WorkerInPersonConsentModal` (`src/features/order-jasa/components/worker/WorkerInPersonConsentModal.tsx`)
- **Kapan Muncul:** Saat `subStatus === "WAITING_CUSTOMER_CONSENT"` dan pelanggan sepakat secara lisan di lokasi.
- **Konten:** Banner peringatan pencatatan tatap muka, `#orderNumber`, versi diagnosa, `customerName`, `customerPhone`, `grandTotal`.
- **Input:** `workerDeclared` (`checkbox`, **wajib**) + `notes` (`text`, opsional).
- **Aksi:** Memanggil `recordInPersonConsent(order.id, notes)` → `startExecution(order.id)`.

### 3.3 `WorkerFinishFormModal` (`src/features/order-jasa/components/worker/WorkerFinishFormModal.tsx`)
- **Kapan Muncul:** Saat `subStatus === "EXECUTING"`.
- **Input:**
  - `beforePhotos` (`file`, `multiple`, otomatis terisi dari `order.execution.beforePhotos` atau `order.diagnosis.damagePhotos`, dikompresi maks 1280px JPEG 0.75)
  - `afterPhotos` (`file`, `multiple`, dikompresi maks 1280px JPEG 0.75)
  - `workSummary` (`textarea`, **wajib**)
  - `testResults` (`textarea`, **wajib**)
  - `notes` (`text`, opsional)
- **Aksi:** Memanggil `finishExecution` (`POST /order-jasa/worker/tasks/{id}/execution/finish`), menerbitkan tagihan pelunasan pelanggan (`EXECUTION_PENDING`).
- *Catatan Validasi Backend:* `WorkerTaskController::finishExecution` mewajibkan `evidence` minimal **2 item** dengan minimal **1 `BEFORE`** dan **1 `AFTER`**.

---

## 4. Alur Legacy / Mock Worker (`SRV-*` / `SC-*` / `WRK-*` — Referensi Arsitektur Lama)

> Bagian di bawah ini 100% berbasis in-memory `domainRepository` (Mock) dan **bukan** jalur Live API `05B`, namun tetap dicatat agar tidak ada fitur/tampilan web yang terlewat.

### 4.1 `LegacyWorkerJobDetail` + `WorkerDiagnosisDecisionWorkspace` + `WorkerSparepartStation`
- **State Machine Legacy (`WorkerJob.status`):** `ASSIGNED` (butuh konfirmasi APD `isReadyConfirmed`) → `DISPATCHED` → `ARRIVED` → `IN_PROGRESS` → `/worker/jobs/[id]/proof` → `PROOF_SUBMITTED` → `COMPLETED` (atau `BLOCKED` via modal Lapor Kendala).
- **`WorkerDiagnosisDecisionWorkspace.tsx`:**
  - Toggle kehadiran pelanggan (`PRESENT` vs `ABSENT`), Bagian A Scope of Work + Modal Tambah Pekerjaan (`newWorkTitle`, `newWorkPrice`), Bagian B Kalkulasi Biaya Jasa + aturan Otorisasi Provider jika tambahan biaya > Rp 100.000, Bagian C 5 sumber suku cadang (`NONE`, `PROVIDER_OWNED`, `PARTNER_STORE`, `CUSTOMER_SELF_PURCHASE`, `CUSTOMER_OWNED`) + kritikalitas (`Opsional` vs `Wajib`), Bagian 4 *One Receipt*, Bagian 5 Pembayaran, Bagian 6 CTA/Blocked banner (`MANDATORY_SPAREPART_BLOCKED`).
- **`WorkerSparepartStation.tsx` (7 Tab):** `OVERVIEW`, `PROVIDER_PREPARED`, `PARTNER_SEARCH` (cari part toko mitra + kirim rekomendasi), `RECOMMENDATION` (handoff konfirmasi di tempat / affiliate reward), `SHIPMENT` (pantau resi), `USAGE_RECORD` (catat part terpasang + barcode), `FALLBACK` (6 opsi alternatif jika stok kosong).

### 4.2 Halaman Pencatatan Material (`/worker/jobs/[jobId]/materials`)
- **Sumber:** `src/app/(business)/worker/jobs/[jobId]/materials/page.tsx` *(100% Mock `domainRepository`)*
- Menyematkan `<WorkerSparepartStation />` + daftar `MaterialItem[]` lokal (toggle `USED` ↔ `RETURNED_TO_SHOP`, hapus item) + Modal Tambah Material (`workerMaterialUsageSchema`: `name` min 2, `quantity` min 1, `status`, `barcodeNew`, `serialOld`) + tombol `"Simpan Laporan Material"` (`saveMaterialUsage`).

### 4.3 Halaman Pembuat Bukti Pengerjaan (`/worker/jobs/[jobId]/proof`)
- **Sumber:** `src/app/(business)/worker/jobs/[jobId]/proof/page.tsx` *(100% Mock `domainRepository`)*
- **3 Langkah:**
  1. Dokumentasi Foto Before & After (sampel Unsplash pre-seeded).
  2. Pencatatan Parameter Hasil Uji (`workerProofReadingsSchema`): `voltage` (`224 V`), `currentAmpere` (`3.8 A`), `freonPsi` (`140 PSI`), `outputTemp` (`16.2 °C`), `technicianNotes` (min 10 char), `confirmedAllChecks` (`checkbox` wajib `true`).
  3. Tanda Tangan Digital Serah Terima Pelanggan (kotak tap tanda tangan `isSigned`).
  - Submit → `domainRepository.submitWorkerProof` → redirect ke `/worker/jobs/${job.id}`.

