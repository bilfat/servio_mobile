# Rencana Implementasi Integrasi Backend Mobile (`servio_mobile`) ↔ Microservices (`servio_web_13`)

Dokumen ini menjadi acuan resmi ruang lingkup fitur, keputusan arsitektur, pemetaan microservice, serta tahapan pengerjaan integrasi backend untuk **Login (Customer & Worker)**, **Register Customer**, dan **Seluruh Fitur Customer** pada aplikasi Flutter `servio_mobile`.

---

## 1. Keputusan Arsitektur & Standar Integrasi

1. **Pola Koneksi API (`routes/api.php` + Bearer Token):**
   - Mobile berkomunikasi langsung ke masing-masing microservice melalui endpoint `routes/api.php` (sudah tersedia di seluruh microservice `servio_web_13`).
   - Seluruh request terautentikasi dari mobile menggunakan header `Authorization: Bearer <token>` hasil `POST /api/v1/auth/login` (tanpa menanam `X-Gateway-Key` atau cookie browser di aplikasi mobile).
   - Microservice yang belum mendukung fallback `Bearer` token introspection (`:8005`, `:8007`, `:8008`, `:8009`, serta fallback `:8002`) akan ditambahkan validasi sesi ke `identity-service` (`POST /internal/v1/auth/sessions/introspect`).
2. **Alur Login 1-Pintu (Customer & Worker):**
   - Saat klik **Masuk**, mobile memanggil `POST /api/v1/auth/login` (`:8001`).
   - Mobile membaca `activeRole.code` / `role` dari respons backend:
     - `CUSTOMER` → masuk ke halaman Home Customer (`/`).
     - `WORKER_TECHNICIAN` → masuk ke Dashboard Worker (`/worker/dashboard`).
     - Role selain `CUSTOMER` dan `WORKER_TECHNICIAN` → ditolak dengan informasi agar mengakses portal website.
3. **Alur Register Customer Ringkas + Brevo OTP + Profile Completion:**
   - Registrasi hanya meminta data akun dasar (`fullName`, `email`, `phone`, `password`, `password_confirmation`) tanpa mewajibkan NIK/e-KTP/alamat pada saat mendaftar.
   - Kode OTP dikirim ke email melalui **Brevo API** (`BrevoService` di `identity-service` `:8001`).
   - Backend `OtpKycController@verifyChallenge` disesuaikan agar akun `CUSTOMER` langsung berstatus `ACTIVE` setelah OTP terverifikasi (tanpa menunggu `UserNikRecord`), dan `AuthController@register` mengembalikan `challenge_id` yang sebenarnya.
   - Kelengkapan data diri (biodata, avatar, NIK 16 digit *write-once*, dan buku alamat) diisi setelah registrasi berhasil melalui menu **Profile**.
4. **Dropdown Wilayah Indonesia:**
   - Disamakan dengan website (`AddressCascadingForm.tsx`), yaitu langsung mengambil data Provinsi → Kota/Kabupaten → Kecamatan → Kelurahan dari API publik **Emsifa** (`https://www.emsifa.com/api-wilayah-indonesia/api/...`).
5. **Microservice Baru untuk Notifikasi:**
   - Dibuat 1 microservice baru **`notification-service` (Port `8010`)** dengan database terpisah (`servio_notification_db`) dan didaftarkan ke script operasional (`start-microservices-background.ps1`, `status-microservices.ps1`, `stop-microservices.ps1`).

---

## 2. Daftar Fitur yang AKAN Disambungkan & Diimplementasikan Backend-nya

### A. Fitur dengan Microservice Eksisting

