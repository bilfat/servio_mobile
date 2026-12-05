# 06 — Chat Realtime, After-Sales (Garansi, Retur, Komplain, Review), Maintenance, Loyalty, Profil & Keamanan

Dokumen ini mencakup analisis lengkap fitur komunikasi realtime, seluruh alur After-Sales, pusat bantuan, rencana perawatan rutin, dompet loyalitas, manajemen profil & buku alamat, serta keamanan akun.

---

## 1. Chat Realtime & Kotak Masuk (`/chat` & `/chat/[conversationId]`)

### 1.1 Universal Realtime Chat (`/chat`)
- **Sumber:** `src/app/(customer)/chat/page.tsx`, `src/components/chat/UniversalChatView.tsx`, `CameraCaptureModal.tsx`, `src/lib/chat/reverbClient.ts`, `chatMediaUtils.ts`
- **Query Params Didukung:** `partner_id`/`target_id`, `partner_type`/`target_role`, `partner_name`, `partner_avatar`, `provider_name`, `ctx_type`, `ctx_id`/`order_id`/`product_id`, `ctx_title`, `ctx_price`, `ctx_status`, `ctx_thumb`, `ctx_summary`, `ctx_url`.
- **API & WebSocket:**
  - `POST /api/v1/chat/conversations/initiate` (header `X-Actor-User-Id`, `X-Actor-Role`, `X-Actor-Name`)
  - `GET /api/v1/chat/conversations`
  - `GET /api/v1/chat/conversations/{id}/messages`
  - `POST /api/v1/chat/conversations/{id}/messages` (`text`, `image`, `context_*`)
  - `PATCH /api/v1/chat/conversations/{id}/status` (`{ status: "read", message_ids }`)
  - `POST /api/v1/chat/upload-media` (FormData `file: chat_<ts>.webp`)
  - WebSocket **Laravel Reverb** (`pusher-js`, port `8089`, channel `chat.${activeChatId}`) mendengarkan `message.new` (bunyikan `playChatChime()`, tandai read) dan `message.status_updated`.
- **Status Pengiriman Pesan:** `pending` (ikon jam) → `sent` (centang 1 abu) → `delivered` (centang 2 abu) → `read` (centang 2 hijau).
- **6 Kartu Konteks Interaktif (`resolveContextDetails`):** `catalog_barang`, `catalog_jasa`, `order_barang`, `order_jasa`, `warranty_barang`, `warranty_jasa` — tampil sebagai floating bar (dengan tombol `Lihat`, `Kirim Kartu Ini`, `X`) maupun bubble kartu klikable di dalam chat.
- **Input & Media:**
  - `searchQuery` (filter daftar inbox by nama partner / pesan terakhir)
  - 4 Tab filter UI (`Semua` `ALL`, `Pesanan` `ORDER`, `Katalog` `CATALOG`, `Garansi` `WARRANTY`) — *catatan: saat ini filter array baru menyaring `searchQuery`*.
  - `inputMessage` (Enter kirim teks)
  - Upload Galeri (`accept="image/*"`, dikompres Canvas maks 1280x1280 format WebP kualitas 0.8)
  - `CameraCaptureModal`: akses kamera depan/belakang (`getUserMedia`), shutter JPEG 0.85, tombol `Foto Ulang` / `Gunakan Foto`.
  - *Catatan:* Ikon Telepon & Titik-3 di header room chat baru sebatas elemen UI (belum ada handler).

### 1.2 Chat Kontekstual Order Legacy (`/chat/[conversationId]`)
- **Sumber:** `src/app/(customer)/chat/[conversationId]/page.tsx`, `ChatThread.tsx`, `ChatComposer.tsx`, `useChat.ts` *(Status: Mock lokal `MOCK_CHAT_THREADS`)*
- **Fitur:** Banner peringatan keamanan anti-transfer luar sistem (bisa ditutup), ribbon konteks order (`orderTitle`, `orderStatus`, link ke `/orders/${conversationId}`), 4 chip template pesan cepat, lampiran simulasi (`"foto_kerusakan_unit_ac.jpg"`), dan input teks.

