# Tahap 2 — Discovery Katalog, AI Diagnosis, Favorit & Rekomendasi Pintar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Follow TDD, run targeted & full verification commands after edits, and enforce `< 1000` lines per `.dart` file (`AGENTS.md`).

**Goal:** Connect `servio_mobile` discovery catalog, storefront, search, AI diagnosis, customer favorites, and Gemini-powered smart recommendations to `servio_web_13` microservices (`:8001`, `:8002`, `:8003`, `:8004`, `:8005`, `:8008`, and Next.js `/api/ai/*`).

**Architecture:**
1. **Favorit (`identity-service` `:8001`)**: Add `user_favorites` table + `GET|POST /api/v1/me/favorites`, `POST /api/v1/me/favorites/toggle`, and `DELETE /api/v1/me/favorites/{id}` authenticated via `identity.auth` (`Authorization: Bearer <token>`), storing snapshot metadata (`target_type`, `target_id`, `title`, `partner_name`, `price_idr`, `rating`, `default_mode`, etc.) alongside unique `(user_id, target_type, target_id)`.
2. **Rekomendasi Pintar (`servio_web_13` Next.js `/api/ai/*`)**: Add CORS support across `/api/ai/*` and new `GET|POST /api/ai/recommendations` + `POST /api/ai/recommendations/feedback` routes powered by `resolveActiveGeminiKey()` (`GEMINI_API_KEY`) and `catalogTools.ts` (`:8003`/`:8004` + MySQL fallback), with deterministic `RULE_FALLBACK` resilience.
3. **Mobile Integration (`servio_mobile`)**: Add `DiscoveryApiService` + `DiscoveryCatalogController`, `AiApiService`, `FavoritesApiService`, update `AccountHubController`, `AiDiagnosisController`, and wire Home/Discovery/AI/Favorites/Recommendations screens in `lib/app.dart` while keeping graceful offline/mock fallback so existing widget tests stay green.

**Tech Stack:** Laravel 11 + PHPUnit (`:8001` MariaDB/SQLite), Next.js 15 App Router + TypeScript + Gemini API (`GEMINI_API_KEY`), Flutter `package:http` + `MockClient` + `ChangeNotifier`.

