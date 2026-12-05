# 00 — Index & Ringkasan Arsitektur Customer SERVIO (Hasil Analisis `servio_web_13`)

> **Tujuan Dokumen:** Referensi lengkap (*zero-omission*) seluruh fitur, alur (*flow*), halaman, form input/data yang dibutuhkan, konten UI yang ditampilkan, kontrak API/backend, serta catatan *gap* dari proyek web `servio_web_13` untuk kebutuhan perancangan aplikasi mobile Flutter (`servio_mobile`) role **Customer (Pelanggan)**.
> **Constraint:** Analisis murni dari `servio_web_13` (tanpa mengubah kode `servio_web_13` dan belum ada implementasi kode Flutter).

---

## 1. Daftar Dokumen Analisis Customer (`docs/customer/`)

| File | Cakupan Utama |
| :--- | :--- |
| [00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md](./00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md) | Indeks dokumen, Design Tokens, Role & Route Guard, Navigasi Global, Peta Microservice API, dan Inventaris Route |
| [01-SPLASH-LANDING-DAN-NAVIGASI.md](./01-SPLASH-LANDING-DAN-NAVIGASI.md) | Loading/Splash Screen, Landing Page Guest (`/`), Home Customer Terautentikasi (`/`), `LocationPickerModal`, Halaman Info (`/how-it-works`, `/faq`, `/contact`), serta Card Katalog |
| [02-AUTH-LOGIN-DAN-REGISTER-CUSTOMER.md](./02-AUTH-LOGIN-DAN-REGISTER-CUSTOMER.md) | Login (`/auth/login`), Register Customer 3-Langkah (`/auth/register`), Lupa/Reset Password, Invitation, Alamat Cascading (Emsifa + GPS), Validasi Backend `identity-service`, & Batas Registrasi Mitra |
| [03-DISCOVERY-KATALOG-STOREFRONT-DAN-AI.md](./03-DISCOVERY-KATALOG-STOREFRONT-DAN-AI.md) | Kategori, Katalog Jasa & Detail Jasa, Katalog Produk & Detail Produk, Storefront Provider & Merchant, Pencarian Terpadu (`/search`), Diagnosa AI (`/smart-discovery`), Rekomendasi & Favorit |
| [04-BOOKING-DAN-ORDER-JASA.md](./04-BOOKING-DAN-ORDER-JASA.md) | Daftar Booking, Wizard Booking 4-Langkah (`/bookings/new`), Hub Pesanan (`/orders`), Detail Order Jasa (`05B` 25 sub-status + seluruh modal), Live Tracking Teknisi, Quotation, Proof, Completion, Pembayaran Jasa, Logbook |
| [05-CART-CHECKOUT-ORDER-BARANG-DAN-SPAY.md](./05-CART-CHECKOUT-ORDER-BARANG-DAN-SPAY.md) | Keranjang (`/cart`), Multi-Merchant Checkout (`/checkout/products`), Pembayaran Produk (`/payments/products/[paymentId]`), Detail Order Barang (`05A` + 9 modal), Tracking Pengiriman, Dompet Refund S-Pay (`/spay`) |
| [06-CHAT-AFTERSALES-MAINTENANCE-LOYALTY-DAN-PROFILE.md](./06-CHAT-AFTERSALES-MAINTENANCE-LOYALTY-DAN-PROFILE.md) | Realtime Chat (`/chat`, Reverb WS, Kamera), Pusat Garansi & After-Sales (`/warranties`, `/warranties/[id]`), Retur Barang, Komplain/Mediasi, Ulasan, Support, Maintenance Plan, Loyalty, Profil & Buku Alamat, Keamanan Akun |
| [07-GAP-TEMUAN-DAN-CHECKLIST-VERIFIKASI.md](./07-GAP-TEMUAN-DAN-CHECKLIST-VERIFIKASI.md) | Daftar lengkap *gap* / ketidaksesuaian pada web (`servio_web_13`), klasifikasi Live API vs Mock, dan Checklist Verifikasi Kelengkapan Analisis (`[x]`) |

---

## 2. Design Tokens & Identitas Visual Web (Referensi UI Mobile)

Sumber: `src/app/globals.css`, `src/app/layout.tsx`

- **Warna Brand:**
  - `primary`: `#0F4C81` (Deep Servio Blue), `primary-dark`: `#0B3860`, `primary-light`: `#1A64A3`
  - `secondary`: `#F43F5E` (Rose Accent), `secondary-dark`: `#E11D48`, `secondary-light`: `#FB7185`
  - `sky`: `#E0F2FE`, `sky-light`: `#F0F9FF`
  - `ivory`: `#FFF8F1`, `ivory-light`: `#FFFCF9`
  - Brand Gradient: `linear-gradient(135deg, #F43F5E 0%, #0F4C81 100%)`
- **Warna Netral:**
  - `neutral-dark` / `text-primary`: `#172033`
  - `neutral-slate` / `text-secondary`: `#64748B`
  - `neutral-muted`: `#94A3B8`
  - `neutral-disabled`: `#CBD5E1`
  - `neutral-border`: `#E2E8F0`
  - `neutral-subtle`: `#F8FAFC`
  - `neutral-soft`: `#F1F5F9`