| No | Fitur Customer / Auth | Screen Mobile (`servio_mobile`) | Target Microservice & Port | Ketergantungan S2S / Eksternal |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Login 1-Pintu (Customer & Worker)** | `LoginScreen` (`/auth/login`) | `identity-service` (`:8001`) | — |
| 2 | **Register Customer & Verifikasi OTP** | `RegisterCustomerScreen` (`/auth/register`) | `identity-service` (`:8001`) | **Brevo REST API** (kirim email OTP) |
| 3 | **Lupa & Reset Kata Sandi** | `ForgotPasswordScreen`, `ResetPasswordScreen` | `identity-service` (`:8001`) | **Brevo REST API** (OTP `PASSWORD_RESET`) |
| 4 | **Aktivasi Undangan Worker** | `WorkerInvitationScreen`, `WorkerQuickActivateScreen` | `identity-service` (`:8001`) | — |
| 5 | **Profile, Biodata, Avatar & NIK** | `ProfileDetailScreen`, `EditProfileSheet`, `_CompleteNikSheet` | `identity-service` (`:8001`) | — |
| 6 | **Buku Alamat Customer** | `AddressBookSection`, `AddressCascadingForm`, `LocationPickerSheet` | `identity-service` (`:8001`) | **Emsifa Wilayah API** (Provinsi–Kelurahan) |
| 7 | **Keamanan & Sesi Perangkat** | `SecurityScreen` (`/security`) | `identity-service` (`:8001`) | *(Kecuali Google SSO tidak disambungkan)* |
| 8 | **Kategori, Produk, Jasa & Storefront** | `CategoriesScreen`, `ServicesCatalogScreen`, `ServiceDetailScreen`, `ProductsCatalogScreen`, `ProductDetailScreen`, `ProviderStorefrontScreen`, `MerchantStorefrontScreen`, `UnifiedSearchScreen` | `category-service` (`:8002`), `product-service` (`:8003`), `service-service` (`:8004`), `after-sales-service` (`:8008` rating & ulasan), `order-barang-service` (`:8005` cek ongkir publik) | S2S `:8003`/`:8004` → `:8001` & `:8002` |
| 9 | **Tanya AI (Smart Discovery)** | `AiDiscoveryTab` (`/smart-discovery`) | Next.js BFF `/api/ai/*` (`servio_web_13`) | **Gemini API**, `:8003` `product`, `:8004` `service` |
| 10 | **Keranjang, Checkout & Order Barang (05A)** | `CartScreen`, `ProductCheckoutScreen`, `ProductOrderDetailScreen`, `ShipmentTrackingScreen` *(tanpa live peta GPS)*, `OrdersHubTab` | `order-barang-service` (`:8005`), `finance-service` (`:8006`) | `:8005` → `:8001` (alamat & origin), `:8003` (stok), `:8006` (fee & payment intent), `:8008` (garansi barang) |
| 11 | **Booking & Order Jasa (05B)** | `BookingsListScreen`, `BookingWizardScreen`, `ServiceOrderDetailScreen`, `LiveServiceTrackingScreen` *(tanpa live peta GPS)*, `QuotationReviewScreen`, `ProofReviewScreen`, `ServiceCompletionScreen`, `OrdersHubTab` | `order-jasa-service` (`:8007`), `service-service` (`:8004`), `finance-service` (`:8006`) | `:8007` → `:8004` (offering), `:8001` (alamat), `:8006` (payment, refund, hold 120 jam), `:8008` (garansi jasa) |
| 12 | **Pembayaran & S-Pay Wallet (`REFUND_ONLY`)** | `ProductPaymentScreen`, `ServicePaymentScreen`, `SPayWalletScreen` | `finance-service` (`:8006`) | **Midtrans Core API**, **Brevo** (struk bayar), callback ke `:8005` & `:8007` |
| 13 | **After-Sales (Garansi, Retur/Klaim & Review)** | `WarrantiesHubScreen`, `WarrantyDetailScreen`, `ReturnEligibilityScreen`, `ReturnDetailScreen`, `OrderReviewScreen` | `after-sales-service` (`:8008`) | `:8008` ↔ `:8005` (replacement/sync), `:8007` (rework/sync), `:8006` (refund), `:8001` |
| 14 | **Chat Real-Time** | `ChatInboxScreen`, `ChatRoomScreen`, `CameraCaptureSheet` | `chat-service` (`:8009`) + **Laravel Reverb** (`:8089`) | — |

