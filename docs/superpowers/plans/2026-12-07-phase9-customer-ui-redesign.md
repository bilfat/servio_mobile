# Phase 9 — Customer UI Redesign, 5-Tab Navigation & Impeccable Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign the entire Customer mobile UI in `servio_mobile` around a clean 3-layer `impeccable` visual hierarchy, Gojek-style onboarding illustrations, curved gradient Auth, center-spotlight `AI` 5-tab navigation (`[Beranda · Jasa · ✨ AI · Belanja · Profil]`), 2-icon non-profile top header, Web-styled S-Pay card without middle banner, parabolic Fly-to-Cart animation, Shopee `Profil` + `Solusi N1` Notifications + separated `CustomerSettingsScreen` (`Switch` Dark Mode) + inline `Ubah Profil`.

**Architecture:** Preserve `ServioColorTokens` brand hues (`#0F4C81`, `#3898EC`, `#F43F5E`) while shifting Customer page canvases to `surfaceSubtle` (`#F8FAFC` Light) so `#FFFFFF` cards elevate naturally, introducing `ServioDomainPalette` & `FlyToCartOverlay`, and cleanly wiring `embeddedInShell` vs focused sub-pages for `Services`, `Products`, `Orders`, and `Notifications`.

**Tech Stack:** Flutter 3.x / Dart `^3.9.2`, `phosphor_flutter`, `flutter_animate`, `shared_preferences`, existing `Provider/ChangeNotifier` controllers, `flutter test`.

**Spec:** `docs/superpowers/specs/2026-12-07-phase9-customer-ui-redesign-design.md`

## Global Constraints
- `100%` Frontend-Only: NO HTTP packages, NO network/hardware plugins in `pubspec.yaml` (`NET_COUNT=0`).
- Zero hardcoded UI tokens outside `lib/core/theme/` (`TOK_COUNT=0`: no `Color(0x...)`, `Colors.*` except `Colors.transparent`, `fontSize:`, or `BorderRadius.` literals).
- Every file under `lib/` strictly `< 1000` lines (`BIG_COUNT=0`).
- Zero `craft-floor` bans: NO one-sided vertical accent stripes on rounded cards; use full subtle borders, soft semantic tints, or colored leading icons.
- Role Worker (`lib/features/worker_portal/`, `lib/features/worker_dashboard/`) and `servio_web_13/` MUST remain completely untouched.
- Every task must run `flutter analyze` and relevant `flutter test` suites with `0` failures and verify `360px + 1.3x` Light & Dark Mode zero overflow.

## Review Focus
- `FlyToCartOverlay` animation timers & `OverlayEntry` disposal when user navigates away mid-flight must never throw disposed/ticker exceptions in widget tests.
- `OrdersHubTab` & `CustomerNotificationsScreen` pushed directly via `/orders` and `/notifications` (since no longer bottom tabs) must render inside `FocusedPageScaffold` with working Back navigation and no `No Material widget` errors.
- `ServicesCatalogScreen` & `ProductsCatalogScreen` embedded in Shell Tabs `1` & `3` must share `_locationController` / `_cartController` with `CustomerPhase1ShellScreen` so `FlyToCartOverlay` targets the shell's `ShopeeTopHeader` Cart `GlobalKey` accurately.
- `TelegramBottomBar` with 5 items + center spotlight `AI` tab must not overflow at `360px` width and `1.3x` `textScaler` in Light or Dark Mode.
- `CustomerSettingsScreen` Dark Mode `Switch` must persist & toggle `ThemeController` smoothly without breaking existing `ProfileDetailScreen` (`Ubah Profil`) avatar/name/NIK editing.

---

### Task 1: Global Surface Tokens, Multi-Hue Domain Palette, `FlyToCartOverlay` & Route Guards

**Files:**
- Modify: `lib/core/theme/app_colors.dart`
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/router/route_guards.dart`
- Modify: `lib/shared/layouts/customer_shell_scaffold.dart`
- Modify: `lib/shared/layouts/focused_page_scaffold.dart`
- Create: `lib/shared/widgets/fly_to_cart_overlay.dart`
- Test: `test/core/theme/domain_palette_and_fly_to_cart_test.dart`

**Interfaces:**
- Produces `ServioColorTokens.spayGradient` (3-stop `#F43F5E -> #6D28D9 -> #0F4C81`), `ServioColorTokens.aiStudioGradient`, `ServioColorTokens.authHeaderGradient`, and getter `Color pageCanvas(bool isDark)` (`colors.surfaceSubtle` in Light, `colors.background` in Dark).
- Produces `ServioDomainPalette.resolve(ServioColorTokens colors, String domainOrKey)` returning `({Color background, Color foreground, Color border})` across 8 distinct semantic domain palettes.
- Produces `RouteNames.customerSettings = '/settings'` (added to `authenticatedRoutes`; `customerOrders` and `notifications` removed from `customerShellRoutes` so `showsBottomBar` returns `false`).
- Produces `FlyToCartScope` / `FlyToCartOverlay.launch(BuildContext context, {required GlobalKey? sourceKey, required GlobalKey? targetCartKey, required String label, String? domainId, VoidCallback? onLanded})` with a static or inherited `ValueNotifier<int> cartBounceTick` that respects `AppMotion.shouldReduceMotion(context)` and cleans up `OverlayEntry` safely on unmount.

