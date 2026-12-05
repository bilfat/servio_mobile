# 03 — Manajemen Pekerjaan (`/worker/jobs`) & Pekerjaan Garansi Rework

Dokumen ini menganalisis seluruh alur daftar pekerjaan teknisi pada `/worker/jobs`, pemetaan 6 tab operasional, siklus tugas order jasa `05B`, siklus tugas **Garansi Ulang (Rework)**, serta tampilan kartu order teknisi (`ServiceOrderCard`).

---

## 1. Halaman Daftar Pekerjaan (`/worker/jobs`)

- **Route URL:** `/worker/jobs` (mendukung `?tab=TUGAS_MASUK|HARI_INI|TERJADWAL|BERLANGSUNG|SELESAI|RIWAYAT`)
- **Sumber:** `src/app/(business)/worker/jobs/page.tsx`, `src/features/order-jasa/constants/index.ts` (`resolveWorkerTab`), `src/features/order-jasa/components/common/ServiceOrderCard.tsx`
- **Sumber Data & API Live:**
  1. `useOrderJasa()` → `GET /api/v1/order-jasa/worker/tasks?per_page=50`
  2. `GET /api/v1/order-jasa/worker/warranty-jobs` (direct `apiFetch` di `page.tsx`)
  3. `useAfterSales()` → `GET /api/v1/after-sales/business/cases?per_page=50` (*catatan: memanggil endpoint `business`*)
  4. Mutasi Tugas `05B`: `POST /order-jasa/worker/tasks/{id}/respond`, `POST /order-jasa/worker/tasks/{id}/visit`
  5. Mutasi Warranty Rework: `POST /order-jasa/worker/warranty-jobs/{jobId}/accept|otw|start-work|complete` + fallback `POST /after-sales/business/cases/{caseId}/complete` (`merchantCompleteCase`).

---

## 2. State Machine & Pemetaan 6 Tab Operasional

### 2.1 Order Jasa `05B` (`resolveWorkerTab`, zona waktu `Asia/Jakarta`)
| Tab | Kondisi Masuk Tab | Aksi Utama & Transisi Status |
| :--- | :--- | :--- |
| **`TUGAS_MASUK`** (`Tugas Masuk`) | `assignment.status` di `["ASSIGNED", "PENDING"]` atau `subStatus === "ASSIGNED_PENDING"` | **Terima Tugas** (`acceptAssignment` → `WORKER_ACCEPTED`, pindah ke `HARI_INI` / `TERJADWAL`) atau **Tolak** (`rejectAssignment` → buka Modal Tolak, kembali `UNASSIGNED`, pindah ke `RIWAYAT`) |
| **`HARI_INI`** (`Hari Ini`) | `assignment.status === "ACCEPTED"` / `WORKER_ACCEPTED` / `SCHEDULED` dengan `scheduledDate <= todayJakarta` | **Mulai Perjalanan** (`startTrip` → `IN_PROGRESS` / `WORKER_OTW`, pindah ke `BERLANGSUNG`) |
| **`TERJADWAL`** (`Terjadwal`) | `assignment.status === "ACCEPTED"` / `WORKER_ACCEPTED` / `SCHEDULED` dengan `scheduledDate > todayJakarta` | Belum bisa klik OTW (menunggu hari-H); hanya **Lihat Detail** |
| **`BERLANGSUNG`** (`Berlangsung`) | `subStatus` di `["WORKER_OTW", "WORKER_ARRIVED", "DIAGNOSING", "WAITING_CUSTOMER_CONSENT", "IN_PERSON_CONSENT_RECORDED", "PRICE_APPROVED", "EXECUTING"]` atau `visit.status` di `["OTW", "ON_THE_WAY", "ARRIVED", "DIAGNOSING", "EXECUTING"]` | `WORKER_OTW` → **Tiba di Lokasi** (`arriveAtLocation` → `WORKER_ARRIVED`); `WORKER_ARRIVED` → **Mulai Pemeriksaan** (`/worker/jobs/[id]`); `WAITING_CUSTOMER_CONSENT` → **Persetujuan di Lokasi**; `PRICE_APPROVED` → **Lanjutkan Pengerjaan**; `EXECUTING` → **Selesai Pengerjaan** (`/worker/jobs/[id]`) |
| **`SELESAI`** (`Selesai`) | `subStatus` di `["WORK_FINISHED", "EXECUTION_PENDING", "PAYMENT_OVERDUE", "WAITING_WORKER_CLOSE_VISIT", "VISIT_CLOSED", "AWAITING_CUSTOMER_CONFIRMATION"]`, `status === "COMPLETED"`, `execution.finishedAt` ada, atau `visit.status === "CLOSED"` | Jika `WAITING_WORKER_CLOSE_VISIT` atau `executionPayment.status === "PAID"` (sebelum `VISIT_CLOSED`) → **Akhiri Kunjungan** (`/worker/jobs/[id]`) |
| **`RIWAYAT`** (`Batal & Ditolak`) | `assignment.status` di `["REJECTED", "EXPIRED", "SUPERSEDED"]` atau `order.status === "CANCELLED"` | Read-only + **Lihat Detail** |

