# Tahap 1: Auth, Brevo OTP, Bearer Introspection & Profile Completion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menghubungkan fitur Login 1-pintu (Customer & Worker), Register Customer ringkas + OTP Brevo, Lupa/Reset Password, Aktivasi Worker, dan Profile Completion (biodata, avatar, NIK 16 digit write-once, Buku Alamat + Emsifa Wilayah API, & Keamanan/Sesi) antara `servio_mobile` (Flutter) dan `servio_web_13/backend/services/*` (Laravel microservices) menggunakan `routes/api.php` dan `Authorization: Bearer <token>`.

**Architecture:**
- Mobile mengirim `Authorization: Bearer <servio_token>` langsung ke `identity-service` (`:8001`) untuk Auth & Profile, serta ke microservice lain (`:8002`–`:8009`) yang divalidasi lewat `POST /internal/v1/auth/sessions/introspect` (tanpa menanam `X-Gateway-Key` di APK).
- Register Customer di mobile memakai Opsi B (tanpa NIK/alamat saat daftar; `User.status` langsung `ACTIVE` setelah OTP Brevo valid, lalu biodata/NIK/alamat dilengkapi di halaman Profile).
- Dropdown wilayah alamat menggunakan API publik Emsifa (`https://www.emsifa.com/api-wilayah-indonesia/api/...`) sama seperti website; Google SSO tidak disambungkan.

**Tech Stack:** Laravel 12 / PHP 8.2 + MySQL (`servio_web_13/backend/services/*`), Flutter / Dart `^3.9.2` + `package:http` + `shared_preferences` (`servio_mobile`), Brevo SMTP REST API, Emsifa Wilayah REST API.

**Spec:** `servio_mobile/docs/customer/rencana-implementasi.md` & `servio_mobile/docs/kebutuhan/02-ANALISIS-LOGIN-DAN-REGISTER-CUSTOMER-OPSI-B.md`

## Global Constraints

- Seluruh file `.dart` di `servio_mobile` WAJIB `< 1000` baris (target sehat 150–400 baris), modular (`services/`, `controllers/`, `screens/`, `widgets/`), dan memakai token tema global `lib/core/theme/` (mendukung Light & Dark mode, tanpa hardcode warna/font/radius).
- Google SSO (`loginWithGoogleSimulation`, toggle Google link) TIDAK dihubungkan ke backend (biarkan nonaktif/tidak disentuh).
- Register Customer hanya mengumpulkan data akun dasar (`fullName`, `email`, `phone`, `password`) lalu verifikasi OTP 6 digit via Brevo; kelengkapan data diri (biodata, NIK 16 digit write-once, dan Buku Alamat) dilakukan setelah login di Profile.
- Dropdown wilayah alamat di `AddressCascadingForm` wajib menggunakan API publik Emsifa (`https://www.emsifa.com/api-wilayah-indonesia/api/{provinces.json,regencies/{id}.json,districts/{id}.json,villages/{id}.json}`), bukan hardcode mock saat runtime.
- Komunikasi autentikasi dari mobile menggunakan `Authorization: Bearer <token>`, bukan `X-Gateway-Key`.
- Seluruh test existing di `servio_web_13` dan `servio_mobile` harus tetap lulus (tidak memutus test unit/widget Flutter yang berjalan offline tanpa server live).

## Review Focus

- **Role routing login 1-pintu:** Akun ber-role `CUSTOMER` masuk ke `/`, `WORKER_TECHNICIAN` masuk ke `/worker/dashboard`, sedangkan role bisnis/internal lain (`MERCHANT`, `SERVICE_PROVIDER`, `SUPPLIER`, `ADMIN_OPERATIONS`, `CEO_PRODUCT_OWNER`, `FINANCE_PAYMENT_OPS`, `CUSTOMER_SUPPORT`) ditolak dengan pesan informatif bahwa aplikasi mobile hanya untuk Pelanggan & Teknisi.
- **Akun belum verifikasi OTP saat login:** `POST /api/v1/auth/login` mengembalikan `403 IDENTITY_VERIFICATION_REQUIRED`; mobile wajib mengarahkan user ke step verifikasi OTP dengan email tersimpan agar bisa menyelesaikan OTP/resend tanpa buntu.
- **NIK write-once & validasi:** `POST /api/v1/identity/customer/nik` hanya boleh berhasil 1x (`201`) dan wajib menolak perubahan kedua dengan `409 IDENTITY_NIK_PERMANENTLY_LOCKED`, serta `PATCH /api/v1/profiles/me` menolak field `nik` dengan `422 IDENTITY_NIK_IMMUTABLE_FIELD`.
- **Ketahanan API eksternal & jaringan offline:** Kegagalan jaringan ke microservice atau ke API Emsifa (timeout/5xx/offline) harus menghasilkan pesan error terstruktur yang ramah pengguna + tombol coba ulang, tanpa crash (`Unhandled Exception`) dan tanpa merusak test widget offline.
- **Token kedaluwarsa (`401`):** Saat `/auth/me` atau endpoint terproteksi mengembalikan `401`, sesi token lokal dibersihkan dan state kembali ke `ServioRole.guest` secara bersih.