**Spec:** [rencana-implementasi.md](file:///d:/website%20latihan/servio/servio_mobile/docs/customer/rencana-implementasi.md)

---

## Global Constraints

- **Opsi 1 Auth Transport:** Mobile sends ONLY `Authorization: Bearer <token>`; NEVER ship `X-Gateway-Key` or browser cookies in `servio_mobile`.
- **Workspace Rules (`servio_mobile/AGENTS.md`):** Every `.dart` file MUST be `< 1000` lines; use global theme tokens (`Theme.of(context).colorScheme` / `AppColors`, no hardcoded `Color(0x...)` in UI); preserve Light & Dark mode.
- **No Unconditional `dart:io`:** Keep `servio_mobile` Web-compatible (`kIsWeb`, `defaultTargetPlatform`).
- **Offline Test Compatibility:** Existing `widget_test.dart` & feature tests instantiate `ServioApp` / screens without live servers; controllers MUST preserve constructor optionality and graceful mock/offline fallback when `useRemoteApi` / `canUseRemote` is false or requests fail offline, keeping critical mock IDs (`srv-cuci-ac`, `srv-listrik-mcb`, `prd-freon-r32`, `prd-mcb-schneider`, `fav-1`, `rec-1`, etc.) intact.
- **Backend Hygiene (`servio_web_13`):** Do NOT stage pre-existing deleted `docs/backend/05b/*` or `docs/modeling.zip` or `.phpunit.result.cache`.
- **Do NOT push to GitHub.** Commit cleanly to local branches only (`servio_web_13` `main`, `servio_mobile` `feat/phase2-discovery-favorites-ai` branched from Tahap 1 `feat/phase1-foundation-auth` or directly on `feat/phase1-foundation-auth`).

## Review Focus

1. Relative media URLs (`/api/v1/product-media/...`, `/api/v1/service-media/...`, `/api/ai/media/...`) must resolve to full URLs using `ApiConfig` origin (supporting both `10.0.2.2` Android emulator and `127.0.0.1` Desktop/Web).
2. Rapid category/search filter switches or pull-to-refresh in `DiscoveryCatalogController` / `AiDiagnosisController` must not let stale out-of-order HTTP responses overwrite newer query results.
3. Unauthenticated Guest users tapping ♥ Favorite on `ServiceDetailScreen` / `ProductDetailScreen` must be prompted/redirected to Login (not fire unauthenticated `401` triggering session reset), and Customer A cannot delete/read Customer B's favorites (`IDOR` protection on `:8001`).
4. `:8003` (`product-service`), `:8004` (`service-service`), and `:8002` (`category-service`) JSON payload mapping differences (e.g. missing ratings in `:8003`/`:8004` merged from `:8008 /after-sales/catalog/ratings/summary`, integer/num coercion, empty media/variants) must parse defensively without runtime `TypeError`.
5. Gemini API unavailability (`429`, timeout, invalid key) on `/api/ai/recommendations` or `/api/ai/diagnose` must degrade cleanly to deterministic catalog recommendations (`RULE_FALLBACK`, HTTP 200) rather than crashing the screen.

---

### Task 1: Backend Customer Favorites API (`identity-service` `:8001`)

**Files:**
- Create: `servio_web_13/backend/services/identity-service/database/migrations/2026_12_07_000003_create_user_favorites_table.php`
- Create: `servio_web_13/backend/services/identity-service/app/Models/UserFavorite.php`
- Create: `servio_web_13/backend/services/identity-service/app/Http/Controllers/Api/UserFavoriteController.php`
- Modify: `servio_web_13/backend/services/identity-service/routes/api.php`
- Test: `servio_web_13/backend/services/identity-service/tests/Feature/CustomerFavoritesFeatureTest.php`

**Interfaces:**
- Produces HTTP API (`/api/v1`, `middleware: ['identity.auth']`):
  - `GET /me/favorites?target_type=SERVICE|PRODUCT|PROVIDER|MERCHANT` -> `data.items`: array of `{ id, target_type, target_id, is_service, title, partner_name, price_idr, rating, default_mode, technician_name, last_booked_date, created_at }`
  - `POST /me/favorites` -> body `{ target_type, target_id, title, partner_name?, price_idr?, rating?, default_mode?, technician_name?, last_booked_date? }` -> `data.favorite`
  - `POST /me/favorites/toggle` -> same body -> `data: { favorited: bool, favorite: object|null }`
  - `DELETE /me/favorites/{id}` (optional query `?target_type=...` when `{id}` is `target_id` instead of row UUID) -> `data: { deleted: true }`

- [ ] Write failing PHPUnit tests in `CustomerFavoritesFeatureTest.php` (401 unauthenticated, list, idempotent create, toggle on/off, delete by UUID & target_id, cross-user IDOR isolation 404/no-delete).
- [ ] Create `user_favorites` migration & run `php artisan migrate --force` + `--env=testing`.
- [ ] Implement `UserFavorite` model, `UserFavoriteController` (validating `target_type` in `['SERVICE','PRODUCT','PROVIDER','MERCHANT']`), and register routes under `identity.auth` in `routes/api.php`.
- [ ] Run `php artisan test tests/Feature/CustomerFavoritesFeatureTest.php` and full `php artisan test` in `identity-service` (ensure MariaDB on 3306 is up if default tests need it, and verify testing SQLite suite passes 100%).
- [ ] Commit in `servio_web_13`.

---

### Task 2: Backend Rekomendasi Pintar & `/api/ai/*` CORS (`servio_web_13`)

**Files:**
- Create: `servio_web_13/src/lib/aiDiagnosis/cors.ts`
- Create: `servio_web_13/src/lib/aiDiagnosis/recommendations.ts`
- Create: `servio_web_13/src/app/api/ai/recommendations/route.ts`
- Create: `servio_web_13/src/app/api/ai/recommendations/feedback/route.ts`
- Modify: `servio_web_13/src/lib/aiDiagnosis/db.ts` (add `ai_recommendation_feedback` table)
- Modify: `servio_web_13/src/app/api/ai/diagnose/route.ts`, `feedback/route.ts`, `sessions/[sessionId]/route.ts`, `media/[mediaId]/route.ts` (CORS headers + `OPTIONS`)
- Test: `servio_web_13/tests/ai-recommendations.test.mjs` (or `.test.ts` runnable via node `--experimental-strip-types` / `tsx` / `npx tsc`)

**Interfaces:**
- Produces HTTP API (`/api/ai`):
  - `GET /api/ai/recommendations?city=...&limit=...` & `POST /api/ai/recommendations` (`{ city?, symptoms?, recentServiceIds?, recentProductIds?, favoriteTargetIds?, limit? }`, optional `Authorization: Bearer <token>`): returns `{ ok: true, providerMode: "GEMINI"|"RULE_FALLBACK", capability, items: [{ id, assetName, title, rationale, estimatedSavingsIdr, linkedServiceId, linkedProductId, targetType, category, feedback }] }`
  - `POST /api/ai/recommendations/feedback`: body `{ recommendationId, isHelpful }` -> `{ ok: true, recommendationId, isHelpful }`

- [ ] Implement `src/lib/aiDiagnosis/cors.ts` (`withAiCors`, `handleAiCorsPreflight`) and attach cleanly to all existing `/api/ai/*` route handlers.
- [ ] Add `ai_recommendation_feedback` table setup & helper functions in `src/lib/aiDiagnosis/db.ts`.
- [ ] Implement `src/lib/aiDiagnosis/recommendations.ts` using `resolveActiveGeminiKey()`, `gemini-3.8-flash` (fallback `gemini-flash-latest`), `searchServicesFromDb()`/`searchProductsFromDb()`, optional Bearer `:8001 /me/favorites` hint enrichment, and strict catalog-ID validation + deterministic fallback.
- [ ] Implement `src/app/api/ai/recommendations/route.ts` and `feedback/route.ts` with CORS.
- [ ] Write automated tests covering Gemini-mocked recommendation ranking, invalid/unknown Gemini ID filtering, deterministic fallback without API key, feedback persistence, and CORS headers; run `node ./node_modules/typescript/bin/tsc --noEmit` + test script.
- [ ] Commit in `servio_web_13`.

---

### Task 3: Mobile Core URLs + Discovery API & Catalog Controller (`servio_mobile`)

**Files:**
- Modify: `servio_mobile/lib/core/network/api_config.dart`
- Create: `servio_mobile/lib/features/discovery/services/discovery_api_service.dart`
- Create: `servio_mobile/lib/features/discovery/services/discovery_json_mappers.dart`
- Create: `servio_mobile/lib/features/discovery/controllers/discovery_catalog_controller.dart`
- Test: `servio_mobile/test/features/discovery/discovery_api_service_test.dart`

**Interfaces:**
- `ApiConfig.webBaseUrl`, `ApiConfig.aiBaseUrl`, `ApiConfig.serviceOriginForUrl(...)`, `ApiConfig.resolveMediaUrl(String? url, {required String origin})`
- `DiscoveryApiService` methods (`fetchCategoryTree`, `fetchServices`, `fetchServiceDetail`, `fetchProviderStorefront`, `fetchProducts`, `fetchProductDetail`, `fetchMerchantStorefront`, `fetchServiceReviews`, `fetchProductReviews`, `fetchBusinessReputation`, `fetchBusinessReviews`, `fetchRatingsSummary`, `checkMerchantDelivery`)
- `DiscoveryCatalogController` (`categories`, `bigDomains`, `services`, `products`, `providers`, `merchants`, `isLoading`, `errorMessage`, `loadInitialCatalog()`, `refreshCatalog()`, `loadServicesFiltered(...)`, `loadProductsFiltered(...)`, `loadServiceDetail(id)`, `loadProductDetail(id)`, `loadProviderStorefront(id)`, `loadMerchantStorefront(id)`, `checkDelivery(...)`, plus sync lookup/fallback helpers `findServiceById`, `findProductById`, `findProviderById`, `findMerchantById`, `reviewsForService`, `reviewsForProduct`, `reviewsForBusiness`, `ratingSummaryForService`, `ratingSummaryForProduct`, `ratingSummaryForBusiness`)

- [ ] Write failing unit tests in `discovery_api_service_test.dart` using `MockClient` covering `:8002` tree, `:8004` services/detail/provider storefront, `:8003` products/detail/merchant storefront, `:8008` ratings & reviews merge, `:8005` delivery check, relative media URL resolution, and race-safe request counters.
- [ ] Update `api_config.dart` (`webBaseUrl`, `aiBaseUrl`, `resolveMediaUrl`).
- [ ] Implement `discovery_json_mappers.dart`, `discovery_api_service.dart`, and `discovery_catalog_controller.dart` (each `< 600` lines, clean request sequence guards).
- [ ] Run `flutter analyze --no-pub` & `flutter test --no-pub test/features/discovery/discovery_api_service_test.dart`.
- [ ] Commit in `servio_mobile`.

---

### Task 4: Mobile AI Diagnosis (`AiDiscoveryTab`) & Smart Recommendations (`RecommendationsScreen`)

**Files:**
- Create: `servio_mobile/lib/features/ai_diagnosis/services/ai_api_service.dart`
- Modify: `servio_mobile/lib/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart`
- Modify: `servio_mobile/lib/features/ai_diagnosis/widgets/ai_structured_result_card.dart`
- Modify: `servio_mobile/lib/features/account/models/account_feature_models.dart`
- Modify: `servio_mobile/lib/features/account/controllers/account_hub_controller.dart`
- Modify: `servio_mobile/lib/features/account/screens/recommendations_screen.dart`
- Test: `servio_mobile/test/features/ai_diagnosis/ai_api_service_test.dart`

**Interfaces:**
- Consumes `ApiConfig.aiBaseUrl`, `TokenStorage`, `DiscoveryCatalogController` (for live recommended card resolution in `AiStructuredResultCard`)
- `AiApiService`: `diagnose(...)`, `sendFeedback(...)`, `fetchRecommendations(...)`, `sendRecommendationFeedback(...)`
- `AccountHubController` adds optional `AiApiService?`, `loadRecommendations({String? city})`, `setRecommendationFeedbackRemote(String id, bool isHelpful)`

- [ ] Write failing unit/widget tests in `ai_api_service_test.dart` (`POST /api/ai/diagnose`, `POST /api/ai/feedback`, `GET|POST /api/ai/recommendations`, `POST /api/ai/recommendations/feedback`, offline fallback, and live service/product recommendation card resolution).
- [ ] Implement `AiApiService` and update `AiDiagnosisController` + `AiStructuredResultCard`.
- [ ] Update `SmartRecommendationModel` (`fromBackendJson`, `linkedProductId`, `targetType`), `AccountHubController`, and `RecommendationsScreen` (pull/retry + feedback sync).
- [ ] Run `flutter analyze --no-pub` & `flutter test --no-pub test/features/ai_diagnosis/ai_api_service_test.dart test/features/ai_diagnosis/ai_discovery_screen_test.dart test/features/account/account_ecosystem_screens_test.dart`.
- [ ] Commit in `servio_mobile`.

---

### Task 5: Mobile Customer Favorites (`:8001 /me/favorites`) & Detail Screen Sync

**Files:**
- Create: `servio_mobile/lib/features/account/services/favorites_api_service.dart`
- Modify: `servio_mobile/lib/features/account/models/account_feature_models.dart`
- Modify: `servio_mobile/lib/features/account/controllers/account_hub_controller.dart`
- Modify: `servio_mobile/lib/features/account/screens/favorites_screen.dart`
- Modify: `servio_mobile/lib/features/discovery/screens/service_detail_screen.dart`
- Modify: `servio_mobile/lib/features/discovery/screens/product_detail_screen.dart`
- Test: `servio_mobile/test/features/account/favorites_api_sync_test.dart`

**Interfaces:**
- `FavoritesApiService`: `listFavorites()`, `toggleFavorite(...)`, `removeFavorite(String idOrTargetId, {String? targetType})`
- `AccountHubController`: `loadFavorites()`, `isTargetFavorited(String targetId, {bool? isService})`, `toggleFavorite(...)`, `removeFavoriteRemote(String favoriteId)`

- [ ] Write failing unit & widget tests in `favorites_api_sync_test.dart` (sync `:8001` list/toggle/delete, Guest heart tap gating cleanly without 401 logout, Customer detail heart toggle persisting to `FavoritesScreen`, existing offline favorites behavior unchanged).
- [ ] Implement `FavoritesApiService` & update `FavoriteItemModel.fromBackendJson` + `AccountHubController`.
- [ ] Wire `FavoritesScreen`, `ServiceDetailScreen`, and `ProductDetailScreen` (optional `accountController` parameter so standalone tests keep compiling cleanly).
- [ ] Run `flutter analyze --no-pub` & `flutter test --no-pub test/features/account/favorites_api_sync_test.dart test/features/account/account_ecosystem_screens_test.dart test/features/discovery/services_categories_search_test.dart test/features/discovery/products_storefronts_test.dart`.
- [ ] Commit in `servio_mobile`.

---

### Task 6: Wire Home, Discovery, Storefronts, Search & `lib/app.dart` + Final Full Verification

**Files:**
- Modify: `servio_mobile/lib/app.dart`, `servio_mobile/lib/core/router/app_router.dart` (if controller passed cleanly)
- Modify: `servio_mobile/lib/features/customer_home/screens/customer_phase1_shell_screen.dart`, `customer_home_tab.dart`, `lib/features/customer_home/widgets/big_category_grid.dart`, `lib/features/customer_home/widgets/home_catalog_feed.dart`
- Modify: `servio_mobile/lib/features/discovery/screens/categories_screen.dart`, `category_detail_screen.dart`, `services_catalog_screen.dart`, `service_detail_screen.dart`, `provider_storefront_screen.dart`, `products_catalog_screen.dart`, `product_detail_screen.dart`, `merchant_storefront_screen.dart`, `unified_search_screen.dart`
- Modify: `servio_mobile/lib/features/ai_diagnosis/screens/ai_discovery_tab.dart` (pass `catalogController`)
- Test: `servio_mobile/test/features/discovery/live_discovery_wiring_test.dart`

**Constraints Check:** Keep EVERY `.dart` file `< 1000` lines (`AGENTS.md`), pass `DiscoveryCatalogController?` optionally so standalone screen constructors in existing tests still work seamlessly with `Mock*` fallback, wire `lib/app.dart` live initialization + `_refreshLiveSessionSync()` (calling `loadFavorites()` & `loadRecommendations()` on live auth, `resetForLogout()` on logout).

- [ ] Write `live_discovery_wiring_test.dart` verifying live `DiscoveryCatalogController` + `AiApiService` + `FavoritesApiService` end-to-end inside widget flows (Home -> Catalog -> Detail -> Favorite toggle -> AI -> Recommendations).
- [ ] Wire optional `DiscoveryCatalogController?` / `AccountHubController?` across Home, Discovery, Search, Storefront screens, `AppRouter`, and `lib/app.dart`.
- [ ] Run `flutter analyze --no-pub` (0 issues), check all `.dart` line counts `< 1000`, and run full `flutter test --no-pub`.
- [ ] Commit in `servio_mobile`.
