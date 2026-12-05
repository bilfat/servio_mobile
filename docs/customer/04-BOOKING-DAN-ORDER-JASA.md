# 04 — Booking Jasa, Order Jasa (05B), Tracking, Quotation, Proof & Logbook

Dokumen ini memetakan seluruh siklus pemesanan jasa pelanggan dari wizard booking 4-langkah, hub daftar pesanan terpadu (`/orders`), detail order jasa `05B` dengan 25 sub-status beserta seluruh modal interaktifnya, hingga live tracking teknisi, quotation, proof, completion, pembayaran jasa, dan logbook riwayat servis.

---

## 1. Daftar Booking (`/bookings`) & Redirect (`/bookings/[bookingId]`)

- **`/bookings` (`src/app/(customer)/bookings/page.tsx`):**
  - Menggunakan `useOrderJasa({ role: "CUSTOMER" })`.
  - **Filter Tab Lokal:** `ALL`, `PENDING_CONFIRMATION` (mapped ke `PENDING_PAYMENT`), `CONFIRMED` (`SCHEDULED`, `IN_PROGRESS`), `COMPLETED` (`COMPLETED`).
  - **Konten UI:** Header + tombol `"Booking Baru"` (`/bookings/new`), 4 pill filter, kartu booking menampilkan nomor order, judul layanan, nama provider, jadwal tanggal/slot, badge status, estimasi/total biaya, atau `<EmptyState>`. Klik kartu menuju `/orders/${b.id}`.
- **`/bookings/[bookingId]` (`src/app/(customer)/bookings/[bookingId]/page.tsx`):**
  - Langsung me-redirect (`router.replace('/orders/' + bookingId)`).

---

## 2. Wizard Booking Layanan Baru (`/bookings/new`)

- **Sumber:** `src/app/(customer)/bookings/new/page.tsx`, `src/features/booking/useBookingWizard.ts`, `src/components/form/DynamicFieldRenderer.tsx`, `src/components/form/UploadDropzone.tsx`
- **API:** `useServices()`, `profileApi.getAddresses()`, `locationApi.evaluate(...)` (`POST /locations/evaluate`), `useOrderJasa().createBooking(...)` (`POST /order-jasa/orders`).
- **Catatan Arsitektur:** `useBookingWizard.ts` memegang state wizard, sedangkan submit akhir memakai `useOrderJasa().createBooking` (bukan `submitBooking` legacy). Komponen `LocationPicker.tsx` dan `SchedulePicker.tsx` di `src/components/form/` tidak dipakai langsung di halaman ini karena `/bookings/new` memakai modal alamat sendiri & pemilih jadwal 24 jam.

### Alur 4 Langkah & Data yang Dibutuhkan
1. **Langkah 1 — Layanan, Keluhan Unit & Media:**
   - Memilih/meninjau layanan master (bisa dari `?serviceId=...&providerId=...&mode=...&assetId=...&rebook=...`).
   - `brand` (`text`, **wajib**, min `2` karakter) — via `DynamicFieldRenderer`.
   - `issueDetails` (`textarea`, **wajib**, min `5` karakter).
   - `attachments` (`UploadedFile[]` via `UploadDropzone`, **opsional**): drag & drop atau pilih file base64, maks `5` file, maks `10 MB`/file, tipe `image/jpeg, image/png, image/webp, video/mp4, video/quicktime`.
2. **Langkah 2 — Lokasi & Evaluasi Cakupan:**
   - Memilih alamat dari modal/daftar `Buku Alamat` (`profileApi.getAddresses()`) atau edit `state.address.street` (`required`, min `5` karakter) dan `state.address.notes` (opsional); `state.address.city` otomatis terisi (disabled).
   - Menjalankan `evaluateAddressCoverage()` (lat/lng workshop default `-6.2361, 106.8522`, radius default `15 km`, fallback kota `isSameCity`) serta `POST /locations/evaluate` → menampilkan badge `COVERED` vs `NOT_COVERED`.
   - *Catatan:* Link kelola alamat mengarah ke `/customer/profile?tab=address` (route aktual adalah `/profile`).