### B. 4 Fitur Baru yang AKAN Dibuatkan Backend-nya

| No | Fitur Baru | Screen Mobile | Rencana Lokasi Backend | Cakupan Implementasi |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Favorit** | `FavoritesScreen` (`/favorites`) | `api.php` (disimpan di database backend untuk layanan/produk/mitra favorit) | Simpan, hapus, dan daftar favorit per `customer_id`. |
| 2 | **Buku Logbook Servis** | `ServiceLogbookScreen` (`/history`) | `order-jasa-service` (`:8007`) | Endpoint riwayat servis `COMPLETED` per aset/order beserta detail pekerjaan, teknisi, biaya, dan sparepart terpasang (`diagnosisVersions.partItems`). |
| 3 | **Rekomendasi Pintar** | `RecommendationsScreen` (`/recommendations`) | Server Next.js (`servio_web_13` memakai `GEMINI_API_KEY` yang ada) / proxy ke katalog `:8003` & `:8004` | Analisis konteks riwayat order & layanan untuk menghasilkan rekomendasi perawatan pintar + kartu layanan relevan. |
| 4 | **Notifikasi Pelanggan** | `CustomerNotificationsScreen` (`/notifications`) | **Microservice baru `notification-service` (`:8010`)** (`servio_notification_db`) | Daftar notifikasi per kategori (`ORDER`, `PAYMENT`, `WARRANTY`, `CHAT`, `SYSTEM`), unread count, mark-as-read / mark-all-read, serta internal S2S endpoint untuk menerima event dari `:8005`, `:8006`, `:8007`, `:8008`, `:8009`. |

---

## 3. Daftar Fitur yang TIDAK Diimplementasikan Backend-nya

### A. Dihapus dari Implementasi
1. **Live Peta GPS Teknisi & Kurir** (`LiveServiceTrackingScreen` / `ShipmentTrackingScreen` tampilan peta live):
   - Bagian live peta GPS dihapus karena pelacakan koordinat real-time teknisi/kurir belum tersedia di backend. Halaman pelacakan tetap dipertahankan untuk menampilkan **status terkini dan timeline progres** dari `:8005` / `:8007`.

### B. Tetap Mock / Statis di Frontend (Belum Ada Backend-nya)
1. **Google SSO Login** (`loginWithGoogleSimulation` di `LoginScreen` & toggle link Google di `SecurityScreen`):
   - Tidak disambungkan ke backend (`identity-service` belum memiliki endpoint Google OAuth).
2. **Mediasi Sengketa 3-Pihak** (`ComplaintMediationScreen` / `/complaints/:caseId`):
   - Tetap mock frontend / tidak dibuat backend khusus mediasi CS 3-pihak. *(Pelaporan kendala order jasa tetap memakai `POST /api/v1/order-jasa/orders/{id}/issues` di `:8007`, dan klaim garansi/retur tetap memakai `POST /api/v1/after-sales/cases` di `:8008`).*
3. **Pusat Bantuan / Help Center** (`SupportHubScreen`, `FaqScreen`, `HowItWorksScreen`, `ContactUsScreen`):
   - Tetap konten statis di frontend (belum ada backend CMS FAQ atau ticketing support).
4. **Dompet Loyalitas, Poin & Voucher** (`LoyaltyWalletScreen` / `/loyalty`):
   - Tetap mock frontend (belum ada tabel/service poin, tier membership, maupun voucher promo).
5. **Pemeliharaan Berkala / Maintenance Plan** (`MaintenanceListScreen`, `MaintenanceDetailScreen` / `/maintenance`):
   - Tetap mock frontend (belum ada backend penjadwalan & snooze perawatan berkala).

