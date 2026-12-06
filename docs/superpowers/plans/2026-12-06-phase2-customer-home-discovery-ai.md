# Phase 2: Customer Super-Home, Location Picker, Discovery, Storefronts & Smart AI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the complete Customer Discovery & Super-Home experience for `servio_mobile`—including `LocationController`, `CartController`, dynamic `AppRouter` patterns, `ServioCountBadge`, `EmptyStateView`, `ShimmerSkeleton`, reusable `ServiceCard`/`ProductCard`/`ProviderCard`, `LocationPickerSheet` with `AddressCascadingForm`, Gojek+Shopee `CustomerHomeTab`, Categories (`/categories`, `/categories/[id]`), Services (`/services`, `/services/[id]`), Products (`/products`, `/products/[id]` with 2-way variant carousel), Storefronts (`/providers/[id]`, `/merchants/[id]`), Unified Search (`/search`), and Smart Discovery `Tanya AI` (`/smart-discovery`)—fully interactive with local mock data.

**Architecture:** Extends Phase 1's Feature-First modular architecture (`lib/core/`, `lib/shared/`, `lib/data/mock/`, `lib/features/`) on branch `feat/phase1-foundation-auth` (preserving all Phase 1 commits). Controllers (`LocationController`, `CartController`, `AiDiagnosisController`) manage reactive local state, while every visual token reads exclusively from `lib/core/theme/`.

**Tech Stack:** Flutter 3.35.4 (Dart `^3.9.2`), `phosphor_flutter`, `flutter_animate`, `google_fonts`, `shared_preferences`.

**Spec & Mandatory References:**
- PRD Utama: [PRD_FRONTEND.md](../../PRD_FRONTEND.md) (`CUST-01` s/d `CUST-10`)
- Analisis Customer: [docs/customer/01](../../customer/01-SPLASH-LANDING-DAN-NAVIGASI.md) · [docs/customer/03](../../customer/03-DISCOVERY-KATALOG-STOREFRONT-DAN-AI.md)
- Arsitektur Navigasi: [navigasi-menu.md](../../navigasi-menu.md)
- Sistem Desain & Token UI (Wajib): [design.md](../../design.md)
- Aturan Pengerjaan Ketat (Wajib): [rules.md](../../rules.md) · [AGENTS.md](../../../AGENTS.md)

## Global Constraints

- **Kepatuhan Penuh pada `rules.md` & `AGENTS.md` (Rule 1–10):**
  - Strictly modular: every screen, section, modal/sheet, and card MUST live in its own focused `.dart` file; **no file may exceed 1000 lines** (target 150–400 lines).
  - Single Global Theme Folder (`lib/core/theme/`): **zero hardcoded `Color(0xFF...)`, raw `fontSize`, or raw `BorderRadius` inside `lib/features/`, `lib/shared/`, or `lib/app.dart`**; all widgets read from `Theme.of(context)` / `ServioTheme` extensions.
- **Kepatuhan Penuh pada `design.md` & `navigasi-menu.md`:**
  - Light & Deep Navy-Slate Dark Mode compatibility on every new screen, card, carousel, and bottom sheet.
  - Bottom Bar visibility: visible ONLY on main Customer Shell tabs (`Beranda`, `Tanya AI`, `Pesanan`, `Notif`, `Akun`); hidden on `/categories`, `/services`, `/products`, `/providers`, `/merchants`, `/search` focused detail/catalog routes (`navigasi-menu.md` Section 3).
  - Minimum touch target `48 x 48dp` and zero `RenderFlex` overflow at `360px` width + `TextScaler.linear(1.3)`.
- `servio_web_13/` MUST remain completely untouched (read-only); all work stays inside `servio_mobile/`.
- Frontend-only phase: 100% mock/local controllers (`lib/data/mock/`), zero HTTP calls, zero database drivers, offline-safe `GoogleFonts.config.allowRuntimeFetching = false` in tests.
- Every task must pass `flutter analyze` (zero issues), `flutter test`, and `< 1000` lines check before moving on.

## Review Focus