- **Warna Semantik Status:**
  - `success`: `#10B981` (subtle: `#ECFDF5`)
  - `warning`: `#F59E0B` (subtle: `#FFFBEB`)
  - `error`: `#EF4444` (subtle: `#FEF2F2`)
  - `info`: `#8B5CF6` (subtle: `#F5F3FF`)
- **Tipografi:**
  - Display / Heading (`h1`–`h6`): `Sora`
  - Body / Sans: `Plus Jakarta Sans`
  - Script Brand Accent: `Satisfy`
- **Radius:** `xs: 6px`, `sm: 8px`, `md: 12px`, `lg: 16px`, `xl: 20px`, `2xl: 24px`, `3xl: 32px`, `pill: 9999px`

---

## 3. Role Guard & Akses Halaman Customer

Sumber: `src/app/(customer)/layout.tsx`, `src/types/auth.ts`, `src/lib/roleNavigation.ts`, `src/proxy.ts`

- **Canonical User Roles (`UserRole`):**
  `CUSTOMER`, `SERVICE_PROVIDER`, `WORKER_TECHNICIAN`, `CUSTOMER_SUPPORT`, `FINANCE_PAYMENT_OPS`, `MERCHANT`, `SUPPLIER`, `ADMIN_OPERATIONS`, `CEO_PRODUCT_OWNER`.
- **Aturan Akses Route Group `(public)`:**
  - Dapat diakses oleh **Guest** maupun user terautentikasi (kecuali `/smart-discovery` yang mewajibkan login sebagai `CUSTOMER`).
- **Aturan Akses Route Group `(customer)`:**
  - **Guest (`isPublicGuest === true`):** Diblokir di semua rute `(customer)` **KECUALI** `/support` (dan `/support/*`). Jika mencoba mengakses rute lain, tampil kartu `"Akses Halaman Dibatasi"` dengan CTA `"Masuk ke Akun SERVIO"` (`/auth/login?returnUrl=...`) dan `"Kembali ke Beranda"` (`/`).
  - **Operational Role (`isOperationalRole(activeRole) && !isPublicGuest`):** Redirect otomatis ke `getRoleDashboard(activeRole)` + layar kunci `"Khusus Akun Pelanggan"` dengan tombol `"Buka Dashboard <Role>"` dan `"Beralih ke Akun Pelanggan"` (`switchRole("CUSTOMER")`).
- **Indikator Loading & Error Global `(customer)`:**
  - `loading.tsx`: Progress pulse bar tipis (`2.5px`) di atas layar dengan gradient `#0F4C81` → `sky-400` → `#F43F5E`.
  - `error.tsx`: Client error boundary menampilkan `<ErrorState title="Gagal Memuat Portal Pelanggan" onRetry={reset} />` + tombol `"Riwayat Pesanan"` (`/orders`).

---

## 4. Peta Microservices Backend yang Terkait Customer

Sumber: `next.config.ts`, `src/lib/servioApi.ts`, `src/lib/orderJasaApi.ts`, `src/lib/orderBarangApi.ts`, `src/lib/financeServiceApi.ts`, `src/lib/afterSalesApi.ts`

| Port | Service | Prefix API Gateway (`/api/v1/*`) | Cakupan Fitur Customer |
| :--- | :--- | :--- | :--- |
| `:8001` | `identity-service` | `/sanctum/*`, `/auth/*`, `/otp/*`, `/identity/*`, `/profiles/*`, `/me/addresses*`, `/invitations/*`, `/notifications*` | Login, Register Customer, OTP, NIK KYC, Profil, Buku Alamat, Sesi Perangkat, Ganti Password |
| `:8002` | `category-service` | `/categories*`, `/subcategories*`, `/brands*` | Pohon kategori Jasa & Produk, subkategori, merek |
| `:8003` | `product-service` | `/products*`, `/shops*`, `/product-compatibilities*` | Katalog produk, detail varian, stok, kompatibilitas, profil toko merchant |
| `:8004` | `service-service` | `/services*`, `/public/services*`, `/public/catalog*`, `/locations/evaluate` | Katalog jasa, detail layanan, storefront provider, evaluasi cakupan lokasi |
| `:8005` | `order-barang-service` | `/order-barang/*`, `/shipments/*` | Keranjang, cek ongkir/delivery, quote checkout, checkout barang, order barang, pembatalan, konfirmasi terima, tracking pengiriman |
| `:8006` | `finance-service` | `/finance/*` | Payment intent, channel pembayaran aktif, sync status pembayaran, kwitansi (receipt), dompet S-Pay, mutasi, refund, rekening bank, pencairan dana (withdrawal) |
| `:8007` | `order-jasa-service` | `/order-jasa/*` | Booking jasa, daftar/detail order jasa, review diagnosa & pemilihan sumber sparepart, ganti metode pembayaran, batalkan order, konfirmasi selesai |
| `:8008` | `after-sales-service` | `/after-sales/*` | Garansi aktif, klaim garansi, retur barang, bukti tambahan, persetujuan solusi alternatif, lapor masalah, ulasan & rating publik/pribadi |
| `:8009` + `:8089` | `chat-service` + Laravel Reverb | `/chat/*` + WebSocket `ws://127.0.0.1:8089` (`chat.{id}`) | Inbox percakapan, inisiasi chat, kirim teks/gambar/kartu konteks, status sent/delivered/read realtime |
| Next.js BFF | AI Diagnosis (`servio_ai_db`) | `/api/ai/diagnose`, `/api/ai/feedback`, `/api/ai/sessions/[id]`, `/api/ai/media/[id]` | Diagnosa keluhan multimodal (teks/foto/video keyframe) dengan rekomendasi jasa & sparepart terhubung katalog |

