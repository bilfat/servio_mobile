# 07 — Temuan Gap, Klasifikasi API vs Mock & Checklist Verifikasi

Dokumen ini merangkum seluruh ketidaksesuaian (*bug/gap*) pada implementasi web `servio_web_13` yang wajib diperhatikan saat merancang aplikasi mobile Flutter, memisahkan fitur yang sudah Live API vs Mock, serta menyediakan checklist verifikasi akhir.

---

## 1. Daftar Ketidaksesuaian & Catatan Penting dari `servio_web_13`

1. **Link Route `/customer/*` yang Keliru di Web:**
   - `(customer)` adalah Next.js Route Group yang tidak muncul di URL. Namun beberapa link di web masih mengarah ke `/customer/...`:
     - `profile/page.tsx` → `href="/customer/security"` (route aktual: `/security`)
     - `bookings/new/page.tsx` → link kelola alamat ke `/customer/profile?tab=address` (route aktual: `/profile`)
     - `ServiceOrderDetailLayout.tsx` → link refund mengarah ke `/customer/spay` (route aktual: `/spay`)
   - `Navbar.tsx` dropdown profil memiliki item `Pengaturan` ke `/settings`, padahal halaman `/settings` belum ada di `src/app/`.
2. **Alur Lupa Password di `/auth/login` vs `/auth/forgot-password`:**
   - Modal inline di `/auth/login` mengharapkan `res.data.token` langsung dari `forgotPassword`, padahal backend `AuthController@forgotPassword` selalu mengembalikan HTTP 202 anti-enumerasi tanpa token. Alur yang sinkron dengan backend adalah **OTP 4 langkah di `/auth/forgot-password`** (`forgotPassword` → `verifyPasswordResetOtp` → `resetPassword`).
3. **Register Customer — Status `VERIFICATION_REQUIRED` saat NIK Dilewati:**
   - Pada `/auth/register`, NIK & KTP di Langkah 2 bersifat opsional. `AuthController@register` mengabaikan `nik`/`ktpFile` saat register awal, dan `OtpKycController@verifyChallenge` hanya mengubah `User.status` menjadi `'ACTIVE'` jika `UserNikRecord` sudah ada. Akibatnya, customer yang melewati NIK tetap berstatus `VERIFICATION_REQUIRED` setelah verifikasi OTP. (Catatan untuk desain mobile: putuskan apakah NIK diwajibkan, atau sinkronkan aturan aktivasi akun).
4. **Register Customer — `challenge_id` & `debugOtp`:**
   - `AuthController@register` mengembalikan `verification.id` sebagai UUID acak (bukan ID `OtpChallenge`) dan tidak mengirim `debugOtp`, sehingga verifikasi OTP mengandalkan endpoint fallback `/auth/verification/verify` dengan `identifier`.
5. **Google OAuth & Google Link SSO:**
   - Tombol Google di `/auth/login` dan `/auth/register` menampilkan notice belum terkonfigurasi. Endpoint `/auth/google/link/start` & `DELETE /auth/google/link` di `/security` belum terdaftar di `identity-service/routes/api.php`.
6. **Badge & Data Statis/Placeholder di Halaman Live:**
   - `Navbar.tsx`: badge angka `"2"` pada menu `Chat` di-hardcode.
   - `/products/[productId]`: baris ringkasan atas di hero (`"4.9 • 48+ Ulasan Pelanggan • Terjual 120+ unit"`) masih teks statis, sedangkan bagian ulasan di bawah sudah Live API.
   - `/services/[serviceId]`: tombol `"Simpan ke Favorit"` (`isFavorited`) hanya state lokal React; jam operasional fallback `"08:00 - 18:00 WIB"` & `142` completed jobs.
   - `/providers/[providerId]` & `/merchants/[merchantId]/storefront`: modal `"Hubungi Toko"` menampilkan nomor WhatsApp hardcoded (`+62 816-3344-556` & `+62 812-8899-7711`).
   - `/chat`: 4 tab filter inbox (`ALL | ORDER | CATALOG | WARRANTY`) mengubah state aktif tab, namun daftar inbox baru memfilter berdasarkan `searchQuery`. Ikon telepon & menu 3-titik di header room chat belum memiliki aksi.
   - `/profile`: modal Edit Profil mengirim field `bio`, namun `ProfileOrganizationController::updateMyProfile` di backend belum memvalidasi/menyimpan `bio`.
   - `/security` & Backend: **Tidak ada 2FA / PIN transaksi** untuk customer maupun S-Pay.

---

## 2. Pemetaan Status Backend: Live API vs Mock / Legacy

### A. Sudah Terhubung Live Microservices / BFF Database
- **Auth, Profil, Alamat, Keamanan:** `/auth/login`, `/auth/register`, `/auth/forgot-password`, `/auth/reset-password`, `/profile`, `/security` (`identity-service` `:8001` + Emsifa API)
- **Discovery & Katalog:** `/`, `/categories`, `/categories/[categoryId]`, `/services`, `/services/[serviceId]`, `/products`, `/products/[productId]`, `/providers/[providerId]`, `/merchants/[merchantId]/storefront` (`category-service` `:8002`, `product-service` `:8003`, `service-service` `:8004`, `after-sales-service` `:8008`)
- **AI Diagnosa Penuh:** `/smart-discovery` (Next.js `/api/ai/*` + `servio_ai_db` + `:8003`/`:8004`)
- **Booking & Order Jasa 05B:** `/bookings`, `/bookings/new`, `/orders`, `/orders/[orderId]` (05B), `/tracking/service/[orderId]` (`order-jasa-service` `:8007`, `finance-service` `:8006`)
- **Cart, Checkout, Order Barang 05A & Tracking:** `/cart`, `/checkout/products`, `/payments/products/[paymentId]`, `/orders/products/[orderId]`, `/tracking/shipment/[shipmentId]` (`order-barang-service` `:8005`, `finance-service` `:8006`)
- **Dompet Refund S-Pay:** `/spay` (`finance-service` `:8006`)
- **Chat Realtime:** `/chat` (`chat-service` `:8009` + Reverb WS `:8089`)
- **Garansi, Klaim & Ulasan:** `/warranties`, `/warranties/[warrantyId]`, `/reviews/[orderId]` (`after-sales-service` `:8008`)