- [ ] **Step 1:** Write `test/core/theme/domain_palette_and_fly_to_cart_test.dart` verifying `ServioDomainPalette` returns distinct semantic colors for 8 domains (`cleaning`, `home`, `environment`, `automotive`, `maintenance`, `repair`, `sparepart`, `all`), `RouteNames.showsBottomBar(RouteNames.customerSettings) == false`, `showsBottomBar(RouteNames.customerOrders) == false`, `showsBottomBar(RouteNames.smartDiscovery) == true`, and `FlyToCartOverlay.launch` animates & disposes cleanly even if popped mid-flight.
- [ ] **Step 2:** Run `flutter test test/core/theme/domain_palette_and_fly_to_cart_test.dart` -> confirm RED.
- [ ] **Step 3:** Implement gradients & `ServioDomainPalette` in `lib/core/theme/app_colors.dart`, update `route_names.dart` & `route_guards.dart`, update `customer_shell_scaffold.dart` & `focused_page_scaffold.dart` canvas background to `isDark ? colors.background : colors.surfaceSubtle`, and build `lib/shared/widgets/fly_to_cart_overlay.dart` (3-stage parabolic curve + bounce callback).
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/core/theme/domain_palette_and_fly_to_cart_test.dart test/core/router/app_router_test.dart` (syncing `app_router_test.dart` if `showsBottomBar` assertions changed for `/orders`/`/notifications`) -> confirm PASS, commit.

---

### Task 2: 5 Gojek-Style Onboarding Illustrations (`image-generator`), Onboarding Redesign & Curved Gradient Auth

**Files:**
- Create: `assets/images/onboarding_1.png` .. `assets/images/onboarding_5.png` (via `image-generator`)
- Modify: `lib/features/onboarding/widgets/onboarding_3d_stage.dart`
- Modify: `lib/features/onboarding/widgets/onboarding_slide_card.dart`
- Modify: `lib/features/onboarding/widgets/onboarding_bottom_actions.dart`
- Modify: `lib/features/onboarding/screens/onboarding_screen.dart`
- Create: `lib/features/auth/widgets/auth_curved_gradient_header.dart`
- Modify: `lib/features/auth/screens/login_screen.dart`
- Modify: `lib/features/auth/screens/register_customer_screen.dart`
- Test: `test/features/auth/onboarding_and_curved_auth_test.dart`

**Interfaces:**
- `Onboarding3dStage` renders bundled `Image.asset('assets/images/onboarding_${slideIndex + 1}.png', fit: BoxFit.contain, errorBuilder: ...)` falling back gracefully to `OnboardingIsometricScenePainter`, wrapped in clean rounded editorial container + subtle `flutter_animate` motion.
- `AuthCurvedGradientHeader` renders wave-curved `ServioColorTokens.authHeaderGradient` header with white brand emblem, title, subtitle, and optional back button into rounded top-corner `surfaceCard` sheet (**Image 8**).

- [ ] **Step 1:** Generate the 5 editorial Gojek-style Servio illustrations (`onboarding_1.png`..`onboarding_5.png`) into `assets/images/` using `image-generator` subagent (matching `#0F4C81`, `#3898EC`, `#F43F5E` cohesive clean background).
- [ ] **Step 2:** Write `test/features/auth/onboarding_and_curved_auth_test.dart` verifying Onboarding renders 5 slides with `Onboarding3dStage` image + Image 2-style bottom sheet `Masuk` & `Buat Akun` actions, and `LoginScreen` / `RegisterCustomerScreen` render `AuthCurvedGradientHeader` + form & SSO buttons cleanly on `360px + 1.3x` Light & Dark Mode.
- [ ] **Step 3:** Implement `Onboarding3dStage`, `OnboardingSlideCard`, `OnboardingBottomActions`, `OnboardingScreen`, `AuthCurvedGradientHeader`, `LoginScreen`, and `RegisterCustomerScreen` updates.
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/features/auth/ test/features/auth/onboarding_and_curved_auth_test.dart` -> confirm PASS, commit.

---

### Task 3: 5-Tab Customer Shell (`AI` Center), Dynamic 2-Icon Top Header & Banner-Free Home with Web S-Pay Card + Multi-Color Categories

**Files:**
- Modify: `lib/shared/widgets/telegram_bottom_bar.dart`
- Modify: `lib/shared/widgets/shopee_top_header.dart`
- Modify: `lib/shared/layouts/customer_shell_scaffold.dart`
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart`
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart`
- Modify: `lib/features/customer_home/widgets/home_wallet_loyalty_strip.dart`
- Modify: `lib/features/customer_home/widgets/big_category_grid.dart`
- Modify: `lib/features/customer_home/widgets/home_catalog_feed.dart`
- Test: `test/features/customer_home/home_navigation_spay_redesign_test.dart`

**Interfaces:**
- `TelegramBottomBar` supports optional `int? spotlightIndex` (set to `2` for `Tanya AI` center orb/pill highlight) & `cartBounceTick` integration.
- `ShopeeTopHeader` supports `GlobalKey? cartIconKey` and `ValueListenable<int>? cartBounceListenable` (bounces cart button when `FlyToCartOverlay` lands), keeping **strictly 2 top-right icons** (`Keranjang` & `Chat` — no Notification icon).
- `CustomerShellScaffold.defaultNavItems` produces exact 5 items: `['Beranda', 'Jasa', 'Tanya AI', 'Belanja', 'Profil']` (`accountActionDot` true when `unreadNotifCount > 0`).
- `CustomerHomeTab` removes `AiPromoSandboxCard` and middle promo banners so layout flows: S-Pay Web-styled Card (`HomeWalletLoyaltyStrip` using `ServioColorTokens.spayGradient` + `Escrow Terproteksi` + `1. Titip Dana · 2. SOP · 3. Rilis/Refund`) -> Active Order Banner (if any) -> directly `BigCategoryGrid` (8 distinct domain colors via `ServioDomainPalette`) -> `HomeCatalogFeed` (wiring `FlyToCartOverlay` on `+ Keranjang`).

- [ ] **Step 1:** Write `test/features/customer_home/home_navigation_spay_redesign_test.dart` verifying 5 bottom tabs (`Beranda`, `Jasa`, `Tanya AI` center index 2, `Belanja`, `Profil`), top header on tabs `0,1,3` has strictly 2 action buttons (`Keranjang`, `Chat`), `CustomerHomeTab` shows Web-styled S-Pay card directly followed by `BigCategoryGrid` (NO middle `AiPromoSandboxCard` banner), distinct domain colors, and `360px + 1.3x` Light/Dark overflow safety.
- [ ] **Step 2:** Run test -> confirm RED.
- [ ] **Step 3:** Implement `TelegramBottomBar` (`spotlightIndex`), `ShopeeTopHeader` (`cartIconKey` + bounce animation), `CustomerShellScaffold`, `CustomerPhase1ShellScreen` (passing `cartIconKey`, `cartBounceTick`, `ServicesCatalogScreen(embeddedInShell: true)`, `ProductsCatalogScreen(embeddedInShell: true)`), `HomeWalletLoyaltyStrip`, `BigCategoryGrid`, `HomeCatalogFeed`, and `CustomerHomeTab`.
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/features/customer_home/` -> confirm PASS, commit.