---

## 2. Pusat Garansi & After-Sales (`/warranties` & `/warranties/[warrantyId]`)

### 2.1 Hub Garansi & Pengajuan (`/warranties`)
- **Sumber:** `src/app/(customer)/warranties/page.tsx`, `useAfterSales.tsx`, `afterSalesApi.ts`, `WarrantyClaimModal.tsx`, `ClaimProgressTimeline.tsx`, `statusMapper.ts`
- **Query Params:** `?tab=active|submissions|history|expired`, `?caseId=...`, `?type=...`
- **API:** `GET /api/v1/after-sales/warranties?per_page=50`, `GET /api/v1/after-sales/cases?per_page=50`, `POST .../cases`, `POST .../evidence`, `POST .../solutions/{proposalId}/decision`, `POST .../report-issue`, `POST .../confirm-completion` (Port `8008`).
- **Auto-Sync:** Polling tiap **4 detik** saat route aktif & tab terlihat + `BroadcastChannel("servio_after_sales_channel")`.
- **Aturan Bisnis:**
  - **One-Claim-Per-Transaction:** Kartu garansi yang sudah memiliki riwayat klaim atau habis kuota keluar dari Tab `Garansi Aktif` ke `Sedang Diajukan` / `Riwayat Garansi`.
  - **SLA 72 Jam (`response_due_at`):** Jika `response_state === "OVERDUE"` (`isNoResponse`), tombol `"Laporkan ke Dukungan"` terbuka.
  - **Status Utama (`AfterSalesMainStatus`):** `SUBMITTED` → `UNDER_REVIEW` (`AWAITING_CUSTOMER_INFO`, `AWAITING_CUSTOMER_CONSENT`) → `AWAITING_RETURN` → `IN_RESOLUTION` → `COMPLETED` | `REJECTED` | `CANCELLED`.
- **3 Tab & 4 KPI:**
  - KPI klikable: `Garansi Aktif`, `Pengajuan Berjalan`, `Butuh Respon Anda`, `Riwayat Garansi`.
  - **Tab 1 (`Garansi Aktif`):** Filter `ALL | SERVICE | PRODUCT` + search; tombol `Chat Provider/Toko`, `Lihat Detail Pesanan & Ketentuan` (Modal Sertifikat Garansi), `Ajukan Klaim Garansi`.
  - **Tab 2 (`Sedang Diajukan`):** Filter + search; progres bar 4-langkah (Refund) atau 6-langkah (Rework/Replacement); tombol kontekstual (`Setujui Tawaran` / `Tolak Tawaran`, `Laporkan ke Dukungan`, `Konfirmasi Unit Diterima`), `Chat`, `Lihat Detail & Timeline Alur` (Modal 2 dengan `ClaimProgressTimeline` interaktif + form kirim bukti tambahan `additionalEvidenceText` + link tracking GoSend).
  - **Tab 3 (`Riwayat Garansi`):** Filter kategori + sub-filter `ALL | CLAIMED | EXPIRED`.
- **Input `WarrantyClaimModal`:**
  - `claimedQuantity` (`number`, `1..warranty.quantity`, muncul jika qty > 1)
  - `selectedReason` (`select`, wajib, preset `PRODUCT_REASONS` / `SERVICE_REASONS`)
  - `description` (`textarea`, wajib, min **10 karakter**)
  - `chosenSolution` (`"REPLACEMENT" | "REWORK" | "REFUND"`, wajib)
  - `evidencePreviews` (`string[]`, opsional, maks **4 foto** `accept="image/*"`, terisi 1 sample default).