3. **Langkah 3 — Jadwal Kunjungan:**
   - `scheduleMode`: `"SEKARANG"` vs `"NANTI"` (**wajib**).
   - Jika `"NANTI"`: `scheduledDate` (`date`, `min=todayStr`), pilihan jam 24h `customHour` (`"00"`..`"23"`), `customMinute` (`"00"`..`"59"`), dan 12 chip cepat `popularTimes` (`08:00`..`20:00`).
4. **Langkah 4 — Ringkasan Biaya, Pembayaran Survei & Syarat:**
   - Menampilkan rincian biaya survei/diagnosa (`diagnosisFee` = `0` jika gratis, atau `surveyFee`/`diagnosis_fee_idr`, fallback `50000`; `platformFee = 0`).
   - Jika `diagnosisFee > 0`: wajib pilih `paymentMethod` (`"QRIS" | "BCA_VA" | "MANDIRI_VA" | "BRI_VA" | "BNI_VA"`).
   - `termsAccepted` (`checkbox`, default `true`, **wajib** `true`).
   - Submit → memanggil `createBooking(...)` → redirect ke `/orders/${newOrder.id}`.

---

## 3. Hub Daftar Pesanan Terpadu (`/orders`)

- **Sumber:** `src/app/(customer)/orders/page.tsx`
- **Query Params:** `?domain=service|services` (default produk vs jasa), `?tab=...`, `?status=...`
- **Hook & API:** `useOrderBarang()`, `useOrderJasa()`, `afterSalesApi.customer.getMyReviewsList()`.
- **Domain & Tab Siklus Hidup:**
  - **Domain `SERVICE` (6 Tab):**
    1. `BELUM_BAYAR`: pending biaya diagnosa atau pending/overdue/expired biaya eksekusi > 0
    2. `MENUNGGU_JADWAL`: `SCHEDULED`, `UNASSIGNED`, `ASSIGNED_PENDING`, `WORKER_ACCEPTED`, `RESCHEDULE_PROPOSED`
    3. `BERLANGSUNG`: `WORKER_OTW`, `WORKER_ARRIVED`, `DIAGNOSING`, `WAITING_CUSTOMER_CONSENT`, `IN_PERSON_CONSENT_RECORDED`, `PRICE_APPROVED`, `EXECUTING`, `WORK_FINISHED`, `WAITING_WORKER_CLOSE_VISIT`, `VISIT_CLOSED`, `AWAITING_CUSTOMER_CONFIRMATION`
    4. `SELESAI`: `COMPLETED` (`COMPLETED_NORMAL`, `AUTO_COMPLETED_72H`)
    5. `BATAL`: `CANCELLED` atau `providerDecisionStatus === "REJECTED"`
    6. `PENILAIAN`: order jasa selesai (sub-filter `ALL | UNREVIEWED | REVIEWED`)
  - **Domain `PRODUCT` (7 Tab):** `BELUM_BAYAR`, `DIPROSES`, `DIKIRIM`, `TIBA`, `SELESAI`, `BATAL`, `PENILAIAN` (sub-filter `ALL | UNREVIEWED | REVIEWED`).
- **Konten & Aksi:** Toggle domain, tab status dengan counter live, shortcut header ke `/warranties`, kartu `ServiceOrderCard` & `CustomerOrderCard`, integrasi modal bayar, batal, tracking, konfirmasi selesai, kwitansi, dan `OrderReviewModal`.

---

## 4. Detail Order Jasa `05B` (`/orders/[orderId]`)

- **Sumber Utama:** `src/app/(customer)/orders/[orderId]/page.tsx`, `src/features/order-jasa/components/common/ServiceOrderDetailLayout.tsx`, `useOrderJasa.ts`, `orderJasaApi.ts`, `orderJasaMapper.ts`
- **Resolusi Order:** Mencari order `05B` via `fetchOrderById(rawParamId, true)`; jika ID diawali `SRV-` / `SC-` memakai fallback `LegacyCustomerServiceOrderDetail`; jika tidak ditemukan tampil `<EmptyState title="Pesanan Jasa Tidak Ditemukan" />`.
- **Sinkronisasi Live:** Polling tiap **2 detik** selama status non-terminal & tidak ada modal terbuka, plus `BroadcastChannel("servio_order_jasa_channel")` dan `storage` event.

