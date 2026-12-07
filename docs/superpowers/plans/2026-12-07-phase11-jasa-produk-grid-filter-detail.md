# Phase 11: Jasa & Produk 1|1 Grid, Popup Filter, dan Detail Produk/Jasa TikTok Shop–Shopee Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (Native mode chosen by user) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename `Belanja` to `Produk`, convert Jasa & Produk catalogs and related sections into compact 2-column (`1|1`) grids, move all catalog filters (Lokasi/Alamat, Urutkan, Kategori -> Subkategori master-detail, Merek/Mode/Harga) into popup sheets matching Web parity, and redesign `ProductDetailScreen` & `ServiceDetailScreen` in a TikTok Shop + Shopee vertical flow with Reviews above bottom `1|1` Related catalogs.

**Architecture:** Extract a reusable `DiscoveryTwoColumnGrid<T>` (`IntrinsicHeight` + `Row`) so `ServiceCard` and `ProductCard` share one compact `1|1` geometry across Home, Catalogs, Category Detail, Search, Storefronts, and Detail cross-sell grids. Move filter/sort/address controls into `ServiceFilterSheet` & `ProductFilterSheet` using a 2-pane Category->Subcategory master-detail selector and `LocationController` draft application on confirm. Reorder `ProductDetailScreen` & `ServiceDetailScreen` with edge-to-edge hero media + overlay AppBar, price/title anchor, unified `1px`-divided transaction/service info card, merchant/provider bar, specs/SOP/description, `ReviewsDistributionSection`, bottom `1|1` related grids (`Jasa Serupa` + `Sparepart Terkait` / `Produk Serupa` + `Jasa Terkait`), and sticky TikTok Shop/Shopee action bar.

**Tech Stack:** Flutter SDK, Material 3 + `ServioColorTokens` / `ServioDomainPalette`, `PhosphorIcons`, existing `LocationController` / `CartController` / `AppSessionController`, `flutter test`.

**Spec:** Approved user audit & recommendation on Jasa/Produk catalog (`1|1` grid, Web-parity popup filters with Kategori/Subkategori/Alamat) + TikTok Shop/Shopee Product & Service detail redesign (`2026-12-07`).

## Global Constraints
- 100% Frontend-Only (`NET_COUNT = 0`: no `http`, `dio`, `supabase`, or network calls).
- Zero hardcoded colors/styles in feature widgets: always read `context.servioColors`, `context.servioText`, `AppSpacing`, `AppRadius`, `ServioDomainPalette`.
- `BORDER_LEFT = 0`: never use one-sided `Border(left: ...)` accents; use `ServioDomainPalette` / perimeter `Border.all`.
- Keep every Dart file under `1000` lines (`BIG_COUNT = 0`).
- Zero overflow across `360x800` viewports with `1.3x` `TextScaler` in both Light and Dark themes; maintain `>= 48dp` interactive targets.
- Worker portal & `servio_web_13` remain completely untouched.

## Review Focus
1. Narrow `360dp` + `1.3x` `TextScaler` paired `1|1` `ServiceCard` and `ProductCard` cards with unequal title lengths (must align height via `IntrinsicHeight`, truncate cleanly, zero overflow, zero overlapping hero badges).
2. Odd item count in `DiscoveryTwoColumnGrid<T>` (must render trailing `SizedBox.shrink()` slot without stretching last item across 2 columns).
3. Selecting/clearing parent categories in 2-pane master-detail `ServiceFilterSheet` / `ProductFilterSheet` prunes child subcategories cleanly, and changing location/city inside filter popup does NOT mutate `LocationController` until user taps `Terapkan` (cancelled dismiss preserves prior location).
4. `ProductDetailScreen` 2-way variant/carousel sync + bottom `ProductRelatedSection` (`Semua | Toko Ini | Merchant Lain` + `Jasa Terkait`) still fires `FlyToCartOverlay` into `_cartActionKey` without scroll jump or feedback loop.
5. `ServiceDetailScreen` keeps `city_coverage_dropdown` reactivity, places `ReviewsDistributionSection` strictly above `Jasa Serupa Lainnya` & `Sparepart Terkait`, and gates Guest booking cleanly.