### 2.2 Detail Garansi / Kasus (`/warranties/[warrantyId]`)
- **Sumber:** `src/app/(customer)/warranties/[warrantyId]/page.tsx`, `WarrantyDetailTwoGrid.tsx`, `AfterSalesCaseDetail.tsx`
- **Perilaku:** Resolusi otomatis apakah parameter adalah `caseId`, `warrantyId`, atau `orderId`.
  - Jika punya garansi induk → tampil `WarrantyDetailTwoGrid` (Kolom Kiri sticky: sertifikat & fakta order asli dari `orderBarangApi`/`orderJasaApi`; Kolom Kanan: daftar klaim, SLA 72 jam, `ClaimProgressTimeline`, lightbox foto bukti, modal Unggah Bukti Tambahan, modal Setujui/Tolak Solusi Alternatif, modal Lapor Masalah, konfirmasi selesai).
  - Jika kasus berdiri sendiri tanpa garansi (misal retur barang langsung) → tampil `AfterSalesCaseDetail`: mendukung persetujuan pekerjaan berbayar (`customerApprovePaidWork`), form **Pengiriman Retur Fisik** (`courierNameInput` wajib, `trackingNumberInput`, `claimedFeeInput`, `shippingReceiptRefInput`, `feeProofRefInput`, `customerNotesInput`), rincian ongkir 3 komponen, & rincian refund.

---

## 3. Retur Barang (`/returns`, `/returns/new`, `/returns/[returnId]`)

- **`/returns` (`src/app/(customer)/returns/page.tsx`):** Auto-redirect ke `/warranties?tab=submissions&type=return_product`.
- **`/returns/new` (`src/app/(customer)/returns/new/page.tsx`):**
  - *Scope:* Pengecekan Kelayakan Retur (Tahap 11). Mengajukan retur penuh dilakukan lewat `ProductReturnModal` pada halaman detail order barang (yang memanggil `useAfterSales().submitReturn()` dengan item, `returnQuantity`, `chosenSolution: REFUND|REPLACEMENT`, `selectedReason`, `description` min 10 char, maks 3 foto).
  - **Input Form Kelayakan:** `orderId`, `orderItemId`, `quantity` (`>=1`), `reason` (`DEFECTIVE | DAMAGED | WRONG_ITEM | WRONG_VARIANT | MISSING_ITEM | NOT_AS_DESCRIBED | CUSTOMER_CHANGED_MIND | OTHER`), `conditionClaim` (`DEFECTIVE_MANUFACTURE | DAMAGED_TRANSIT | UNOPENED_SEALED | OPENED_UNUSED | USED`), `customReasonText` (jika `OTHER`), preview `resolutionType` (`EXCHANGE | REFUND`), `hasUnboxingVideo` (`checkbox`).
  - **Output:** Status `ELIGIBLE | PARTIALLY_ELIGIBLE | NOT_ELIGIBLE | REQUIRES_REVIEW | RETURN_WINDOW_EXPIRED`, jendela retur, sisa kuota, syarat bukti fisik, dan banner pengalihan ke garansi jika memenuhi syarat.
- **`/returns/[returnId]` (`src/app/(customer)/returns/[returnId]/page.tsx`):**
  - Status: `REQUESTED | APPROVED | WAITING_RETURN | RETURN_SHIPPED | ITEM_RECEIVED | INSPECTION | RESOLVED | REJECTED`.
  - **Konten & Input:** Alamat Gudang QC (`Salin Alamat`), form input resi pengiriman retur (`courierName` wajib, `trackingNumber` wajib → `POST /api/v1/returns/{id}/ship`), hasil QC, nominal `refundAmount` & status eksekusi Finance.

---

## 4. Komplain & Mediasi (`/complaints/[caseId]`)

- **Sumber:** `src/app/(customer)/complaints/[caseId]/page.tsx`, `useDisputes.ts` *(Status: Mock `MOCK_DISPUTES`)*
- **Status:** `OPEN | IN_MEDIATION | INVESTIGATING | RESOLVED_REWORK | RESOLVED_REFUND | RESOLVED | REJECTED`.
- **Konten & Input:** Detail keluhan & solusi diminta (`FREE_REWORK` / `FULL_REFUND`), timeline diskusi (Pelanggan, Mitra Teknisi, Mediator Servio) + foto bukti, form balasan `responseMessage` (`textarea`), sidebar `"Rekomendasi Putusan CS"` + info escrow, tombol `"Terima Solusi Mediasi"` (`ConfirmationDialog` → `RESOLVED_REWORK`) dan `"Ajukan Banding (Minta Refund Penuh)"`. (*Catatan: tombol `"Tambah Foto Bukti"` belum memiliki handler `onClick`*).