### 4.1 State Machine Lengkap (5 Status Utama, 25 Sub-Status)
1. **`PENDING_PAYMENT`:** `DIAGNOSIS_PENDING`, `EXECUTION_PENDING`, `PAYMENT_OVERDUE`
2. **`SCHEDULED`:** `UNASSIGNED`, `ASSIGNED_PENDING`, `WORKER_ACCEPTED`, `RESCHEDULE_PROPOSED`
3. **`IN_PROGRESS`:** `WORKER_OTW`, `WORKER_ARRIVED`, `DIAGNOSING`, `WAITING_CUSTOMER_CONSENT`, `IN_PERSON_CONSENT_RECORDED`, `PRICE_APPROVED`, `EXECUTING`, `WORK_FINISHED`, `WAITING_WORKER_CLOSE_VISIT`, `VISIT_CLOSED`, `AWAITING_CUSTOMER_CONFIRMATION`
4. **`COMPLETED`:** `COMPLETED_NORMAL`, `AUTO_COMPLETED_72H`
5. **`CANCELLED`:** `CANCELLED_BEFORE_OTW`, `CANCELLED_DIAGNOSIS_UNPAID`, `CANCELLED_PRICE_REJECTED`, `CANCELLED_SPAREPART_UNAVAILABLE`, `CANCELLED_REMOTE_TIMEOUT`, `CANCELLED_OPERATIONAL_FAILURE`, `CANCELLED_PROVIDER_REJECTED`

### 4.2 Komponen & Modal Interaktif pada Detail Order Jasa
| Komponen / Modal | Fungsi, Input & Konten yang Ditampilkan |
| :--- | :--- |
| `ServiceOrderStageBanner` | Stepper horizontal dapat diperluas mencakup **14 tahap siklus hidup** (`LIFECYCLE_STAGES` 1–14) + resolver tahap pembatalan |
| `CurrentOrderStatusPanel` | Panel status hero dinamis: judul, varian warna, pihak yang sedang bertanggung jawab, langkah berikutnya, tenggat waktu, chip konteks, langkah terakhir selesai, `primaryAction` & `secondaryAction` (catatan: link refund mengarah ke `/customer/spay`, route aktual `/spay`) |
| `ServiceStatusTimeline` & `ServiceTimeline` | Stepper vertikal animasi 8-langkah + log audit detail collapsible (`ServiceOrderTimelineEvent[]`) |
| `DiagnosisReviewModal` | Menampilkan temuan diagnosa, `rootCause`, `recommendedActions`, `damagePhotos`, daftar `workItems` & `spareparts`, rincian biaya. Aksi: **Setujui Jarak Jauh**, **Tolak** (wajib isi `rejectReason`), atau buka `SparepartSourceModal` |
| `SparepartSourceModal` | Mengubah sumber tiap sparepart antara `PROVIDER`, `MERCHANT_05A`, atau `CUSTOMER` (Rp0), mengirim ulang `submitDiagnosis` dengan versi inkremental |
| `ConfirmServiceCompletionModal` | Checkbox verifikasi wajib sebelum memanggil `confirmCustomerCompleted(orderId)` |
| `CompleteOrderSummaryModal` | Ringkasan dokumentasi order penuh multi-tab (`ALL` + Bagian `A` sampai `I`) |
| `OrderActivityHistoryModal` | Riwayat kronologis event terverifikasi + langkah rencana berikutnya |
| `FollowUpOrderDraftModal` | Modal booking ulang khusus saat `CANCELLED_SPAREPART_UNAVAILABLE` (bebas biaya diagnosa Rp0, input tanggal, select slot, 2 checkbox wajib) |
| Modal Batalkan Order (Inline) | Form alasan pembatalan sesuai aturan sub-status |
| Modal Payment Gateway (Inline) | Memuat `financeServiceApi.customer.getPayment`, mendukung `orderJasaApi.switchPaymentMethod`, `financeServiceApi.customer.syncPaymentStatus`, dan simulasi demo |
| `OrderReviewModal` & `WarrantyClaimModal` | Terpasang langsung saat order berstatus `COMPLETED` |

---

## 5. Halaman Pendukung Siklus Jasa (Tracking, Quotation, Proof, Completion, Payment, History)

