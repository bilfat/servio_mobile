# 05 — Keranjang, Checkout Produk, Order Barang (05A), Pengiriman & S-Pay

Dokumen ini menganalisis keseluruhan alur pembelian produk/sparepart pelanggan — mulai dari keranjang belanja, multi-merchant checkout, pembayaran produk, detail pesanan barang beserta 9 modalnya, tracking pengiriman, hingga dompet refund **S-Pay**.

---

## 1. Keranjang Belanja (`/cart`)

- **Sumber:** `src/app/(customer)/cart/page.tsx`, `src/features/cart/useCart.ts`
- **API & Persistensi:** `orderBarangApi.customer.getCart|addItem|updateItem|removeItem` (`/api/v1/order-barang/cart*`) + sinkronisasi `localStorage` (`servio_customer_cart_v1` & `servio_selected_cart_items_v1`).
- **Alur & Input:**
  1. Item dikelompokkan dalam `CartStoreGroup[]` per `merchantId`.
  2. Checkbox `"Pilih Semua"`, checkbox per toko, dan checkbox per item.
  3. Stepper kuantitas `-` / `+` (dibatasi `1..stock`, sinkronisasi ke backend dengan debounce `250ms`) & tombol hapus item.
  4. Tombol sticky `"Checkout (N)"` → mengarahkan ke `/checkout/products?from=cart&items=...`.
- **Konten UI:** Kartu per toko (nama toko, thumbnail item, judul, `variantName`, `unitPrice`, info stok, badge layanan terkait jika ada, subtotal per toko), sidebar ringkasan sticky (jumlah item terpilih, total harga, CTA checkout), skeleton loading & empty cart state.

---

## 2. Multi-Merchant Checkout Produk (`/checkout/products`)

- **Sumber:** `src/app/(customer)/checkout/products/page.tsx`, `src/features/checkout/useProductCheckout.ts`
- **API:**
  - `GET /api/v1/me/addresses`, `PATCH /api/v1/me/addresses/{id}` (`profileApi`)
  - `POST /api/v1/order-barang/checkout/quote` (`orderBarangApi.customer.previewQuote`)
  - `GET /api/v1/finance/policies/active-customer-fee` (`financeApi.policies.getActiveCustomerFee`)
  - `GET /api/v1/finance/payment-channels/active?amount_idr=...` (`financeServiceApi.customer.getActiveChannels` — fallback ke `QRIS`, `VA_BCA`, `VA_MANDIRI`, `VA_BRI`, `VA_BNI`, `VA_PERMATA`)
  - `POST /api/v1/order-barang/checkouts` (header `Idempotency-Key`)
  - `POST /api/v1/order-barang/checkouts/{id}/payment-intent`

### Data yang Dibutuhkan & Alur Interaksi
1. **Alamat Pengiriman (Wajib):** Mengambil alamat utama pelanggan (`addressId`, koordinat, penerima, telepon, alamat jalan, kota). Klik ubah membuka **Modal Pilih Alamat** untuk ganti alamat atau edit koordinat/detail (`profileApi.updateAddress`).
2. **Kartu Per Merchant:** Menampilkan daftar item, kalkulasi ongkir berbasis jarak (`MERCHANT_DELIVERY` / `GOSEND`), serta input opsional `merchantNotes[merchantId]` (catatan untuk penjual).
3. **Metode Pembayaran (`selectedChannelCode`, Wajib):** Memilih channel aktif dari `financeServiceApi`.
4. **Ringkasan Biaya:** Subtotal barang, total ongkos kirim, biaya layanan pelanggan (`activeCustomerFee`), biaya payment gateway, pajak, dan Grand Total.
5. **Submit (`Buat Pesanan & Bayar`):** Membuat `CheckoutGroup` + Payment Intent → membersihkan item yang di-checkout dari keranjang (`clearCheckedOutItems`) → redirect ke `/payments/products/${checkoutGroupId}?from=checkout`.

---

## 3. Pembayaran Produk Multi-Merchant (`/payments/products/[paymentId]`)