---

## 5. Rating & Ulasan (`/reviews/[orderId]` & `OrderReviewModal`)

- **Sumber:** `src/app/(customer)/reviews/[orderId]/page.tsx`, `src/components/features/afterSales/OrderReviewModal.tsx`
- **API:** `GET /api/v1/after-sales/reviews/my?order_id=...`, `POST /api/v1/after-sales/reviews`
- **Aturan:** 1x submit permanen per pesanan selesai; mendukung multi-target (`PRODUCT`/`SERVICE`, `MERCHANT`/`PROVIDER`, `WORKER` jika jasa & ada teknisi).
- **Mode Tampilan:**
  - **Sudah Diulas (Read-Only):** Kartu `"Ulasan Anda Telah Terverifikasi"`, rating bintang per target, teks ulasan, foto, dan balasan resmi bisnis jika ada.
  - **Belum Diulas (Form):**
    - `/reviews/[orderId]`: default bintang `5`, pilih preset tags cepat (`PRESET_TAGS`), textarea `comment` opsional, maks `3` foto sampel.
    - `OrderReviewModal`: default bintang `0` (wajib pilih `1..5` untuk setiap target), textarea terpisah per item (`itemTexts`), `businessText`, dan `workerText`.

---

## 6. Pusat Dukungan (`/support`), Maintenance (`/maintenance`), Loyalty (`/loyalty`)

### 6.1 Support (`/support`) — *Satu-satunya halaman `(customer)` yang boleh diakses Guest*
- **Sumber:** `src/app/(customer)/support/page.tsx` *(Statis, 4 FAQ hardcoded)*
- **Input:** `searchQuery`, 5 filter kategori (`ALL | PAYMENT | SERVICE | WARRANTY | PRODUCT`), accordion FAQ.
- **Channel Link:** `/contact`, `/chat/conv-order-normal-progress`, `/complaints/disp-901`, `tel:1500789`, `/faq`.

### 6.2 Maintenance Plans (`/maintenance` & `/maintenance/[planId]`)
- **Sumber:** `src/app/(customer)/maintenance/page.tsx`, `[planId]/page.tsx`, `useMaintenancePlans.ts` *(Status: Mock `MOCK_MAINTENANCE_PLANS`, 3 aset)*
- **Status:** `Jatuh Tempo!` (`isOverdue && !isSnoozed`), `Ditunda (Snoozed)`, `Terkontrol Baik`.
- **Interaksi `/maintenance`:** Ringkasan jumlah jatuh tempo + banner peringatan, tombol `"Panggil Teknisi Sekarang"` (`/bookings/new?serviceId=...&assetId=...`), `"Tunda 7 Hari (Snooze)"`, `"Detail →"`.
- **Interaksi & Input `/maintenance/[planId]`:** Select `frequency` (`1 | 3 | 6 | 12` bulan), checkbox `notificationEnabled` *(state lokal saja)*, tombol `"Tunda (Snooze 14 Hari)"`, `"Tandai Selesai Servis Mandiri"`, `"Order Servis Sekarang"`.

### 6.3 Loyalty Wallet & Voucher (`/loyalty`)
- **Sumber:** `src/app/(customer)/loyalty/page.tsx`, `useLoyaltyWallet.ts` *(Status: Mock `MOCK_LOYALTY_WALLET`)*
- **Konten:** Tier member (`BRONZE | SILVER | GOLD | PLATINUM`), saldo `Servio Koin` (`4.250 Poin`), poin akan kedaluwarsa, progress bar ke Platinum (`68%`), form klaim kode promo (`manualCode` auto-uppercase), dan katalog kupon diskon dengan tombol `"Salin Kode"`.

---

## 7. Profil, Buku Alamat (`/profile`, `/profile/addresses`) & Keamanan (`/security`)