---

### Task 4: Embedded `Jasa` & `Belanja` Catalogs, Segmented Search/Categories & `FlyToCartOverlay` Wiring

**Files:**
- Modify: `lib/features/discovery/screens/services_catalog_screen.dart`
- Modify: `lib/features/discovery/screens/products_catalog_screen.dart`
- Modify: `lib/features/discovery/screens/categories_screen.dart`
- Modify: `lib/features/discovery/screens/unified_search_screen.dart`
- Modify: `lib/features/discovery/widgets/catalog_hero_visual.dart`
- Modify: `lib/features/discovery/widgets/product_card.dart`
- Modify: `lib/features/discovery/screens/product_detail_screen.dart`
- Test: `test/features/discovery/discovery_separation_and_fly_cart_test.dart`

**Interfaces:**
- `ServicesCatalogScreen` adds `bool embeddedInShell = false` (omits `FocusedPageScaffold` AppBar when `true`) and optional `GlobalKey? cartTargetKey`.
- `ProductsCatalogScreen` adds `bool embeddedInShell = false` and optional `GlobalKey? cartTargetKey`, launching `FlyToCartOverlay` when `+ Keranjang` is tapped.
- `ProductCard` passes `GlobalKey sourceKey` to `onAddToCartWithSource(GlobalKey? sourceKey)` (preserving existing `VoidCallback? onAddToCart` backwards-compatibly!) so `FlyToCartOverlay` originates right from the tapped card/button.
- `ProductDetailScreen` shows a bounce-enabled Cart icon button (`GlobalKey`) in its AppBar and triggers `FlyToCartOverlay` on `Tambah ke Keranjang`.