- **Sumber:** `src/app/(customer)/payments/products/[paymentId]/page.tsx`
- **Status Pembayaran:** `PENDING | PAID | EXPIRED | CANCELLED | FAILED` (auto-polling setiap **6 detik** saat `PENDING`/`UNPAID`).
- **API:** `orderBarangApi.customer.getCheckout|getCheckoutPayment|createPaymentIntent|cancelUnpaidCheckout`, `financeServiceApi.customer.getPayment|syncPaymentStatus|getActiveChannels`.
- **Alur & Konten UI:**
  1. Jika belum ada payment intent, otomatis membuat intent default `QRIS`.
  2. **Tampilan Menunggu Pembayaran (2 Kolom):**
     - Countdown ganda: batas waktu checkout **6 jam** & masa berlaku QRIS/channel.
     - Panel instruksi bayar: QR Code `QRIS` (+ tombol regenerate QR), Nomor Virtual Account + tombol salin, atau `SERVIO_MANDIRI_BILL` (biller code & bill key).
     - Ringkasan alokasi per merchant, daftar item, dan rincian biaya.
  3. **Aksi Pengguna:**
     - `"Ganti Metode Pembayaran"` → modal pemilihan ulang `activeChannels`.
     - `"Cek Status Pembayaran"` → memanggil `syncPaymentStatus(paymentId)`.
     - `"Batalkan Pesanan"` → modal batal → `cancelUnpaidCheckout` → redirect ke `/orders?tab=cancelled`.
  4. **Tampilan `PAID`:** Layar konfirmasi berhasil + tautan detail pesanan & kwitansi.

---

## 4. Detail Order Barang `05A` (`/orders/products/[orderId]`)

- **Sumber:** `src/app/(customer)/orders/products/[orderId]/page.tsx`, `src/features/order-barang/components/CustomerOrderCard.tsx`, `CustomerOrderModals.tsx`, `useOrderBarang.ts`, `src/lib/orderBarangApi.ts`
- **Canonical Status (`CanonicalOrderStatus`):**
  `CREATED` → `PAYMENT_PENDING` → `CONFIRMED` → `PROCESSING` → `PACKED` → `DELIVERING` → `DELIVERED` → `COMPLETED` | `CANCELLED`.
- **Aturan Otomatis & Pembatalan per Status:**
  - `CREATED` / `PAYMENT_PENDING`: Batas bayar **6 jam** (`createdAt + 6h`); lewat batas tampil sebagai `CANCELLED` (`EXPIRED`). Pembatalan via `CancelUnpaidCheckoutModal` membatalkan seluruh `CheckoutGroup` (`POST /order-barang/checkouts/{checkoutGroupId}/cancel-unpaid`).
  - `CONFIRMED`: Pembatalan langsung 100% refund via `CancelConfirmedModal` (`POST /order-barang/orders/{id}/cancel`).
  - `PROCESSING`: Pengajuan batal ke merchant (SLA persetujuan **12 jam operasional**) via `RequestCancellationModal` (`POST /order-barang/orders/{id}/cancellation-requests`).
  - `PACKED` ke atas: Pembatalan ditutup.
  - `DELIVERED`: Pelanggan konfirmasi penerimaan via `ConfirmDeliveredModal` (`POST /order-barang/orders/{id}/confirm-received`) atau auto-complete dalam **48 jam** (`deliveredAt + 48h`), atau ajukan retur/klaim garansi.

### 9 Modal yang Terintegrasi di Order Barang
1. `CancelUnpaidCheckoutModal` (pilihan/teks alasan batal sebelum bayar)
2. `CancelConfirmedModal` (alasan + catatan pembatalan langsung)
3. `RequestCancellationModal` (alasan + catatan pengajuan pembatalan saat diproses)
4. `ConfirmDeliveredModal` (konfirmasi penerimaan barang)
5. `ReceiptModal` (`GET /finance/payments/{id}/receipt`)
6. `TrackingModal` (checkpoint pengiriman + link ke `/tracking/shipment/${shipmentId}`)
7. `ProductReturnModal` (ajukan retur/refund via `afterSalesApi`)
8. `WarrantyClaimModal` (ajukan klaim garansi produk via `afterSalesApi`)
9. `OrderReviewModal` (ulasan & rating produk/toko saat `COMPLETED`)

- **Konten UI Tambahan:** Timer 6 jam belum bayar, timeline horizontal animasi, kartu alamat pengiriman, daftar produk per toko, blok info pengiriman (`GoSend` vs `Kurir Toko`, nama kurir, telepon, resi, jarak), **Proof of Delivery (POD) 4-foto + Lightbox Viewer**, rincian harga penuh (`itemsSubtotal`, `shippingFee`, `customerServiceFee`, `customerTax`, `totalAmount`), dan banner status refund (`refundStatus`, `refundAmount`).

---

## 5. Tracking Pengiriman (`/tracking/shipment/[shipmentId]`)

- **Sumber:** `src/app/(customer)/tracking/shipment/[shipmentId]/page.tsx`
- **API:** `GET /api/v1/shipments/${shipmentId}/tracking` (`shipmentsApi.getTracking`)
- **Konten UI:** Nama/metode kurir, nomor resi/tracking, badge status terkini, kartu POD jika sudah tiba (nama penerima, referensi bukti foto, catatan, waktu tiba), timeline riwayat manifest kronologis, skeleton loading & fallback error/empty.