- **Location coverage ceiling & out-of-range UI (`80 km`):** Services/products outside the `80 km` coverage ceiling or selected city must clearly display `Di Luar Wilayah` / `Pengiriman Tidak Tersedia` and disable booking/cart actions with a working `Ubah Alamat` CTA opening `LocationPickerSheet` (pinned in Task 3, Task 5, Task 6).
- **Two-way variant-media sync in `ProductDetailScreen`:** Selecting a variant chip must scroll `ProductVariantCarousel` to the variant's photo, and swiping the carousel to a `VARIANT` photo must update the selected variant & dynamic price/stock box (pinned in Task 6).
- **Guest boundary on protected actions (`Opsi B`):** Guest users may browse Home, Categories, Services, Products, Storefronts, Search, and the mini AI Sandbox, while tapping `Pesan Layanan Sekarang` or entering full `Tanya AI` chat prompts authentication cleanly without crashing (pinned in Task 4, Task 5, Task 7).
- **AI attachment cap (`<= 8` per turn) & `Konsultasi Baru` reset:** `AiDiscoveryScreen` must enforce max 8 simulated photo/video-keyframe attachments per turn, preserve clear K3 `safetyWarning` cards, and reset messages cleanly on `Konsultasi Baru` (pinned in Task 7).
- **Dynamic route parsing & query-parameter preservation in `AppRouter`:** Navigating to `/services/srv-1?city=JKT-BARAT`, `/products/prd-1`, `/categories/cat-repair?sub=sub-ac`, `/providers/prv-1`, `/merchants/mrc-1`, or `/search?q=ac` must parse both path IDs and query parameters accurately (pinned in Task 1 & Task 5/6).

---

### Task 1: Core Controllers (`LocationController`, `CartController`), Shared Widgets & Dynamic `AppRouter`

**Files:**
- Create: `lib/shared/widgets/servio_count_badge.dart`
- Create: `lib/shared/widgets/empty_state_view.dart`
- Create: `lib/shared/widgets/error_state_view.dart`
- Create: `lib/shared/widgets/shimmer_skeleton.dart`
- Create: `lib/core/utils/distance_calculator.dart`
- Create: `lib/core/constants/indonesia_regions_mock.dart`
- Create: `lib/features/location/models/saved_address.dart`
- Create: `lib/core/state/location_controller.dart`
- Create: `lib/core/state/cart_controller.dart`
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/router/route_guards.dart`
- Modify: `lib/core/router/app_router.dart`
- Modify: `lib/shared/widgets/telegram_bottom_bar.dart`, `shopee_top_header.dart`, `worker_top_header.dart` (replace duplicated count badge with `ServioCountBadge`)
- Test: `test/core/utils/distance_calculator_test.dart`
- Test: `test/core/state/location_cart_controller_test.dart`
- Modify: `test/core/router/app_router_test.dart`

**Interfaces:**
- Produces:
  - `ServioCountBadge({required int count, bool showDot = false})`
  - `EmptyStateView({required String title, required String message, IconData? icon, String? actionLabel, VoidCallback? onAction})`
  - `ErrorStateView({required String title, required String message, VoidCallback? onRetry})`
  - `ShimmerSkeleton({double? width, required double height, double? borderRadius})`
  - `DistanceCalculator.calculateKm(double lat1, double lng1, double lat2, double lng2) -> double`, `formatDistance(double km) -> String`
  - `SavedAddress` (`id`, `label`, `recipientName`, `phone`, `province`, `city`, `district`, `village`, `postalCode`, `streetAddress`, `rtRw?`, `landmark?`, `latitude`, `longitude`, `isDefault`)
  - `LocationController extends ChangeNotifier` (`activeLocation`, `savedAddresses`, `isGpsActive`, `detectMockGps()`, `selectAddress(SavedAddress)`, `addAddress(SavedAddress)`, `selectCityCode(String code, String label)`)
  - `CartController extends ChangeNotifier` (`items`, `totalItemCount`, `addItem(...)`, `updateQuantity(...)`, `removeItem(...)`, `clear()`)
  - `RouteNames` dynamic helpers: `categoryDetail(id)`, `serviceDetail(id)`, `productDetail(id)`, `providerStorefront(id)`, `merchantStorefront(id)`, `searchWith({String? query, String? category})`, `productsByMerchant(merchantId)`
  - `AppRouter` prefix/pattern matcher (`patternBuilders` / `RouteArguments.pathParameters`) & preserved query parameters on auth redirect.

- [ ] **Step 1: Write failing tests for `DistanceCalculator`, `LocationController`, `CartController`, & dynamic `AppRouter` matching**

Write unit tests in `test/core/utils/distance_calculator_test.dart`, `test/core/state/location_cart_controller_test.dart`, and add dynamic route matching + query preservation assertions in `test/core/router/app_router_test.dart`.

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/core/utils/distance_calculator_test.dart test/core/state/location_cart_controller_test.dart test/core/router/app_router_test.dart`
Expected: FAIL because new files and route helpers do not exist yet.