### 7.1 Profil & Buku Alamat (`/profile`; `/profile/addresses` auto-redirect ke `/profile`)
- **Sumber:** `src/app/(customer)/profile/page.tsx`, `src/components/identity/AddressCascadingForm.tsx`
- **API:** `GET/PATCH /api/v1/profiles/me`, `POST /api/v1/profiles/me/avatar`, `GET/POST /api/v1/me/addresses`, `PATCH/DELETE /api/v1/me/addresses/{id}`, serta Emsifa API wilayah Indonesia.
- **Konten UI (untuk `isPureCustomer`):**
  - Avatar/inisial, `displayName`, status `"Akun Terverifikasi"`, Account ID, Role, Bio, 6 kotak identitas (Email, Telepon, NIK, status KTP, Gender, Tanggal Lahir), Kontak Darurat opsional, preview e-KTP opsional.
  - Link ke keamanan (`#link-customer-security`) — *Catatan Bug Web: mengarah ke `/customer/security` sedangkan rute aktual adalah `/security`*.
  - Quick links ke `/history` & `/warranties`.
- **Modal Edit Profil:**
  - `avatarFile` (`image/*`, maks `5 MB`, JPEG/JPG/PNG/WEBP)
  - `displayName` (`text`, wajib)
  - `bio` (`textarea`, opsional — *catatan: backend `ProfileOrganizationController` tidak memvalidasi field `bio`*)
  - `gender` (`"MALE" | "FEMALE" | "OTHER"`)
  - `dateOfBirth` (`date`, opsional)
- **Buku Alamat Saya (CRUD Penuh):**
  - Kartu alamat (badge `"Alamat Utama"`, koordinat, tombol `"Jadikan Utama"`, `"Ubah"`, ikon Hapus + Modal Konfirmasi Hapus).
  - **Modal Tambah/Edit Alamat (`maxWidth="4xl"`):**
    - `addrLabel` (`text`, wajib, preset `Rumah | Kantor | Apartemen | Lainnya`)
    - `addrRecipient` (`text`, wajib), `addrPhone` (`text`, wajib)
    - `AddressCascadingForm` (`required=true`, split layout, Emsifa Provinsi→Kota→Kecamatan→Kelurahan, Kode Pos, Jalan, RT/RW, Patokan, tombol `"Gunakan GPS"`, embed Google Maps)
    - `addrIsDefault` (`checkbox`).
    - Backend otomatis menjadikan alamat pertama sebagai default, dan mempromosikan alamat terbaru lain jika default dihapus.

### 7.2 Keamanan Akun (`/security`)
- **Sumber:** `src/app/(customer)/security/page.tsx`, `AuthController.php`
- **Cakupan Fitur:** Hanya **Ubah Kata Sandi**, **Sesi Perangkat Aktif**, dan **Tautan Google SSO** (**TIDAK ada fitur 2FA/TOTP atau PIN transaksi** di web maupun backend).
- **1. Ubah Kata Sandi (`POST /api/v1/auth/password/change`):**
  - Input: `oldPassword` (`required`), `newPassword` (`required`, min `8` karakter), `confirmPassword` (`required`, harus sama).
  - Efek backend: menaikkan `authz_version` dan mencabut semua sesi perangkat **lainnya**.
- **2. Sesi Perangkat Aktif (`GET /api/v1/auth/sessions`, `DELETE .../sessions/{id}`, `POST .../logout-all`):**
  - Menampilkan `device_name`, `created_ip`, `last_seen_at`, badge `"Perangkat Ini"` (`sess.current`).
  - Aksi: `"Cabut Akses"` per perangkat, `"Cabut Semua Sesi Lain"` (konfirmasi `confirm()`).
- **3. Tautan Google SSO (`POST .../google/link/start`, `DELETE .../google/link`):**
  - Tombol `"Hubungkan Akun Google"` & `"Putuskan"`. (*Catatan: endpoint `/auth/google/link*` belum didefinisikan di `identity-service/routes/api.php`*).