### B. Masih Mock / Simulasi / Legacy di Web
- **Landing AI Sandbox (`/#uji-diagnosa-ai`):** Rule-based client-side `analyzeSymptom` + 250ms delay
- **`/search` tab Mitra Bengkel (`useProviders`):** `MOCK_PROVIDERS`
- **`/contact` Submit Tiket:** Simulasi `setTimeout` 900ms menghasilkan nomor tiket acak
- **`/faq`, `/how-it-works`, `/support`:** Data statis lokal
- **`/recommendations` & `/favorites`:** `INITIAL_RECOMMENDATIONS` & `INITIAL_FAVORITES` (lokal)
- **`/history`:** `MOCK_SERVICE_LOGS` (ekspor PDF hanya Toast simulasi)
- **`/maintenance` & `/maintenance/[planId]`:** `MOCK_MAINTENANCE_PLANS` (preferensi interval & notifikasi lokal)
- **`/loyalty`:** `MOCK_LOYALTY_WALLET`
- **`/quotations/[quotationId]`, `/proof/[orderId]`, `/completion/[orderId]`, `/payments/[paymentId]`:** Mock/Legacy (`MOCK_QUOTATIONS`, `MOCK_PROOFS`, `useServiceOrder`, simulasi cek bayar 1,2s)
- **`/complaints/[caseId]`:** `MOCK_DISPUTES`
- **`/chat/[conversationId]`:** `MOCK_CHAT_THREADS`
- **`/returns/new` & `/returns/[returnId]`:** `returnsApi` melewati fallback mock `apiFetch` di `servioApi.ts` (sementara submit retur sesungguhnya pada order barang memakai `ProductReturnModal` → `afterSalesApi` live).

---

## 3. Checklist Verifikasi Kelengkapan Analisis Customer (`Cross-Check`)

Semua item di bawah telah diverifikasi terhadap file sumber aktual di `d:\website latihan\servio\servio_web_13` dan dicatat ke dalam `d:\website latihan\servio\servio_mobile\docs\customer\`:

- [x] **Shell, Splash, Guard & Navigasi Global** (`ServioLoadingScreen`, `AppShell`, `Navbar`, `BottomNav`, `Footer`, `LocationPickerModal`, `(customer)/layout.tsx`, `loading.tsx`, `error.tsx`) → tercatat di `00` & `01`
- [x] **Landing Page Guest & Customer Home** (`/`, `GuestHomeView`, `CustomerHomeView`, `AnimatedServiceJourney`, `CustomerFeaturesBento`, `AiDiagnosticSandbox`, `ServiceCard`, `ProductCard`, `ProviderCard`) → tercatat di `01`
- [x] **Halaman Informasi Publik** (`/how-it-works`, `/faq`, `/contact`) → tercatat di `01`
- [x] **Autentikasi & Registrasi Khusus Customer** (`/auth/login`, `/login`, `/auth/register`, `/register`, `/auth/forgot-password`, `/auth/reset-password`, `/auth/invitation`, `/registration`, `/registration/status`, `AddressCascadingForm`, validasi Laravel `identity-service`) → tercatat di `02`
- [x] **Discovery, Katalog, Storefront & AI** (`/categories`, `/categories/[categoryId]`, `/services`, `/services/[serviceId]`, `/products`, `/products/[productId]`, `/providers/[providerId]`, `/providers/[providerId]/storefront`, `/merchants/[merchantId]`, `/merchants/[merchantId]/storefront`, `/search`, `/smart-discovery`, `/recommendations`, `/favorites`) → tercatat di `03`
- [x] **Booking & Order Jasa `05B`** (`/bookings`, `/bookings/new`, `/bookings/[bookingId]`, `/orders`, `/orders/[orderId]`, 25 sub-status, semua modal `05B`, `/tracking/service/[orderId]`, `/quotations/[quotationId]`, `/proof/[orderId]`, `/completion/[orderId]`, `/payments/[paymentId]`, `/history`) → tercatat di `04`
- [x] **Cart, Checkout, Order Barang `05A`, Shipment & S-Pay** (`/cart`, `/checkout/products`, `/payments/products/[paymentId]`, `/orders/products/[orderId]` + 9 modal, `/tracking/shipment/[shipmentId]`, `/spay`) → tercatat di `05`
- [x] **Chat Realtime & Legacy** (`/chat`, `/chat/[conversationId]`, `UniversalChatView`, `CameraCaptureModal`, Reverb WS, 6 context cards) → tercatat di `06`
- [x] **After-Sales, Maintenance, Loyalty, Profil & Keamanan** (`/warranties`, `/warranties/[warrantyId]`, `/returns`, `/returns/new`, `/returns/[returnId]`, `/complaints/[caseId]`, `/reviews/[orderId]`, `/support`, `/maintenance`, `/maintenance/[planId]`, `/loyalty`, `/profile`, `/profile/addresses`, `/security`) → tercatat di `06`
- [x] **Semua Gap, Discrepancy, & Pemetaan Live API vs Mock** → tercatat di `07`
- [x] **Verifikasi Integritas Workspace**: Tidak ada perubahan sedikit pun pada `servio_web_13` dan belum ada implementasi kode pada `servio_mobile`.