- [ ] **Step 3: Implement shared widgets, `DistanceCalculator`, `IndonesiaRegionsMock`, `LocationController`, `CartController`, and `AppRouter` pattern matching**

Implement all files cleanly; deduplicate the `#F43F5E` count badge into `ServioCountBadge` across `telegram_bottom_bar.dart`, `shopee_top_header.dart`, and `worker_top_header.dart`; ensure zero hardcoded tokens and `< 300` lines per file.

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: All tests PASS and `No issues found!`

- [ ] **Step 5: Commit Task 1**

Commit changes on `feat/phase1-foundation-auth`.

---

### Task 2: Discovery & AI Domain Models and Mock Repositories (`lib/features/discovery/models/`, `lib/features/ai_diagnosis/models/`, `lib/data/mock/`)

**Files:**
- Create: `lib/features/discovery/models/category_domain_model.dart`
- Create: `lib/features/discovery/models/service_model.dart`
- Create: `lib/features/discovery/models/product_model.dart`
- Create: `lib/features/discovery/models/storefront_model.dart`
- Create: `lib/features/discovery/models/review_model.dart`
- Create: `lib/features/ai_diagnosis/models/ai_diagnosis_models.dart`
- Create: `lib/data/mock/mock_categories_domains.dart`
- Create: `lib/data/mock/mock_services.dart`
- Create: `lib/data/mock/mock_products.dart`
- Create: `lib/data/mock/mock_providers_merchants.dart`
- Create: `lib/data/mock/mock_ai_diagnosis.dart`
- Test: `test/data/mock/phase2_mock_catalog_test.dart`

**Interfaces:**
- Produces:
  - `BigDomainModel` (`id`: `repair|home|cleaning|maintenance|environment|automotive`, `name`, `shortLabel`, `tagline`, `iconKey`), `ServiceCategoryModel`, `ServiceSubcategoryModel`
  - `ServiceItemModel` (`id`, `categoryId`, `subcategoryId`, `domainId`, `title`, `description`, `providerId`, `providerName`, `providerCity`, `minPrice`, `maxPrice`, `surveyFee`, `surveyRequirement`: `gratis|required|optional`, `durationLabel`, `rating`, `completedJobs`, `warrantyDays`, `warrantyName`, `warrantyCoverage`, `warrantyExclusions`, `warrantyTerms`, `sopSteps`, `includedItems`, `excludedItems`, `customerRequirements`, `supportedCities`, `serviceModes`: `HOME_SERVICE|WORKSHOP`, `latitude`, `longitude`, `imageIconKey`)
  - `ProductVariantModel` (`id`, `name`, `price`, `stock`, `sku`, `imageIndex`, `compatibilities`), `ProductMediaItem` (`urlOrKey`, `type`: `general|variant`, `variantId?`, `caption`), `ProductItemModel` (`id`, `title`, `brandName`, `categoryId`, `subcategoryId`, `merchantId`, `merchantName`, `merchantCity`, `description`, `specs`, `variants`, `media`, `warrantyDays`, `warrantySummary`, `rating`, `reviewCount`, `soldCount`, `maxDeliveryRadiusKm`, `latitude`, `longitude`)
  - `ProviderStorefrontModel` & `MerchantStorefrontModel`, `ReviewItemModel` (`id`, `authorName`, `rating`, `comment`, `orderDateLabel`, `reviewDateLabel`, `replyText?`, `replyAuthor?`)
  - `AiAttachmentItem` (`id`, `name`, `type`: `photo|videoKeyframe`), `AiStructuredDiagnosis` (`deviceCategory`, `urgency`, `summary`, `causes`, `solutions`, `safetyWarning?`, `clarifyingQuestion?`, `quickReplies`, `recommendedServiceIds`, `recommendedProductIds`), `AiChatMessage`
  - `MockCategoriesDomains`, `MockServices`, `MockProducts`, `MockProvidersMerchants`, `MockAiDiagnosis` (with deterministic symptom matcher `analyzeSymptom(...)`)