---

## 6. Dompet Refund S-Pay (`/spay`)

- **Sumber:** `src/app/(customer)/spay/page.tsx` → `<CustomerSPayView />` (`src/components/features/spay/CustomerSPayView.tsx`), `src/lib/financeServiceApi.ts`, `src/types/spay.ts`
- **Prinsip Bisnis Penting (Refund-Only Ledger):**
  - `source_label: "REFUND_ONLY"`, `is_wallet_payment_enabled: false`.
  - **S-Pay Customer TIDAK bisa di-top-up dan TIDAK bisa dipakai membayar checkout.** Fungsinya khusus menampung dana refund dari pembatalan pesanan atau klaim After-Sales, serta mencairkannya (`>= Rp 20.000`) ke rekening bank terverifikasi.
- **API Live Finance 06 (5 panggilan paralel `Promise.allSettled` saat mount & Refresh):**
  - `GET /finance/spay/me` (`CustomerSPayAccount`)
  - `GET /finance/me/refunds` (`CustomerRefundItem[]`)
  - `GET /finance/spay/me/movements` (`SPayMovementEntity[]`)
  - `GET /finance/bank-destinations?owner_type=CUSTOMER` (`BankDestinationEntity[]`)
  - `GET /finance/withdrawals` (`WithdrawalRequestEntity[]`)

### 6.1 Tab & Konten UI `/spay`
- **Header & KPI:** Banner disclaimer refund-only + tombol `Refresh`, tombol `Kembali ke Beranda` (`/`), `Saldo Refund Tersedia` (`available_idr`) + toggle sembunyikan saldo + info `withdrawal_locked_idr`, tombol `Tambah Rekening` & `Cairkan Refund` (aktif jika `availableBalance >= 20000`), serta 3 KPI Card (`Saldo Dapat Ditarik`, `Refund Dalam Proses`, `Rekening Terdaftar`).
- **4 Tab:**
  1. `REFUNDS` (`Riwayat Refund`): status `PENDING | PROCESSING | SUCCEEDED | FAILED | REVERSED`, sumber `AFTER_SALES_07` vs Pembatalan Order; klik membuka **Modal Detail Refund** (timeline Finance 06 + link ke `/warranties?tab=submissions` atau `/orders/products/${merchant_order_id}`).
  2. `MOVEMENTS` (`Riwayat Mutasi Saldo`): daftar kredit/debit (`+/- amount_idr`) beserta `balance_after_idr`.
  3. `BANKS` (`Rekening Bank`): status `PENDING_VERIFICATION | VERIFIED | REJECTED | PENDING` + tombol inline `Verifikasi Rekening` (`POST /finance/bank-destinations/{id}/verify-demo`).
  4. `WITHDRAWALS` (`Riwayat Pencairan`): status `REQUESTED | PROCESSING | SUCCEEDED | FAILED | REJECTED` dengan rincian biaya transfer BI-FAST & nominal bersih.

### 6.2 Input Form Modal di `/spay`
1. **Modal Tambah Rekening (`Add Bank Modal`):**
   - `bankName` (`select`, wajib, default `"BCA"`, opsi: `BCA | MANDIRI | BRI | BNI | CIMB | BSI | PERMATA`)
   - `accountNumber` (`text`, wajib, hanya digit `replace(/\D/g, "")`)
   - `accountHolderName` (`text`, wajib, non-empty)
   - Submit: `POST /finance/bank-destinations` lalu otomatis `POST /finance/bank-destinations/{id}/verify-demo` (mode demo).
2. **Modal Pencairan Dana (`Withdraw Modal` — Alur 2 Tahap):**
   - `withdrawAmount` (`number`, wajib, min `20000`, maks `availableBalance`, default `"20000"`, plus quick chips `20000`, `50000`, `100000`, `Tarik Semua`).
   - `selectedBankId` (radio card rekening berstatus `VERIFIED`, wajib).
   - **Tahap 1:** Klik `"Hitung Estimasi Biaya Transfer"` → `POST /finance/withdrawals/quote` (menampilkan biaya transfer BI-FAST & dana bersih diterima).
   - **Tahap 2:** Tombol `"Ajukan Pencairan Dana"` aktif setelah quote dihitung → `POST /finance/withdrawals` (dengan `step_up_reference: "DEMO_STEP_UP_VERIFIED"`, `bank_details_confirmed: true`).