---

### Task 1: Backend `identity-service` (`:8001`) — Register Opsi B, Brevo Config, Profile & Address Schema

**Files:**
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/config/services.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/AuthController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/OtpKycController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/ProfileOrganizationController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/UserAddressController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Http/Controllers/Internal/InternalIdentityController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Models/UserProfile.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/app/Models/UserAddress.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/database/migrations/2026_12_07_000001_add_bio_and_emergency_to_user_profiles.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/database/migrations/2026_12_07_000002_add_rt_rw_and_landmark_to_user_addresses.php`
- Test: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/tests/Feature/CustomerRegistrationFeatureTest.php`
- Test: `d:/website latihan/servio/servio_web_13/backend/services/identity-service/tests/Feature/CustomerAddressBookTest.php`

**Interfaces:**
- Produces:
  - `POST /api/v1/auth/register` mengembalikan `data.verification.id` & `data.verification.challenge_id` yang valid (bukan UUID acak).
  - `POST /api/v1/auth/verification/verify` & `POST /api/v1/otp/challenges/{id}/verify` langsung mengubah `User.status` menjadi `ACTIVE` dan `next_step = 'CUSTOMER_ACTIVE'` bagi akun `CUSTOMER` setelah OTP `ACCOUNT_VERIFICATION` valid (tanpa wajib NIK).
  - `PATCH /api/v1/profiles/me` dan `GET /api/v1/profiles/me` serta `/auth/me` mendukung `bio` dan `emergency_contact` (`emergencyContact`).
  - `POST /api/v1/me/addresses` dan `PATCH /api/v1/me/addresses/{id}` menyimpan dan mengembalikan `rtRw` (`rt_rw`) dan `landmark`.
  - `POST /internal/v1/auth/sessions/introspect` menyertakan `data.name` dan `data.avatar`.

- [ ] **Step 1: Write failing PHPUnit tests for Opsi B register + OTP activation, profile `bio`/`emergency_contact`, and address `rt_rw`/`landmark`**

Tambahkan di `CustomerRegistrationFeatureTest.php`:
- `test_customer_becomes_active_immediately_after_otp_without_nik_and_receives_real_challenge_id()`:
  - `POST /api/v1/auth/register` -> assert `data.verification.id` ada di tabel `otp_challenges` (`OtpChallenge::find($challengeId) !== null`).
  - Set `otp_hmac` ke `OtpService::hmacOtp('123456', $email)` -> `POST /api/v1/otp/challenges/{$challengeId}/verify` -> assert `200`, `data.account_status === 'ACTIVE'`, `data.next_step === 'CUSTOMER_ACTIVE'`, dan `users.status === 'ACTIVE'`.
  - `POST /api/v1/auth/login` dengan akun tersebut -> assert `200 IDENTITY_LOGIN_SUCCESS` dan kembalikan `data.token`.
- `test_customer_can_update_profile_bio_gender_birthdate_and_emergency_contact()`:
  - Authenticate customer -> `PATCH /api/v1/profiles/me` dengan `display_name`, `bio`, `gender`, `birth_date`, `emergency_contact` -> assert `200` dan `GET /api/v1/profiles/me` mengembalikan nilai tersebut; lalu `PATCH /api/v1/profiles/me` dengan `nik` -> assert `422 IDENTITY_NIK_IMMUTABLE_FIELD`.
Tambahkan di `CustomerAddressBookTest.php`:
- `test_customer_address_persists_rt_rw_and_landmark()`:
  - `POST /api/v1/me/addresses` dengan `rtRw: '003/005'`, `landmark: 'Dekat Masjid'` -> assert `201`, `data.rtRw === '003/005'`, `data.landmark === 'Dekat Masjid'`.

- [ ] **Step 2: Run focused PHPUnit tests to verify failure (RED)**