---

## 5. Inventaris Lengkap Seluruh Halaman (`(public)` + `(customer)`)

Total **61 file halaman/layout/error** pada `servio_web_13` untuk sisi Public & Customer:

- **`(public)` (26 file):**
  1. `layout.tsx`, `error.tsx`, `page.tsx` (`/`)
  2. `auth/login/page.tsx` (`/auth/login`), `login/page.tsx` (`/login` → redirect)
  3. `auth/register/page.tsx` (`/auth/register`), `register/page.tsx` (`/register` → redirect)
  4. `auth/forgot-password/page.tsx` (`/auth/forgot-password`)
  5. `auth/reset-password/page.tsx` (`/auth/reset-password`)
  6. `auth/invitation/page.tsx` (`/auth/invitation`)
  7. `registration/page.tsx` (`/registration` — info mitra bisnis)
  8. `registration/status/page.tsx` (`/registration/status` — tracker pengajuan mitra)
  9. `categories/page.tsx` (`/categories`), `categories/[categoryId]/page.tsx` (`/categories/[categoryId]`)
  10. `services/page.tsx` (`/services`), `services/[serviceId]/page.tsx` (`/services/[serviceId]`)
  11. `products/page.tsx` (`/products`), `products/[productId]/page.tsx` (`/products/[productId]`)
  12. `providers/[providerId]/page.tsx`, `providers/[providerId]/storefront/page.tsx`
  13. `merchants/[merchantId]/page.tsx`, `merchants/[merchantId]/storefront/page.tsx`
  14. `search/page.tsx` (`/search`)
  15. `smart-discovery/page.tsx` (`/smart-discovery`)
  16. `how-it-works/page.tsx` (`/how-it-works`), `faq/page.tsx` (`/faq`), `contact/page.tsx` (`/contact`)

- **`(customer)` (35 file):**
  1. `layout.tsx`, `loading.tsx`, `error.tsx`
  2. `bookings/page.tsx` (`/bookings`), `bookings/new/page.tsx` (`/bookings/new`), `bookings/[bookingId]/page.tsx` (`/bookings/[bookingId]` → redirect)
  3. `orders/page.tsx` (`/orders`), `orders/[orderId]/page.tsx` (`/orders/[orderId]`), `orders/products/[orderId]/page.tsx` (`/orders/products/[orderId]`)
  4. `cart/page.tsx` (`/cart`), `checkout/products/page.tsx` (`/checkout/products`)
  5. `payments/[paymentId]/page.tsx` (`/payments/[paymentId]`), `payments/products/[paymentId]/page.tsx` (`/payments/products/[paymentId]`)
  6. `tracking/service/[orderId]/page.tsx` (`/tracking/service/[orderId]`), `tracking/shipment/[shipmentId]/page.tsx` (`/tracking/shipment/[shipmentId]`)
  7. `quotations/[quotationId]/page.tsx` (`/quotations/[quotationId]`)
  8. `proof/[orderId]/page.tsx` (`/proof/[orderId]`)
  9. `completion/[orderId]/page.tsx` (`/completion/[orderId]`)
  10. `spay/page.tsx` (`/spay`), `history/page.tsx` (`/history`)
  11. `chat/page.tsx` (`/chat`), `chat/[conversationId]/page.tsx` (`/chat/[conversationId]`)
  12. `warranties/page.tsx` (`/warranties`), `warranties/[warrantyId]/page.tsx` (`/warranties/[warrantyId]`)
  13. `returns/page.tsx` (`/returns` → redirect), `returns/new/page.tsx` (`/returns/new`), `returns/[returnId]/page.tsx` (`/returns/[returnId]`)
  14. `complaints/[caseId]/page.tsx` (`/complaints/[caseId]`)
  15. `reviews/[orderId]/page.tsx` (`/reviews/[orderId]`)
  16. `support/page.tsx` (`/support`)
  17. `maintenance/page.tsx` (`/maintenance`), `maintenance/[planId]/page.tsx` (`/maintenance/[planId]`)
  18. `loyalty/page.tsx` (`/loyalty`), `recommendations/page.tsx` (`/recommendations`), `favorites/page.tsx` (`/favorites`)
  19. `profile/page.tsx` (`/profile`), `profile/addresses/page.tsx` (`/profile/addresses` → redirect), `security/page.tsx` (`/security`)