### 5.1 Live Tracking Teknisi (`/tracking/service/[orderId]`)
- **Sumber:** `src/app/(customer)/tracking/service/[orderId]/page.tsx`, `src/features/tracking/useTracking.ts`
- **API:** Polling tiap `10 detik` ke `GET /tracking/public/${executionContextId}` (`trackingApi.getSafeProjection`).
- **Konten UI:** Peta rute SVG dengan pin tujuan & marker teknisi, kartu ETA menit & jarak, tombol salin tautan tracking, tombol chat (`/chat/${orderId}`), status `TRACKING_ACTIVE | DEPARTED | NEARBY | ARRIVED`, skeleton & fallback warning jika sesi telemetri belum aktif.

### 5.2 Tinjauan Kuotasi (`/quotations/[quotationId]`)
- **Sumber:** `src/app/(customer)/quotations/[quotationId]/page.tsx`, `src/features/quotations/useQuotation.ts` *(Status: Mock `MOCK_QUOTATIONS`)*
- **Status:** `PENDING_CUSTOMER | ACCEPTED | REJECTED | NEGOTIATING | EXPIRED`
- **Konten & Input:** Timer hitung mundur validitas 2 jam (`CountdownState`), ringkasan survei, tabel rincian jasa/material/survei, `PriceBreakdown` (dengan potongan `surveyFeeDeduction` → `finalPayableAmount`). Tombol `Terima` → `/payments/${quotation.orderId}?quotationId=${quotation.id}`; tombol `Tolak` / `Negosiasi` membuka modal dengan textarea `negoNote`.

### 5.3 Tinjauan Bukti Pengerjaan (`/proof/[orderId]`)
- **Sumber:** `src/app/(customer)/proof/[orderId]/page.tsx`, `src/features/proof/useProof.ts` *(Status: Mock `MOCK_PROOFS`)*
- **Tab Filter:** `ALL | BEFORE | AFTER`
- **Konten:** Status `PENDING_REVIEW | VERIFIED | REVISION_REQUESTED`, tabel `testedParameters` (`parameter`, `value`, `standard`), checklist, galeri media. Aksi: `Setujui` → `/completion/${orderId}`; `Minta Revisi` membuka `ConfirmationDialog` (*catatan: state `revisionNotes` belum terikat ke input di dalam dialog*).

### 5.4 Konfirmasi Penyelesaian & Pelepasan Escrow (`/completion/[orderId]`)
- **Sumber:** `src/app/(customer)/completion/[orderId]/page.tsx` *(Status: Legacy `useServiceOrder`)*
- **Konten & Aksi:** Banner hitung mundur auto-complete `23:41`, ringkasan layanan, penjelasan pelepasan dana escrow. Aksi: `Laporkan Kendala / Komplain Mediasi` (konfirmasi → status `DISPUTED` → `/complaints/disp-901?orderId=${orderId}`) dan `Konfirmasi Pekerjaan Selesai` (status `COMPLETED` → `/reviews/${orderId}`).

### 5.5 Pembayaran Jasa Legacy (`/payments/[paymentId]`)
- **Sumber:** `src/app/(customer)/payments/[paymentId]/page.tsx`
- **API:** `GET /service-orders/${id}` + 5 panggilan `GET /governance/policies/effective?type=...` (`APPLICATION_FEE`, `COLLECTION_ACCOUNT`, `PAYMENT_INSTRUCTION`, `PAYMENT_METHOD`, `TAX`).
- **Input & Alur:** Pilihan radio metode (`bca_va`, `mandiri_va`, `qris`, `gopay`), timer `1800 detik`, nomor VA + tombol salin atau QRIS statis, `PriceBreakdown`. Tombol `Cek Status Pembayaran` memicu `ProcessingOverlay` 1,2 detik lalu redirect ke `/orders/${paymentId}?paymentSuccess=true`.

### 5.6 Buku Logbook Servis Digital (`/history`)
- **Sumber:** `src/app/(customer)/history/page.tsx` *(Status: Statis/Mock `MOCK_SERVICE_LOGS`, 4 entri)*
- **Konten & Aksi:** Header + tombol `Ekspor PDF Logbook` (menampilkan `<Toast>` simulasi unduh), kartu riwayat berisi tanggal, judul servis, biaya (`Rp`), info `Penyedia & Teknisi`, `Suku Cadang Diganti`, `Catatan Teknisi`, badge `Terverifikasi Servio System`, dan tombol `"Panggil Teknisi yang Sama"` → `/bookings/new?rebook=${log.id}`.