- [ ] **Step 1: Write failing unit tests for Phase 2 mock repositories and `MockAiDiagnosis.analyzeSymptom`**

Verify all 6 big domains exist, every service/product resolves its provider/merchant and reviews cleanly, product media includes both `general` and `variant` items, and `MockAiDiagnosis.analyzeSymptom` returns structured recommendations matching real mock IDs.

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/data/mock/phase2_mock_catalog_test.dart`
Expected: FAIL because models & mock datasets do not exist yet.

- [ ] **Step 3: Implement Phase 2 models and interconnected mock datasets**

Keep every file modular (`< 400` lines each).

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 2**

---

### Task 3: Reusable Catalog Cards & Location Picker Bottom Sheet (`CUST-02`)

**Files:**
- Create: `lib/features/discovery/widgets/service_card.dart`
- Create: `lib/features/discovery/widgets/product_card.dart`
- Create: `lib/features/discovery/widgets/provider_card.dart`
- Create: `lib/features/location/widgets/saved_address_mini_list.dart`
- Create: `lib/features/location/widgets/address_cascading_form.dart`
- Create: `lib/features/location/widgets/location_picker_sheet.dart`
- Test: `test/features/discovery/catalog_cards_test.dart`
- Test: `test/features/location/location_picker_sheet_test.dart`

**Interfaces:**
- Consumes: `lib/core/theme/*`, `lib/shared/widgets/*`, `LocationController`, `DistanceCalculator`, `IndonesiaRegionsMock`, `ServiceItemModel`, `ProductItemModel`, `ProviderStorefrontModel`
- Produces:
  - `ServiceCard({required ServiceItemModel service, double? distanceKm, required VoidCallback onTap})`
  - `ProductCard({required ProductItemModel product, double? distanceKm, required VoidCallback onTap, VoidCallback? onAddToCart, VoidCallback? onMerchantTap})`
  - `ProviderCard({required ProviderStorefrontModel provider, double? distanceKm, required VoidCallback onViewProfile, required VoidCallback onBook})`
  - `LocationPickerSheet.show(BuildContext context, {required LocationController locationController, required bool isCustomer})`

- [ ] **Step 1: Write failing widget tests for catalog cards & `LocationPickerSheet` (`80 km` notice, GPS detect, cascading form validation, 360px/1.3x overflow safety)**

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/features/discovery/catalog_cards_test.dart test/features/location/location_picker_sheet_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `ServiceCard`, `ProductCard`, `ProviderCard`, and `LocationPickerSheet` modular widgets**

Ensure strict theme tokens, `TabularFigures` on `Rp` prices, and zero overflow at `360px` width + `1.3x` `textScaler`.

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 3**

---

### Task 4: Customer Super-Home Screen (`CUST-01`) & Live Shell Integration

**Files:**
- Create: `lib/features/customer_home/widgets/guest_home_hero_card.dart`
- Create: `lib/features/customer_home/widgets/home_wallet_loyalty_strip.dart`
- Create: `lib/features/customer_home/widgets/big_category_grid.dart`
- Create: `lib/features/customer_home/widgets/active_order_banner.dart`
- Create: `lib/features/customer_home/widgets/ai_promo_sandbox_card.dart`
- Create: `lib/features/customer_home/widgets/home_catalog_feed.dart`
- Create: `lib/features/customer_home/screens/customer_home_tab.dart`
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire `CustomerHomeTab`, live `LocationController` + `CartController`, `LocationPickerSheet`, and real route navigation to `/search`, `/categories`, `/services`, `/products`, `/providers`, `/smart-discovery`)
- Test: `test/features/customer_home/customer_home_tab_test.dart`

**Interfaces:**
- Consumes: `AppSessionController`, `LocationController`, `CartController`, `MockCategoriesDomains`, `MockServices`, `MockProducts`, `MockProvidersMerchants`, `MockAiDiagnosis`, `ServiceCard`, `ProductCard`, `ProviderCard`, `LocationPickerSheet`
- Produces: Complete Gojek+Shopee `CustomerHomeTab` supporting both Guest and Authenticated Customer states, 2x4 Big Category Grid, S-Pay Refund eye toggle, mini AI symptom tester (for Guest & quick preview), and 2-column distance-sorted catalog feed.

- [ ] **Step 1: Write failing widget tests for `CustomerHomeTab` (Guest vs Customer views, 2x4 Big Category Grid tapping, S-Pay mask toggle, mini AI sandbox, feed switching, 360px + 1.3x scale Dark Mode)**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/customer_home/customer_home_tab_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 7 modular `customer_home` widgets/screens and wire into `CustomerPhase1ShellScreen`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 4**

---

### Task 5: Categories, Services Catalog & Detail, and Unified Search (`CUST-03`, `CUST-04`, `CUST-05`, `CUST-09`)

**Files:**
- Create: `lib/features/discovery/screens/categories_screen.dart`
- Create: `lib/features/discovery/screens/category_detail_screen.dart`
- Create: `lib/features/discovery/widgets/service_filter_sheet.dart`
- Create: `lib/features/discovery/screens/services_catalog_screen.dart`
- Create: `lib/features/discovery/widgets/service_media_carousel.dart`
- Create: `lib/features/discovery/widgets/service_city_coverage_box.dart`
- Create: `lib/features/discovery/widgets/reviews_distribution_section.dart`
- Create: `lib/features/discovery/screens/service_detail_screen.dart`
- Create: `lib/features/discovery/widgets/search_filter_sheet.dart`
- Create: `lib/features/discovery/screens/unified_search_screen.dart`
- Test: `test/features/discovery/services_categories_search_test.dart`

**Interfaces:**
- Consumes: `LocationController`, `AppSessionController`, `MockCategoriesDomains`, `MockServices`, `MockProducts`, `MockProvidersMerchants`, `ServiceCard`, `ProductCard`, `ProviderCard`, `FocusedPageScaffold`, `ServioBottomSheet`
- Produces: Focused full-screen discovery flows (Bottom Bar hidden) with multi-select category/subcategory filters, city coverage selector (`OFFICIAL_CITIES`), SOP & Warranty cards, 5→1 review distribution bars, Guest booking gate prompt, and Unified Search (`Semua | Jasa | Produk | Mitra` + Domain + Execution Mode + Min Rating + Price Slider `50rb–3jt`).

- [ ] **Step 1: Write failing widget tests for Categories, Services Filter, Service Detail City Coverage & Guest gate, and Unified Search tabs/slider**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/discovery/services_categories_search_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 11 modular discovery files**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 5**

---

### Task 6: Products Catalog & Detail (2-Way Variant Carousel) and Storefronts (`CUST-06`, `CUST-07`, `CUST-08`)

**Files:**
- Create: `lib/features/discovery/widgets/product_filter_sheet.dart`
- Create: `lib/features/discovery/screens/products_catalog_screen.dart`
- Create: `lib/features/discovery/widgets/product_variant_carousel.dart`
- Create: `lib/features/discovery/widgets/product_delivery_status_box.dart`
- Create: `lib/features/discovery/widgets/product_variant_picker_sheet.dart`
- Create: `lib/features/discovery/screens/product_detail_screen.dart`
- Create: `lib/features/discovery/widgets/storefront_hero_header.dart`
- Create: `lib/features/discovery/screens/provider_storefront_screen.dart`
- Create: `lib/features/discovery/screens/merchant_storefront_screen.dart`
- Test: `test/features/discovery/products_storefronts_test.dart`

**Interfaces:**
- Consumes: `CartController`, `LocationController`, `AppSessionController`, `MockProducts`, `MockServices`, `MockProvidersMerchants`, `ReviewsDistributionSection`, `LocationPickerSheet`
- Produces: `ProductsCatalogScreen` (80km radius filter, merchant filter banner, matched merchants), `ProductDetailScreen` (2-way synced `GENERAL`+`VARIANT` photo carousel, live delivery check, compatibility list, warranty, related tabs, sticky bar + `ProductVariantPickerSheet` adding to `CartController`), `ProviderStorefrontScreen`, and `MerchantStorefrontScreen` (dark hero, `Katalog` vs `Reputasi & Ulasan` tabs, Share & Contact sheets).

- [ ] **Step 1: Write failing widget tests covering 2-way variant-carousel sync, out-of-range delivery CTA, `+ Keranjang` incrementing `CartController`, and Storefront tab switching**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/discovery/products_storefronts_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 9 modular Product & Storefront files**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 6**

---

### Task 7: Tab `Tanya AI` — Smart Discovery AI (`CUST-10`) & Complete Phase 2 Router/App Wiring

**Files:**
- Create: `lib/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart`
- Create: `lib/features/ai_diagnosis/widgets/ai_guest_gate_card.dart`
- Create: `lib/features/ai_diagnosis/widgets/ai_message_bubble.dart`
- Create: `lib/features/ai_diagnosis/widgets/ai_structured_result_card.dart`
- Create: `lib/features/ai_diagnosis/widgets/ai_attachment_picker_bar.dart`
- Create: `lib/features/ai_diagnosis/screens/ai_discovery_tab.dart`
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire Tab 1 to `AiDiscoveryTab`)
- Modify: `lib/app.dart` (own & inject `LocationController`, `CartController`, and wire all Phase 2 routes into `ServioRouteBuilders` `patternBuilders` / `extraBuilders`)
- Test: `test/features/ai_diagnosis/ai_discovery_screen_test.dart`
- Modify: `test/widget_test.dart` (verify end-to-end Guest & Customer navigation into Home, Category, Service/Product Detail, Search, and `Tanya AI`)

**Interfaces:**
- Consumes: `AppSessionController`, `LocationController`, `CartController`, `MockAiDiagnosis`, `MockServices`, `MockProducts`, `AppRouter`, `RouteNames`
- Produces: Complete `AiDiscoveryTab` (Guest gate vs Customer multimodal AI chat, max 8 attachments per turn, urgency/causes/solutions/K3 safetyWarning, clickable quick replies & catalog recommendations, feedback `👍/👎`, `Konsultasi Baru` reset) and full Phase 2 app routing from Splash/Onboarding all the way through Discovery & AI.

- [ ] **Step 1: Write failing widget tests for `AiDiscoveryTab` (Guest gate, sending message + attachments cap 8, structured diagnosis recommendations navigating to detail, feedback toggle, `Konsultasi Baru` reset) and `ServioApp` Phase 2 navigation**

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/features/ai_diagnosis/ai_discovery_screen_test.dart test/widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `AiDiagnosisController`, all 5 `ai_diagnosis` widgets/screens, wire into `CustomerPhase1ShellScreen` and `lib/app.dart`**

- [ ] **Step 4: Run full `flutter test`, `flutter analyze`, and `< 1000` line-count verification**

Run:
```powershell
flutter test
flutter analyze
Get-ChildItem -Recurse "lib" -Filter "*.dart" | ForEach-Object { $c = (Get-Content $_.FullName).Count; [PSCustomObject]@{Path=$_.FullName; Lines=$c} } | Where-Object { $_.Lines -ge 1000 }
```
Expected: All tests PASS, `No issues found!`, zero files `>= 1000` lines, and `servio_web_13/` untouched.

- [ ] **Step 5: Commit Task 7**