Run (pastikan MySQL 3306 aktif):
`php d:/website\ latihan/servio/servio_web_13/backend/services/identity-service/artisan test d:/website\ latihan/servio/servio_web_13/backend/services/identity-service/tests/Feature/CustomerRegistrationFeatureTest.php`
Expected: FAIL karena `verification.id` tidak cocok di `otp_challenges`, `account_status` masih `VERIFICATION_REQUIRED`, dan kolom `bio`/`emergency_contact` belum ada.

- [ ] **Step 3: Add `services.brevo` config & additive migrations (`user_profiles`, `user_addresses`)**

1. Di `config/services.php`, tambahkan kunci `'brevo' => ['api_key' => env('BREVO_API_KEY'), 'sender_email' => env('BREVO_SENDER_EMAIL', 'nabilalfatih34@gmail.com'), 'sender_name' => env('BREVO_SENDER_NAME', 'Servio Service')]`.
2. Buat migration `2026_12_07_000001_add_bio_and_emergency_to_user_profiles.php` (cek `Schema::hasColumn` terlebih dahulu; tambah `text('bio')->nullable()` dan `string('emergency_contact', 40)->nullable()`).
3. Buat migration `2026_12_07_000002_add_rt_rw_and_landmark_to_user_addresses.php` (cek `Schema::hasColumn`; tambah `string('rt_rw', 32)->nullable()` dan `string('landmark', 190)->nullable()`).
4. Jalankan `php artisan migrate` pada DB dev dan `--env=testing`.
5. Tambahkan field tersebut ke `$fillable` pada `UserProfile.php` dan `UserAddress.php`, serta `rtRw` & `landmark` ke `UserAddress::toFrontendArray()`.

- [ ] **Step 4: Update `AuthController`, `OtpKycController`, `ProfileOrganizationController`, `UserAddressController`, dan `InternalIdentityController`**

1. `AuthController@register`: tangkap `$challenge = OtpService::createChallenge(...)` (keluarkan atau kembalikan dari `DB::transaction` bersama `$user`), lalu di `$responseData['data']['verification']` isi `'id' => $challenge->id` dan `'challenge_id' => $challenge->id`.
2. `OtpKycController@verifyChallenge`: pada `purpose === 'ACCOUNT_VERIFICATION'`, cek apakah `$targetUser` adalah pendaftar `CUSTOMER` (memiliki role `CUSTOMER` atau tidak memiliki `BusinessApplication`) — jika ya, langsung set `$targetUser->status = 'ACTIVE'` saat OTP valid tanpa mensyaratkan `UserNikRecord` terlebih dahulu (`next_step = 'CUSTOMER_ACTIVE'`).
3. `ProfileOrganizationController@myProfile`, `ProfileOrganizationController@updateMyProfile`, dan `AuthController::buildUserContext`: baca & simpan `bio` dan `emergency_contact` (alias `emergencyContact`) di `user_profiles` dan sertakan di payload response (`bio`, `emergency_contact`, `emergencyContact`, serta dalam `personal_profile`/`personalProfile`).
4. `UserAddressController@store` & `@update`: baca `rtRw`/`rt_rw` dan `landmark` dan simpan ke `user_addresses`.
5. `InternalIdentityController@introspectSession`: tambahkan `'name' => $session->user->profile?->display_name ?? 'Pengguna SERVIO'` dan `'avatar' => $session->user->profile?->photo_path` ke `data`.

- [ ] **Step 5: Run PHPUnit tests in `identity-service` to verify PASS (GREEN)**

Run:
`php artisan test tests/Feature/CustomerRegistrationFeatureTest.php tests/Feature/CustomerAddressBookTest.php tests/Feature/AuthenticationSessionFeatureTest.php tests/Feature/BrevoResilienceFeatureTest.php`
Expected: PASS (0 failures, pristine output).

- [ ] **Step 6: Commit changes in `servio_web_13`**

```bash
git -C "d:/website latihan/servio/servio_web_13" add backend/services/identity-service
git -C "d:/website latihan/servio/servio_web_13" commit -m "feat(identity): support Opsi B customer activation, profile bio/address fields, and brevo config"
```

---

### Task 2: Backend Bearer Token Introspection Across Downstream Microservices (`:8002`, `:8005`, `:8007`, `:8008`, `:8009`)