- [ ] **Step 1:** Write `test/features/discovery/discovery_separation_and_fly_cart_test.dart` verifying embedded `Jasa` and `Belanja` catalog views, `CategoriesScreen` 2-segment toggle (`Layanan Jasa` vs `Suku Cadang & Produk`), `UnifiedSearchScreen` segmented domain tabs (`Semua`, `Jasa`, `Barang`, `Mitra`), and `FlyToCartOverlay` parabolic flight triggering cart badge update without timer leaks.
- [ ] **Step 2:** Run test -> confirm RED.
- [ ] **Step 3:** Implement `embeddedInShell`, segmented categories/search, `CatalogHeroVisual` `ServioDomainPalette` alignment, and `FlyToCartOverlay` wiring in `ProductCard`, `ProductsCatalogScreen`, `HomeCatalogFeed`, & `ProductDetailScreen`.
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/features/discovery/` -> confirm PASS, commit.

---

### Task 5: Shopee `Profil` (`Solusi N1`), Separated `CustomerSettingsScreen` (`Switch` Dark Mode), Inline `Ubah Profil` & Standalone `/orders` + `/notifications` Routing

**Files:**
- Modify: `lib/features/account/screens/customer_account_hub_tab.dart`
- Create: `lib/features/account/screens/customer_settings_screen.dart`
- Modify: `lib/features/account/screens/profile_detail_screen.dart`
- Modify: `lib/features/account/widgets/edit_profile_sheet.dart`
- Modify: `lib/features/account/widgets/shopee_orders_shortcut_card.dart`
- Modify: `lib/features/service_orders/screens/orders_hub_tab.dart`
- Modify: `lib/features/notifications/screens/customer_notifications_screen.dart`
- Modify: `lib/app.dart`
- Test: `test/features/account/profile_settings_edit_redesign_test.dart`

**Interfaces:**
- `CustomerAccountHubTab` takes optional `int unreadNotifCount`, `int cartCount`, `int chatUnreadCount`, renders Shopee gradient top header with **`⚙️ Pengaturan`**, **`🛒 Keranjang`**, **`💬 Chat`**, tappable Avatar/Name -> `RouteNames.customerProfile` (`Ubah Profil`), verification nudge when NIK incomplete, `ShopeeOrdersShortcutCard` + **`Notifikasi Terbaru` (`Solusi N1`)** row with unread badge, and `Dompet & Aset Saya` (NO `ThemeSwitcherTile` in Profile Hub).
- `CustomerSettingsScreen` (`session`, `themeController`, `onLogout`) provides grouped Image 5 cards with single `Switch` for `Mode Gelap`, `Switch` for `Biometrik`, links to `Ubah Profil`, `Buku Alamat`, `NIK`, `Keamanan`, `S-Pay`, `Bantuan`, & `Keluar Akun`.
- `OrdersHubTab` & `CustomerNotificationsScreen` add `bool showScaffoldAppBar = false` (enabled by `lib/app.dart` for `RouteNames.customerOrders` & `RouteNames.notifications` so opening from `Profil` shows `FocusedPageScaffold` with Back button).
- `ProfileDetailScreen` renders Image 6 `Ubah Profil` layout: centered avatar + `"Ubah"` picker + inline tappable rows (`Nama`, `Bio`, `Jenis Kelamin`, `Tanggal Lahir`, `NIK 16 Digit`, `No. Handphone`, `Email`) + Address Book section.

- [ ] **Step 1:** Write `test/features/account/profile_settings_edit_redesign_test.dart` verifying `CustomerAccountHubTab` top header 3 icons (`Pengaturan`, `Keranjang`, `Chat`), `Notifikasi Terbaru` unread badge (`Solusi N1`), NO 3-chip `ThemeSwitcherTile` in Profile, avatar/name tap opens `Ubah Profil`, gear icon opens `CustomerSettingsScreen` (`/settings`), `Mode Gelap` `Switch` toggles `ThemeController.isDark`, `/orders` & `/notifications` open with Back button, and `360px + 1.3x` overflow safety.
- [ ] **Step 2:** Run test -> confirm RED.
- [ ] **Step 3:** Implement `CustomerAccountHubTab`, `CustomerSettingsScreen`, `ProfileDetailScreen`, `EditProfileSheet`, `ShopeeOrdersShortcutCard`, standalone wrappers in `OrdersHubTab` & `CustomerNotificationsScreen`, and route updates in `lib/app.dart`.
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/features/account/ test/features/notifications/` -> confirm PASS, commit.