### 2.2 Pekerjaan Garansi Ulang / Warranty Rework (`isWorkerReworkJob`)
- **Kriteria Filter:** `caseType === "claim_service"`, `mainStatus` bukan `REJECTED`/`CANCELLED`, dan bertipe rework (`warrantyJob` ada atau solusi `REPAIR`/`REWORK`, bukan `REFUND`).
- **Pemetaan Tab berdasarkan `warrantyJob.operationalStatus`:**
  - `ASSIGNED` → `TUGAS_MASUK`
  - `ACCEPTED` → `HARI_INI` / `TERJADWAL`
  - `OTW` atau `IN_PROGRESS` → `BERLANGSUNG`
  - `DONE` atau `mainStatus === "COMPLETED"` → `SELESAI`
- **Alur Transisi:**
  1. `ASSIGNED` → tombol **Terima Tugas Garansi** (`POST .../warranty-jobs/{jobId}/accept`) → `ACCEPTED`
  2. `ACCEPTED` → tombol **Berangkat (OTW)** (`POST .../otw`) → `OTW`
  3. `OTW` → tombol **Mulai Kerja di Lokasi** (`POST .../start-work`) → `IN_PROGRESS`
  4. `IN_PROGRESS` → tombol **Selesaikan & Upload Bukti** → membuka modal laporan → `POST .../complete` (+ `merchantCompleteCase`) → `DONE` / `COMPLETED`.

---

## 3. Konten UI, Input & Modal di `/worker/jobs`

### 3.1 Konten Utama Halaman
- **Header & 4 Metrik:** Badge `LIVE`, tombol `Sinkron` (me-refresh 05B + After-Sales + Warranty Jobs), link ke `/worker/profile`, serta 4 metrik: `Tugas Masuk`, `Terjadwal & Siap`, `Berlangsung Aktif`, `Tugas Tuntas`.
- **Search & Tabs:** Input `searchQuery` (mencocokkan ID, nomor order, judul layanan, nama pelanggan, kecamatan, kota, nomor klaim garansi) + 6 tombol tab horizontal (highlight amber bila `TUGAS_MASUK` / `HARI_INI` > 0).
- **Kartu Warranty Rework (ditampilkan di atas kartu 05B):**
  - Badge `GARANSI RESMI (Rp 0)` + `PERBAIKAN ULANG (REWORK)`, `#caseNumber`, `#sourceOrderId`, pill status operasional, judul layanan, nama pelanggan, tanggal pengajuan, keluhan + tag solusi + thumbnail foto bukti pelanggan (klik untuk Lightbox zoom), instruksi provider + jadwal + `Rp0`, bukti penyelesaian teknisi (`completionEvidence`), tombol **Detail Klaim** & tombol aksi status.

### 3.2 Input Form Modal di `/worker/jobs`
1. **Modal Tolak Penugasan (`rejectingOrder`):**
   - `rejectReason` (`radio`, **wajib**, default `"Jadwal bentrok dengan pekerjaan lain"`, 5 opsi preset alasan penolakan).
   - `rejectNotes` (`textarea`, 2 baris, **opsional**; digabung `${rejectReason}: ${rejectNotes.trim()}` bila diisi).
2. **Modal Laporan Selesai Pengerjaan Garansi (`completingWarrantyCase`):**
   - `completionPhoto` (`file`, `accept="image/*"`, dibaca via `FileReader` menjadi base64 — atau memilih 1 dari **3 foto preset** `Servis Mesin Selesai`, `Servis AC Normal`, `Perbaikan Ban Rapi`; *catatan: di UI label bertanda `*`, namun tombol submit hanya memeriksa `!completionNote.trim()`*).
   - `completionNote` (`textarea`, **wajib**, 3 baris, prefilled `"Pekerjaan garansi telah selesai dilakukan dan diuji coba bersama pelanggan di lokasi."`).
   - Payload dikirim sebagai `completion_evidence = "${photo} | ${note}"` (atau `note` saja jika tanpa foto).
3. **Modal Detail Klaim Garansi (`viewingWarrantyCase`):** Read-only form klaim pelanggan, galeri foto klikable (Lightbox), instruksi provider, dan bukti penyelesaian teknisi.

---

## 4. Kartu Tugas `ServiceOrderCard` (Mode `role === "WORKER"`)

- **Sumber:** `src/features/order-jasa/components/common/ServiceOrderCard.tsx`
- **Data yang Ditampilkan di Kartu:**
  - **Header:** `#orderNumber`, badge `GARANSI` (jika terkait klaim), kategori/subkategori, mode (`Kunjungan ke Rumah` / `Bengkel / Workshop`), badge `Hari Ini` (biru berdenyut) atau `Jadwal Terlewat` (amber), dan status pill `getSubStatusBadgeInfo(order.subStatus)`.
  - **Body:** Thumbnail + judul layanan, nama Provider (`providerName`), nama Pelanggan (`customerName`), ringkasan keluhan + hingga 3 foto keluhan klikable (`+N` overflow), tanggal/slot jadwal & kota, serta snapshot status finansial/alasan batal atau nama teknisi bertugas.
  - **Footer:** Deskripsi singkat status, link **Chat Pelanggan** (`/worker/chat?partner_type=customer&...`), link **Chat Provider** (`/worker/chat?partner_type=provider&...`), tombol aksi kontekstual Worker, dan tombol **Lihat Detail** (`/worker/jobs/${order.id}`).