**Files:**
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/category-service/app/Http/Middleware/AuthenticateCategoryActor.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/order-barang-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-barang-service/app/Http/Middleware/AuthenticateOrderActor.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/order-jasa-service/app/Http/Middleware/AuthenticateOrderJasaActor.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/after-sales-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/after-sales-service/app/Http/Middleware/AuthenticateAfterSalesActor.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Create: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/app/Http/Middleware/AuthenticateChatActor.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/bootstrap/app.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/routes/api.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/app/Http/Controllers/ConversationController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/app/Http/Controllers/MessageController.php`
- Modify: `d:/website latihan/servio/servio_web_13/backend/services/chat-service/app/Http/Controllers/PresenceController.php`
- Test: `tests/Feature/BearerAuthIntrospectionTest.php` pada `:8005`, `:8007`, `:8008`, `:8009`

**Interfaces:**
- Produces: Semua endpoint terproteksi di `:8002`, `:8005`, `:8007`, `:8008`, dan `:8009` menerima `Authorization: Bearer <servio_token>` (menggunakan `IdentityServiceClient::introspectSession`) sambil tetap kompatibel penuh dengan header `X-Gateway-Key` + `X-Actor-*` dari website.

- [ ] **Step 1: Write failing middleware/feature tests for Bearer token introspection on `:8005`, `:8007`, `:8008`, `:8009`**

Buat `BearerAuthIntrospectionTest.php` di masing-masing service (`:8005`, `:8007`, `:8008`, `:8009`) menggunakan `Http::fake()` untuk `*/internal/v1/auth/sessions/introspect`:
- Menguji request dengan header `Authorization: Bearer servio_test_token` (tanpa `X-Gateway-Key`) → terautentikasi sebagai `CUSTOMER` dengan `user_id` dari hasil introspect (bukan `401` atau `user-guest-001`).
- Menguji request dengan token tidak aktif (`active: false`) → ditolak `401`.
- Menguji request web existing dengan `X-Gateway-Key` + `X-Actor-*` tetap berfungsi.

- [ ] **Step 2: Run the new tests to verify failure (RED)**

Run `php artisan test tests/Feature/BearerAuthIntrospectionTest.php` di masing-masing service `:8005`, `:8007`, `:8008`, `:8009`.
Expected: FAIL (`401` pada `:8005`/`:8007`/`:8008`, atau `'user-guest-001'` / `401` tidak jalan pada `:8009`).

- [ ] **Step 3: Implement `IdentityServiceClient::introspectSession` and Bearer fallback in middlewares**

1. **`:8002` `AuthenticateCategoryActor.php`:** Ubah baris `sessionRef` menjadi `$request->cookie('servio_session') ?: $request->cookie('servio_token') ?: $request->bearerToken();`.
2. **`:8005` `order-barang-service`:** Buat `App\Infrastructure\Identity\IdentityServiceClient` (memanggil `IDENTITY_INTERNAL_BASE_URL/internal/v1/auth/sessions/introspect` dengan `X-Internal-Service-Key` `ORDER_INTERNAL_SERVICE_KEY`), lalu tambahkan fallback `$request->bearerToken()` di `AuthenticateOrderActor` (sebelum check `if ($mode === 'required' && !$actor)`).
3. **`:8007` `order-jasa-service`:** Ganti dummy `introspectSession(string $token)` di `IdentityServiceClient.php` dengan panggilan HTTP nyata ke `internal/v1/auth/sessions/introspect` (kembalikan `array` data sesi atau `null` bila gagal/tidak aktif; pastikan method signature tetap kompatibel dengan `IdentityServiceClientInterface`), lalu tambahkan fallback `$request->bearerToken()` di `AuthenticateOrderJasaActor`.
4. **`:8008` `after-sales-service`:** Buat `App\Infrastructure\Identity\IdentityServiceClient` dan tambahkan fallback `$request->bearerToken()` di `AuthenticateAfterSalesActor`.
5. **`:8009` `chat-service`:** Buat `IdentityServiceClient`, `AuthenticateChatActor` middleware (terima `X-Actor-*` atau fallback `Authorization: Bearer <token>` via `introspectSession`, set `$request->attributes->set('actor', ...)`), daftarkan alias `'chat.auth'` di `bootstrap/app.php`, pasang di group `Route::prefix('v1/chat')->middleware('chat.auth:required')` di `routes/api.php`, dan perbarui `ConversationController`/`MessageController`/`PresenceController` `getAuthUser()` agar memprioritaskan `$request->attributes->get('actor')`.

- [ ] **Step 4: Run PHPUnit tests across `:8002`, `:8005`, `:8007`, `:8008`, `:8009`**

Run `php artisan test tests/Feature/BearerAuthIntrospectionTest.php` di `:8005`, `:8007`, `:8008`, `:8009`, plus test auth existing di `:8002`.
Expected: PASS (0 failures).

- [ ] **Step 5: Commit changes in `servio_web_13`**

```bash
git -C "d:/website latihan/servio/servio_web_13" add backend/services/category-service backend/services/order-barang-service backend/services/order-jasa-service backend/services/after-sales-service backend/services/chat-service
git -C "d:/website latihan/servio/servio_web_13" commit -m "feat(auth): add Bearer session introspection fallback across microservices"
```

---

### Task 3: Flutter Core Networking, Config & Token Storage (`servio_mobile`)

**Files:**
- Modify: `d:/website latihan/servio/servio_mobile/pubspec.yaml`
- Create: `d:/website latihan/servio/servio_mobile/lib/core/network/api_config.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/core/network/api_exception.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/core/network/token_storage.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/core/network/api_client.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/core/network/api_client_test.dart`

**Interfaces:**
- Produces:
  - `ApiConfig`: `identityBaseUrl` (default Android emulator `http://10.0.2.2:8001/api/v1` atau Web/Desktop `http://127.0.0.1:8001/api/v1`, overridable via `--dart-define=SERVIO_HOST=...` dan per-service URL).
  - `TokenStorage`: `readToken()`, `saveToken(String token)`, `clearToken()` via `SharedPreferences` (key `'servio_auth_bearer_token'`).
  - `ApiException`: `statusCode`, `code`, `message`, `fieldErrors` (`Map<String, List<String>>`).
  - `ApiClient`: `get(String url, {Map<String, String>? queryParameters, bool authenticated = true})`, `post(String url, {Object? body, bool authenticated = true, String? idempotencyKey})`, `patch(...)`, `put(...)`, `delete(...)`, `multipartPost(String url, {required Map<String, String> fields, String? fileField, String? filePath, List<int>? fileBytes, String? fileName})`.