---

### Task 6: Anti-Monotonous `impeccable` Visual Polish Across `Orders`, `Tanya AI`, `S-Pay`, `Warranties`, `Booking`, `Cart` & `Checkout`

**Files:**
- Modify: `lib/features/service_orders/widgets/service_order_card.dart`
- Modify: `lib/features/service_orders/widgets/product_order_card.dart`
- Modify: `lib/features/service_orders/screens/orders_hub_tab.dart`
- Modify: `lib/features/ai_diagnosis/screens/ai_discovery_tab.dart`
- Modify: `lib/features/ai_diagnosis/widgets/ai_header_bar.dart`
- Modify: `lib/features/spay/widgets/spay_balance_hero_card.dart`
- Modify: `lib/features/after_sales/screens/warranties_hub_screen.dart`
- Test: `test/features/service_orders/phase9_visual_polish_test.dart`

**Interfaces:**
- Preserves all existing widget keys, callback signatures, and route transitions while upgrading:
  - `ServiceOrderCard` & `ProductOrderCard`: semantic tinted leading icon well, subtle status-tinted full card border, compact 4-dot mini progress indicator (zero one-sided vertical bar!).
  - `AiHeaderBar` & `AiDiscoveryTab`: `ServioColorTokens.aiStudioGradient` header card + multi-hue topic prompt cards (`ServioDomainPalette`).
  - `SPayBalanceHeroCard`: Web-matched crimson-indigo-navy gradient hero card (`ServioColorTokens.spayGradient`).
  - `WarrantiesHubScreen`: gradient-washed protection summary header on `surfaceSubtle` canvas.

- [ ] **Step 1:** Write `test/features/service_orders/phase9_visual_polish_test.dart` verifying `ServiceOrderCard`, `ProductOrderCard` (4-dot progress indicator & semantic icon tint), `AiDiscoveryTab` (multi-hue topic cards & gradient header), `SPayBalanceHeroCard`, and `WarrantiesHubScreen` render cleanly with zero overflow in `360px + 1.3x` Light & Dark Mode.
- [ ] **Step 2:** Run test -> confirm RED.
- [ ] **Step 3:** Apply `impeccable` visual polish across `ServiceOrderCard`, `ProductOrderCard`, `OrdersHubTab`, `AiDiscoveryTab`, `AiHeaderBar`, `SPayBalanceHeroCard`, and `WarrantiesHubScreen`.
- [ ] **Step 4:** Run `flutter analyze` + `flutter test test/features/service_orders/ test/features/ai_diagnosis/ test/features/spay/ test/features/after_sales/` -> confirm PASS, commit.

---

### Task 7: Full Test Suite Sync, End-to-End Regression & Final `impeccable` Verification Gate

**Files:**
- Modify: `test/widget_test.dart`
- Modify (only if existing assertions reference old tab order/header/theme tile locations): `test/features/customer_home/customer_home_discovery_ai_test.dart`, `test/features/account/`, `test/features/notifications/`

**Interfaces:**
- Syncs `widget_test.dart` E2E journeys for Phase 9: Onboarding illustrations, Curved Auth, 5-tab `[Beranda · Jasa · Tanya AI · Belanja · Profil]`, 2-icon non-profile top header, `Fly-to-Cart` add-to-cart, `Profil` -> `/orders` & `/notifications` & `/settings` (`Switch` Dark Mode) & `/profile` (`Ubah Profil`).

- [ ] **Step 1:** Run full `flutter test` to identify every existing test asserting old tab indices (`Pesanan` tab 2 / `Notif` tab 3 / 3-button `ThemeSwitcherTile` in Profile / `AiPromoSandboxCard` on Home).
- [ ] **Step 2:** Update affected Customer tests & expand `test/widget_test.dart` with Phase 9 Customer Redesign E2E tests (keeping every functional assertion strong — zero relaxed assertions!).
- [ ] **Step 3:** Run FULL `flutter analyze`, FULL `flutter test` (`0` failures, `0` skipped), run `TOK_COUNT=0`, `BIG_COUNT=0`, `NET_COUNT=0`, verify Worker tests + `lib/main.dart` + `servio_web_13/src/` untouched, update `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md`, and commit cleanly.