---

### Task 1: Rename `Belanja` -> `Produk`, Create `DiscoveryTwoColumnGrid`, & Build Compact `1|1` Catalog Cards

**Files:**
- Modify: `lib/shared/layouts/customer_shell_scaffold.dart:29,51-55`
- Modify: `lib/features/discovery/screens/products_catalog_screen.dart:283-291`
- Create: `lib/features/discovery/widgets/discovery_two_column_grid.dart`
- Modify: `lib/features/discovery/widgets/catalog_hero_visual.dart`
- Modify: `lib/features/discovery/widgets/service_card.dart`
- Modify: `lib/features/discovery/widgets/product_card.dart`
- Test: `test/features/discovery/catalog_cards_test.dart`, `test/features/auth/phase1_shells_test.dart`, `test/features/customer_home/home_navigation_spay_redesign_test.dart`, `test/widget_test.dart`

**Interfaces:**
- Produces: `DiscoveryTwoColumnGrid<T>({Key? key, required List<T> entries, required Widget Function(T entry) itemBuilder, double spacing = AppSpacing.md})` in `discovery_two_column_grid.dart`.
- Preserves: `ServiceCard(...)` props (`service`, `distanceKm`, `onTap`, `onProviderTap`) & `ProductCard(...)` props (`product`, `distanceKm`, `onTap`, `onAddToCart`, `onMerchantTap`, `cartTargetKey`), plus `ValueKey('catalog_hero_icon_box')` and `ValueKey('product_card_add_cart_${product.id}')`.

- [ ] **Step 1: Update & write failing tests**
  Update `'Belanja'` tab assertions to `'Produk'` in `test/features/auth/phase1_shells_test.dart`, `test/features/customer_home/home_navigation_spay_redesign_test.dart`, `test/widget_test.dart`; update `test/features/discovery/catalog_cards_test.dart` to verify compact `1|1` `ServiceCard` & `ProductCard` (rating+sold/done, compact `+` cart button tooltip/key, price formatting, zero overflow & equal paired height at `360px` + `1.3x` scale).
- [ ] **Step 2: Run targeted tests to verify they fail**
  Run: `flutter test test/features/discovery/catalog_cards_test.dart test/features/auth/phase1_shells_test.dart`
  Expected: FAIL on `'Produk'` tab & compact `ProductCard` key assertions.
- [ ] **Step 3: Implement changes**
  1. Rename `'Belanja'` -> `'Produk'` in `CustomerShellScaffold` and `ProductsCatalogScreen` `CatalogSummaryStrip`.
  2. Create `DiscoveryTwoColumnGrid<T>` pairing items 2-by-2 inside `IntrinsicHeight` + `Row(crossAxisAlignment: CrossAxisAlignment.stretch)`.
  3. Update `CatalogHeroVisual` default compact `minHeight` support so `1|1` cards stay proportional (`88dp`), max 1 top-start badge + optional top-end distance badge.
  4. Redesign `ServiceCard` and `ProductCard` cleanly for `1|1` density: 2-line title, 1-line `★ rating · count`, 1-line merchant/provider + city, tabular price + compact `44x44` (`48dp` hit target via `ConstrainedBox`/`Material`) `+` cart button on `ProductCard` (preserving `FlyToCartOverlay` launch from icon key).
- [ ] **Step 4: Run tests to verify pass**
  Run: `flutter test test/features/discovery/catalog_cards_test.dart test/features/auth/phase1_shells_test.dart test/features/customer_home/home_navigation_spay_redesign_test.dart`
  Expected: PASS (0 failures).
- [ ] **Step 5: Commit**
  `git commit -m "feat(discovery): rename Produk tab and redesign 1|1 catalog cards"`

---

### Task 2: Convert Catalog Screens to `1|1` Grid + Web-Parity Popup Filter Sheets (Lokasi/Alamat, Urutkan, Kategori->Subkategori 2-Pane)