- [ ] **Step 1: Add `http: ^1.6.0` to `pubspec.yaml` and verify offline resolution**

Edit `pubspec.yaml` tambahkan `http: ^1.6.0` di `dependencies`, lalu jalankan:
`flutter pub get --offline`
Expected: exit code 0.

- [ ] **Step 2: Write failing tests in `test/core/network/api_client_test.dart`**

Uji:
- `TokenStorage` menyimpan, membaca, dan menghapus token di `SharedPreferences`.
- `ApiClient` menyisipkan header `Authorization: Bearer <token>` dan `Accept: application/json` saat token ada, menyertakan `Idempotency-Key` pada `POST`/`PATCH`, dan melempar `ApiException` dengan `code`, `statusCode`, serta `message` saat respons `422`/`401`/`403` dari `MockClient`.
- Callback `onUnauthorized` dipanggil saat respons HTTP `401`.

- [ ] **Step 3: Run test to verify failure (RED)**

Run: `flutter test --no-pub test/core/network/api_client_test.dart`
Expected: FAIL (file belum ada).

- [ ] **Step 4: Implement `api_config.dart`, `api_exception.dart`, `token_storage.dart`, dan `api_client.dart`**

Implementasikan sesuai kontrak `Interfaces` di atas. Pastikan `ApiConfig.defaultHost` mendeteksi `kIsWeb` / platform (`Platform.isAndroid` → `'10.0.2.2'`, selainnya `'127.0.0.1'`, dan `const String.fromEnvironment('SERVIO_HOST', defaultValue: '')` sebagai override).

- [ ] **Step 5: Run tests to verify PASS (GREEN)**

Run: `flutter test --no-pub test/core/network/api_client_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit Task 3 in `servio_mobile`**

```bash
git -C "d:/website latihan/servio/servio_mobile" add pubspec.yaml lib/core/network test/core/network
git -C "d:/website latihan/servio/servio_mobile" commit -m "feat(network): add ApiConfig, TokenStorage, and ApiClient with Bearer auth"
```

---

### Task 4: Flutter Auth API Service, `AppSessionController` & Auth Screens Live Wiring (`servio_mobile`)

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/features/auth/services/auth_api_service.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/models/app_user.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/state/app_session_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/login_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/register_customer_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/forgot_password_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/reset_password_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/worker_invitation_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/auth/screens/worker_quick_activate_screen.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/auth/auth_api_service_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/core/state/app_session_controller_test.dart`