---

## 4. Roadmap Pengerjaan Bertahap

| Tahap | Fokus Pengerjaan | Komponen Backend (`servio_web_13`) | Komponen Mobile (`servio_mobile`) |
| :---: | :--- | :--- | :--- |
| **Tahap 1** | **Auth, Brevo OTP & Profile Completion** | • Perbaiki `AuthController@register` (`challenge_id` asli) & `OtpKycController@verifyChallenge` (`CUSTOMER` langsung `ACTIVE` setelah OTP).<br>• Pastikan `Bearer` introspection siap di `:8002`, `:8005`, `:8007`, `:8008`, `:8009`. | • Tambah HTTP client (`http`/`dio`) + secure token storage.<br>• Hubungkan `LoginScreen` (deteksi `CUSTOMER` vs `WORKER_TECHNICIAN`), `RegisterCustomerScreen` (2-step + Brevo OTP), `ForgotPasswordScreen`/`ResetPasswordScreen`, `WorkerInvitationScreen`.<br>• Hubungkan `ProfileDetailScreen`, `EditProfileSheet`, `_CompleteNikSheet`, `AddressBookSection` (+ **Emsifa API**), & `SecurityScreen` (kecuali Google SSO). |
| **Tahap 2** | **Discovery, AI Diagnosis, Favorit & Rekomendasi Pintar** | • Buat backend endpoint **Favorit**.<br>• Buat backend endpoint **Rekomendasi Pintar** memakai **Gemini API** (`GEMINI_API_KEY`). | • Hubungkan `CustomerHomeTab`, `CategoriesScreen`, `ServicesCatalogScreen`, `ServiceDetailScreen`, `ProductsCatalogScreen`, `ProductDetailScreen`, `Storefront`, `UnifiedSearchScreen`.<br>• Hubungkan `AiDiscoveryTab` (`/api/ai/diagnose`), `FavoritesScreen`, & `RecommendationsScreen`. |
| **Tahap 3** | **Order Barang (05A), Order Jasa (05B), Payment, S-Pay & Logbook** | • Tambah endpoint **Buku Logbook Servis** di `order-jasa-service` (`:8007`).<br>• Pastikan seluruh route `:8005` & `:8007` menerima `Bearer` token customer asli. | • Hubungkan `CartScreen`, `ProductCheckoutScreen`, `ProductPaymentScreen`, `ProductOrderDetailScreen`, `ShipmentTrackingScreen` *(hapus live peta GPS)*.<br>• Hubungkan `BookingWizardScreen`, `OrdersHubTab`, `ServiceOrderDetailScreen`, `LiveServiceTrackingScreen` *(hapus live peta GPS)*, `QuotationReviewScreen`, `ProofReviewScreen`, `ServiceCompletionScreen`, `ServicePaymentScreen`.<br>• Hubungkan `SPayWalletScreen` & `ServiceLogbookScreen`. |
| **Tahap 4** | **After-Sales & Chat Real-Time** | • Pastikan middleware `Bearer` token aktif di `:8008` (`after-sales-service`) & `:8009` (`chat-service`). | • Hubungkan `WarrantiesHubScreen`, `WarrantyDetailScreen`, `ReturnEligibilityScreen`, `ReturnDetailScreen`, `OrderReviewScreen`.<br>• Hubungkan `ChatInboxScreen` & `ChatRoomScreen` ke `:8009` + WebSocket Reverb `:8089`. |
| **Tahap 5** | **Microservice Baru Notifikasi (`:8010`)** | • Bangun `notification-service` (`:8010`, DB `servio_notification_db`) + `routes/api.php` + `routes/internal.php`.<br>• Tambahkan trigger S2S event notifikasi dari `:8005`, `:8006`, `:8007`, `:8008`, `:8009` & daftarkan ke script PS1 microservice. | • Hubungkan `CustomerNotificationsScreen` & badge notifikasi ke `:8010`. |