**Files:**
- Modify: `lib/features/discovery/models/discovery_filter_models.dart` (`ServiceFilterCriteria` add `withinRadiusOnly = true` + `ServicesCatalogEngine.filterServices` radius support if requested, or keep default `withinRadiusOnly = false` on Services? Wait: check existing tests! In `services_categories_search_test.dart` let's check if out-of-city services show up by default — use `withinRadiusOnly = false` default or keep explicit toggle inside Location filter!)
- Modify: `lib/features/discovery/widgets/service_filter_sheet.dart`
- Modify: `lib/features/discovery/widgets/product_filter_sheet.dart`
- Modify: `lib/features/discovery/screens/services_catalog_screen.dart`
- Modify: `lib/features/discovery/screens/products_catalog_screen.dart`
- Modify: `lib/features/customer_home/widgets/home_catalog_feed.dart`
- Modify: `lib/features/discovery/screens/category_detail_screen.dart`
- Modify: `lib/features/discovery/screens/provider_storefront_screen.dart`
- Modify: `lib/features/discovery/screens/merchant_storefront_screen.dart`
- Modify: `lib/features/discovery/widgets/unified_search_results_list.dart`
- Test: `test/features/discovery/services_categories_search_test.dart`, `test/features/discovery/products_storefronts_test.dart`, `test/features/discovery/discovery_storefront_auth_parity_test.dart`

**Interfaces:**
- Produces:
  - `ServiceFilterSheet.show(BuildContext context, {required ServiceFilterCriteria initialCriteria, LocationController? locationController})`
  - `ProductFilterSheet.show(BuildContext context, {required ProductFilterCriteria initialCriteria, LocationController? locationController})`
  - Draft location selection (`selectedAddressId`, `cityCode`, `cityLabel`, `useGps`) applied to `locationController` only when `Terapkan` is pressed!
- Preserves: `ValueKey('services_filter_button')`, `ValueKey('products_filter_button')`, `ValueKey('services_sort_${option.name}')` (moved inside `ServiceFilterSheet`), `ValueKey('product_filter_sub_${sub.id}')` (first product category previewed on open), `ValueKey('products_radius_toggle')` (inside `ProductFilterSheet`), `ValueKey('clear_merchant_filter')`.

- [ ] **Step 1: Write/update failing tests**
  Update `services_categories_search_test.dart`, `products_storefronts_test.dart`, and `discovery_storefront_auth_parity_test.dart` to test:
  - Inline domain strip & inline sort pills are NO LONGER rendered on catalog top canvas.
  - `ServicesCatalogScreen` and `ProductsCatalogScreen` render `DiscoveryTwoColumnGrid`.
  - Opening Filter sheet shows 3 web-parity blocks: Lokasi/Alamat (saved addresses & city switcher + radius toggle, draft-only until `Terapkan`), Urutkan (`services_sort_priceAsc` etc.), and 2-Pane Kategori -> Subkategori selector (switching category updates right-pane subcategories + `Pilih Semua Sub`).
- [ ] **Step 2: Run targeted tests to verify they fail**
  Run: `flutter test test/features/discovery/services_categories_search_test.dart test/features/discovery/products_storefronts_test.dart test/features/discovery/discovery_storefront_auth_parity_test.dart`
  Expected: FAIL on inline vs popup sort, 2-pane filter, and grid assertions.
- [ ] **Step 3: Implement popup filters + `1|1` grid layouts**
  1. Refactor `ServiceFilterSheet` & `ProductFilterSheet` (optionally extract shared `_FilterLocationSection` / `_TwoPaneCategorySubcategoryPicker` helper widget in `lib/features/discovery/widgets/discovery_filter_shared.dart` so logic is DRY and both files stay `< 450` lines!).
  2. Clean up `ServicesCatalogScreen` & `ProductsCatalogScreen` headers to compact Search + `Filter (N)` (+ AI icon on Jasa) + single slim location line (`📍 <label> — Ubah`) + active filter chips only when `hasActiveFilters`. Render items via `DiscoveryTwoColumnGrid`.
  3. Adopt `DiscoveryTwoColumnGrid` in `HomeCatalogFeed`, `CategoryDetailScreen`, `ProviderStorefrontScreen`, `MerchantStorefrontScreen`, and `UnifiedSearchResultsList`.
- [ ] **Step 4: Run tests to verify pass**
  Run: `flutter test test/features/discovery/`
  Expected: PASS.
- [ ] **Step 5: Commit**
  `git commit -m "feat(discovery): convert catalogs to 1|1 grids and web-parity popup filters"`

---

### Task 3: Redesign `ProductDetailScreen` (TikTok Shop + Shopee Flow, Reviews Above `1|1` Related Catalog)

**Files:**
- Modify: `lib/features/discovery/screens/product_detail_screen.dart`
- Modify: `lib/features/discovery/widgets/product_detail_sections.dart`
- Modify: `lib/features/discovery/widgets/product_delivery_status_box.dart` (or keep helper for BottomSheet/compact inline row)
- Modify: `lib/features/discovery/widgets/product_related_section.dart`
- Test: `test/features/discovery/products_storefronts_test.dart`, `test/features/discovery/discovery_storefront_auth_parity_test.dart`, `test/features/discovery/discovery_separation_and_fly_cart_test.dart`

**Interfaces:**
- Preserves: `ProductVariantCarousel` 2-way sync, `product_detail_chat_btn`, `product_detail_qty_dec/value/inc`, `related_scope_same_merchant`, `related_scope_other_merchants`, `'Produk Serupa'`, `'Jasa Terkait'`, `_cartActionKey` for `FlyToCartOverlay`.

- [ ] **Step 1: Write/update failing tests**
  Add widget tests verifying TikTok Shop/Shopee section order (`ReviewsDistributionSection` `dy` strictly `<` `ProductRelatedSection` `dy`), unified `1px`-divided transaction info card (Varian row + Delivery row + Garansi row -> opens warranty sheet), `ProductRelatedSection` renders `DiscoveryTwoColumnGrid` (`1|1`), sticky bar has `Toko` + `Chat Toko` + `+ Keranjang` + `Beli Sekarang`, and zero overflow at `360px` + `1.3x` scale.
- [ ] **Step 2: Run targeted tests to verify they fail**
  Run: `flutter test test/features/discovery/products_storefronts_test.dart test/features/discovery/discovery_storefront_auth_parity_test.dart`
  Expected: FAIL on section order & new `Toko` / unified info rows.
- [ ] **Step 3: Implement TikTok Shop + Shopee `ProductDetailScreen`**
  1. Reorder `ProductDetailScreen` vertical stack: Hero `ProductVariantCarousel` -> `ProductSummaryCard` (Harga, Escrow badge, Judul, Merek, clickable Rating/Terjual -> scrolls to Reviews) -> Unified `1px`-divided Info Card (`Pilih Varian (N)` with quick chips + drawer trigger, Delivery Status + Ubah Alamat, Garansi + detail BottomSheet) -> `ProductMerchantMiniCard` (Kunjungi Toko + PUB05 rating) -> `Spesifikasi & Kompatibilitas` + Expandable Description -> `ReviewsDistributionSection` -> `ProductRelatedSection` (`1|1` `DiscoveryTwoColumnGrid`).
  2. Upgrade `ProductRelatedSection` to render `DiscoveryTwoColumnGrid` for both `Jasa Terkait` (`ServiceCard`) and `Produk Serupa` (`ProductCard`).
  3. Upgrade `ProductStickyBottomBar` with TikTok Shop/Shopee `Toko` + `Chat Toko` + compact qty + `+ Keranjang` + `Beli Sekarang` safe at `360px`.
- [ ] **Step 4: Run tests to verify pass**
  Run: `flutter test test/features/discovery/products_storefronts_test.dart test/features/discovery/discovery_storefront_auth_parity_test.dart test/features/discovery/discovery_separation_and_fly_cart_test.dart`
  Expected: PASS.
- [ ] **Step 5: Commit**
  `git commit -m "feat(discovery): redesign ProductDetailScreen in TikTok Shop and Shopee style"`

---

### Task 4: Redesign `ServiceDetailScreen` (TikTok Shop + Shopee Flow, Reviews Above `Jasa Serupa` & `Sparepart Terkait` `1|1` Grid)

**Files:**
- Modify: `lib/features/discovery/screens/service_detail_screen.dart`
- Modify: `lib/features/discovery/widgets/service_detail_sections.dart`
- Modify: `lib/features/discovery/widgets/service_sop_warranty_card.dart`
- Test: `test/features/discovery/services_categories_search_test.dart`

**Interfaces:**
- Produces: `ServiceRelatedSection` (in `service_detail_sections.dart` or separate widget if size warrants) displaying BOTH `Jasa Serupa Lainnya` (same category/domain excluding current service) and `Sparepart Terkait` (compatible `relatedProducts`) in `DiscoveryTwoColumnGrid` (`1|1`)!
- Preserves: `ValueKey('city_coverage_dropdown')`, `ServiceMediaCarousel`, `ServiceCityCoverageBox`, `ServiceSummaryCard`, `ServiceProviderMiniCard`, `ServiceStickyActionBar`.

- [ ] **Step 1: Write/update failing tests**
  In `test/features/discovery/services_categories_search_test.dart`, add assertions verifying:
  - `ReviewsDistributionSection` renders strictly ABOVE `Jasa Serupa Lainnya` & `Sparepart Terkait`.
  - Both `Jasa Serupa Lainnya` (`ServiceCard`) and `Sparepart Terkait` (`ProductCard`) render in `DiscoveryTwoColumnGrid` (`1|1`).
  - Sticky bottom bar includes `Toko` + `Chat` + `Pesan Jasa Sekarang` with zero overflow at `360px` + `1.3x` scale.
- [ ] **Step 2: Run targeted tests to verify they fail**
  Run: `flutter test test/features/discovery/services_categories_search_test.dart`
  Expected: FAIL on `Jasa Serupa Lainnya` & section order.
- [ ] **Step 3: Implement TikTok Shop + Shopee `ServiceDetailScreen`**
  1. Reorder `ServiceDetailScreen`: Hero `ServiceMediaCarousel` -> `ServiceSummaryCard` (Rentang Harga, `Escrow S-Pay`, Judul, Domain/Kategori, clickable Rating/Order Selesai) -> Unified `1px`-divided Service Info Card (Cakupan Kota `ServiceCityCoverageBox` + SOP 4-Tahap & Scope Preview + Garansi Layanan) -> `ServiceProviderMiniCard` (Kota + Jam Operasional + PUB05 rating + `Lihat Toko`) -> Expandable Deskripsi + `ServiceSopWarrantyCard` 2x2 SOP/Scope -> `ReviewsDistributionSection` -> Bottom `1|1` Related Catalog (`Jasa Serupa Lainnya` + `Sparepart Terkait` with Fly-to-Cart!).
  2. Upgrade `ServiceStickyActionBar` with `Toko` icon + `Chat` + `Pesan Jasa Sekarang`.
- [ ] **Step 4: Run tests to verify pass**
  Run: `flutter test test/features/discovery/services_categories_search_test.dart`
  Expected: PASS.
- [ ] **Step 5: Commit**
  `git commit -m "feat(discovery): redesign ServiceDetailScreen with Shopee flow and 1|1 related grids"`

---

### Task 5: Full Comprehensive Inspection & Fresh Whole-Branch Final Review

- [ ] **Step 1: Run full static analysis, invariant checks, and full Flutter test suite**
  Commands:
  - `flutter analyze` (expect `No issues found!`)
  - `flutter test` (expect all tests pass, 0 failures, 0 skipped)
  - Invariant scan: `NET_COUNT = 0`, `BORDER_LEFT = 0`, `BIG_COUNT = 0` (`>= 1000` lines), zero stale bottom nav `'Belanja'` references.
- [ ] **Step 2: Dispatch fresh `pro` reviewer subagent on whole diff**
  Provide git diff summary + changed file list to a fresh reviewer subagent (`Model: 'pro'`) to verify spec compliance, visual hierarchy (`impeccable`), no duplication, dark/light tokens, and mobile ergonomics. Fix any Critical/Important findings and re-run verification before concluding.