**Interfaces:**
- Consumes: `ApiClient`, `ApiConfig`, `TokenStorage`, `ApiException`.
- Produces:
  - `AuthApiService`:
    - `Future<AuthLoginPayload> login({required String identifier, required String password})`
    - `Future<AppUser> fetchMe()`
    - `Future<RegisterChallengePayload> registerCustomer({required String fullName, required String email, required String phone, required String password})`
    - `Future<OtpVerifyPayload> verifyRegistrationOtp({required String identifier, required String otp, String? challengeId})`
    - `Future<String?> resendOtp({required String identifier, String? challengeId})`
    - `Future<void> requestPasswordReset({required String identifier})`
    - `Future<String> verifyPasswordResetOtp({required String identifier, required String otp})`
    - `Future<void> resetPassword({required String resetGrant, required String newPassword, required String confirmPassword})`
    - `Future<WorkerInvitationPreview> previewInvitation(String token)`
    - `Future<AuthLoginPayload> acceptInvitation({...})`
    - `Future<void> changePassword({required String currentPassword, required String newPassword})`
    - `Future<List<DeviceSessionModel>> listSessions()`
    - `Future<void> revokeSession(String sessionId)`
    - `Future<void> logout()` & `Future<void> logoutAll()`
    - `Future<AppUser> fetchMyProfile()`
    - `Future<AppUser> updateMyProfile({...})`
    - `Future<String> uploadAvatar({required List<int> bytes, required String filename})`
    - `Future<String> submitCustomerNik(String nik)`
  - `AppSessionController({AuthApiService? authService, TokenStorage? tokenStorage, bool useMockAuthFallback = true})`: tetap lulus semua test unit/widget mock saat `authService` tidak disuntikkan dalam unit test offline atau bila mode demo dipicu eksplisit, dan menggunakan `AuthApiService` nyata saat terhubung ke backend (`ApiConfig`).

- [ ] **Step 1: Write failing unit tests for `AuthApiService` & live `AppSessionController` flows**

Buat `test/features/auth/auth_api_service_test.dart` dengan `MockClient`:
- Login Customer (`role: 'CUSTOMER'`) → parse ke `ServioRole.customer`, simpan token ke `TokenStorage`.
- Login Worker (`role: 'WORKER_TECHNICIAN'`) → parse ke `ServioRole.worker`, sertakan `employeeId` & `organizationName`.
- Login Role lain (`role: 'MERCHANT'` / `'ADMIN_OPERATIONS'`) → tolak dengan `AuthActionResult.failure(...)` pesan khusus mobile hanya untuk Pelanggan & Teknisi, token tidak disimpan.
- Login akun `403 IDENTITY_VERIFICATION_REQUIRED` → kembalikan `requiresVerification: true`.
- Register Customer 2-step → `POST /auth/register` mengembalikan `challenge_id` + simpan pending verification → `POST /auth/verification/verify` → auto-login (`POST /auth/login`) → status `ServioRole.customer` aktif tanpa NIK.
- Forgot Password → `POST /auth/forgot-password` → `POST /auth/password/verify-otp` (`reset_grant`) → `POST /auth/reset-password`.
- Worker Invitation preview (`GET /invitations/{token}/preview`) & accept (`POST /invitations/{token}/accept`).

- [ ] **Step 2: Run tests to verify failure (RED)**

Run: `flutter test --no-pub test/features/auth/auth_api_service_test.dart`
Expected: FAIL (`auth_api_service.dart` belum ada).

- [ ] **Step 3: Implement `AuthApiService` & update `AppUser` (`fromBackendUserContext`)**

1. Di `AppUser`: tambah factory `AppUser.fromBackendJson(Map<String, dynamic> json)` yang memetakan payload dari `/auth/login`, `/auth/me`, dan `/profiles/me` (`id`, `fullName`/`name`, `email`, `phone`, `role` → `ServioRole`, `status == 'ACTIVE'`, `employeeId`, `activeOrganization.name`, `nik_masked`/`nik`, `gender`, `birth_date`, `bio`, `emergency_contact`/`emergencyContact`, `photo_url`).
2. Buat `AuthApiService` di `lib/features/auth/services/auth_api_service.dart` memanggil seluruh endpoint `:8001` di atas.

- [ ] **Step 4: Wire `AppSessionController` & Auth Screens (`LoginScreen`, `RegisterCustomerScreen`, `ForgotPasswordScreen`, `ResetPasswordScreen`, `WorkerInvitationScreen`, `WorkerQuickActivateScreen`)**

1. Di `AppSessionController`:
   - `loadInitialState()`: jika ada token di `TokenStorage`, panggil `authService.fetchMe()` untuk menyegarkan profil terbaru; jika `401`, bersihkan token dan kembali ke `guest`; jika offline/network error dan ada cached `AppUser`, tetap gunakan cache lokal agar session bertahan.
   - `loginWithCredentials`, `startCustomerRegistration`, `verifyRegistrationOtp`, `resendRegistrationOtp`, `startPasswordReset`, `verifyPasswordResetOtp`, `completePasswordReset`, `completeDirectPasswordReset`, `previewWorkerInvitationAsync`, `completeWorkerInvitation`, `acceptWorkerQuickActivation`, `changePassword`, `logout`: panggil `AuthApiService` nyata! (Pertahankan fallback ke `MockAuthUsers` hanya jika flag `enableLocalDemoFallback` aktif saat pengujian/demo eksplisit — namun default untuk kredensial non-demo atau mode live wajib menembak backend nyata, dan `loginDemoRole` boleh tetap mendukung prototipe demo atau login akun demo ke backend dengan fallback aman).
   - Catatan penting untuk `RegisterCustomerScreen`: pastikan Step 2 fokus pada OTP Brevo + opsi lewati/isi NIK belakangan di Profile (hilangkan pesan `"Kode OTP simulasi"` menjadi `"Kode OTP telah dikirim ke email Anda via Servio Mail"`), dan jika `LoginScreen` menerima `requiresVerification: true`, teruskan email pending agar `RegisterCustomerScreen` langsung membuka Step 2 OTP untuk email tersebut.
   - **Jangan ubah/hapus** tombol/perilaku Google SSO selain membiarkannya tidak tersambung backend sesuai instruksi user.
   - Di `ForgotPasswordScreen` & `ResetPasswordScreen` & `WorkerInvitationScreen`: sambungkan `previewWorkerInvitation` ke endpoint async `GET /invitations/{token}/preview` (dengan fallback sinkron untuk token demo di test widget existing).

- [ ] **Step 5: Run Flutter auth tests & verify PASS (GREEN)**

Run:
`flutter test --no-pub test/features/auth/auth_api_service_test.dart test/core/state/app_session_controller_test.dart test/features/auth/auth_screens_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit Task 4 in `servio_mobile`**

```bash
git -C "d:/website latihan/servio/servio_mobile" add lib/features/auth lib/core/state/app_session_controller.dart test/features/auth test/core/state/app_session_controller_test.dart
git -C "d:/website latihan/servio/servio_mobile" commit -m "feat(auth): connect Login, Register Brevo OTP, Password Recovery, and Worker Invitation to Identity Service"
```

---

### Task 5: Flutter Profile Completion, Emsifa Regions API, Buku Alamat & Security Sessions (`servio_mobile`)

**Files:**
- Create: `d:/website latihan/servio/servio_mobile/lib/features/location/services/emsifa_region_service.dart`
- Create: `d:/website latihan/servio/servio_mobile/lib/features/location/services/address_api_service.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/location/models/saved_address.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/core/state/location_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/location/widgets/address_cascading_form.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/account/controllers/account_hub_controller.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/account/screens/profile_detail_screen.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/account/widgets/address_book_section.dart`
- Modify: `d:/website latihan/servio/servio_mobile/lib/features/account/screens/security_screen.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/location/emsifa_and_address_service_test.dart`
- Test: `d:/website latihan/servio/servio_mobile/test/features/account/account_profile_security_test.dart`

**Interfaces:**
- Consumes: `ApiClient`, `ApiConfig`, `AuthApiService`, `AppSessionController`.
- Produces:
  - `EmsifaRegionService`: `getProvinces()`, `getRegencies(String provinceId)`, `getDistricts(String regencyId)`, `getVillages(String districtId)` dengan in-memory cache + `MockClient` injectable.
  - `AddressApiService`: `listAddresses()`, `createAddress(SavedAddress)`, `updateAddress(SavedAddress)`, `deleteAddress(String id)`.
  - `AppSessionController.updateProfile(...)` & `completeNik(...)`: memanggil `PATCH /api/v1/profiles/me` dan `POST /api/v1/identity/customer/nik`.
  - `AccountHubController`: `loadDeviceSessions()`, `revokeDeviceSessionRemote(String id)`, `revokeAllOtherSessionsRemote()`.

- [ ] **Step 1: Write failing unit tests for `EmsifaRegionService` & `AddressApiService`**

Buat `test/features/location/emsifa_and_address_service_test.dart`:
- `EmsifaRegionService` memanggil URL Emsifa resmi (`provinces.json`, `regencies/{id}.json`, `districts/{id}.json`, `villages/{id}.json`), mem-cache hasilnya, dan melempar pesan error jelas jika HTTP != 200.
- `AddressApiService` memetakan JSON `GET/POST/PATCH/DELETE /api/v1/me/addresses` termasuk `rtRw`, `landmark`, `latitude`, `longitude`, `isDefault`.
- `AppSessionController.updateProfile` memanggil `PATCH /profiles/me` dan `completeNik` memanggil `POST /identity/customer/nik` serta menangani `409 IDENTITY_NIK_PERMANENTLY_LOCKED`.

- [ ] **Step 2: Run tests to verify failure (RED)**

Run: `flutter test --no-pub test/features/location/emsifa_and_address_service_test.dart`
Expected: FAIL (`emsifa_region_service.dart` & `address_api_service.dart` belum ada).

- [ ] **Step 3: Implement `EmsifaRegionService`, `AddressApiService`, and `SavedAddress.fromBackendJson`**

1. Buat `EmsifaRegionService` di `lib/features/location/services/emsifa_region_service.dart` menggunakan `http.Client` (URL persis sama dengan web `AddressCascadingForm.tsx`).
2. Tambah `SavedAddress.fromBackendJson` & `toBackendJson` di `saved_address.dart`.
3. Buat `AddressApiService` di `lib/features/location/services/address_api_service.dart` untuk CRUD `/api/v1/me/addresses`.

- [ ] **Step 4: Wire `LocationController`, `AddressCascadingForm`, `ProfileDetailScreen`, `AddressBookSection`, `AccountHubController`, and `SecurityScreen`**

1. `LocationController`: tambah `syncAddressesFromBackend()` (`GET /me/addresses`), `createAddressRemote(SavedAddress)`, `updateAddressRemote(SavedAddress)`, `deleteAddressRemote(String id)`, dan tetap pertahankan method existing (`addAddress`, `removeAddress`, `setDefaultAddress`, `selectAddress`) agar `location_cart_controller_test.dart` tetap lolos. Di `lib/app.dart` atau saat login berhasil (`AppSessionController` → authenticated), sinkronkan `locationController.syncAddressesFromBackend()`.
2. `AddressCascadingForm`: ubah dropdown Provinsi/Kota/Kecamatan/Kelurahan agar memuat secara asinkron dari `EmsifaRegionService` (tampilkan indikator loading inline & tombol Retry jika gagal memuat API, dengan fallback ke nilai edit awal saat mode Edit; juga tetap sediakan optional `regionService` injection agar widget test offline tidak gagal!).
3. `ProfileDetailScreen` & `EditProfileSheet` & `_CompleteNikSheet`: saat layar dibuka (`initState`), panggil `widget.session.refreshProfile()` (`GET /profiles/me`); saat simpan Edit Profil panggil `PATCH /profiles/me`; saat simpan NIK panggil `POST /identity/customer/nik`. Pastikan tidak ada file `.dart` melebihi 1000 baris.
4. `AddressBookSection`: arahkan tombol Simpan/Ubah/Jadikan Utama/Hapus ke `LocationController` async remote methods (dengan loading & error toast jika API gagal).
5. `AccountHubController` & `SecurityScreen`: hubungkan `loadDeviceSessions()` (`GET /auth/sessions`), tombol cabut satu sesi (`DELETE /auth/sessions/{id}`), cabut semua sesi lain (`POST /auth/logout-all`), dan ubah password (`POST /auth/password/change`). Biarkan Google SSO section tetap tidak disambungkan.

- [ ] **Step 5: Run full Flutter verification & `flutter analyze`**

Run:
1. `flutter analyze --no-pub`
2. `flutter test --no-pub test/features/location/emsifa_and_address_service_test.dart test/features/account/account_profile_security_test.dart test/core/state/location_cart_controller_test.dart test/features/auth/auth_screens_test.dart`
3. Periksa jumlah baris seluruh file `.dart` yang disentuh (`< 1000` baris).
Expected: `No issues found!`, seluruh test PASS.

- [ ] **Step 6: Commit Task 5 in `servio_mobile`**

```bash
git -C "d:/website latihan/servio/servio_mobile" add lib/ test/
git -C "d:/website latihan/servio/servio_mobile" commit -m "feat(profile): connect Profile completion, Emsifa address cascading, Buku Alamat, and Security sessions to Identity Service"
```
