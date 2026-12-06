# Phase 4 Implementation Plan — Customer Cart, Multi-Merchant Checkout, Order Barang (`05A`), Shipment Tracking & S-Pay Wallet (`CUST-16`..`CUST-21`)

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete Customer e-commerce & refund wallet subsystem for **SERVIO Mobile** (`servio_mobile`): Shopping Cart (`CUST-16`), Multi-Merchant Product Checkout (`CUST-17`), Multi-Merchant Product Payment (`CUST-18`), Order Barang `05A` Detail with 4-Photo POD & 9 Modals (`CUST-19`), Shipment Tracking (`CUST-20`), and Refund-Only S-Pay Wallet with 2-Stage Withdrawal (`CUST-21`), synchronized end-to-end with `CartController`, `OrdersHubTab`, and `ServioApp`.

**Architecture:** 100% frontend-only Flutter architecture extending `CartController`, `LocationController`, `AppSessionController`, and `OrdersHubTab`. Dedicated `ProductOrderController` and `SPayWalletController` (`ChangeNotifier`) manage `05A` checkout/order/shipment state and refund-only S-Pay balances, bank verifications, and BI-FAST withdrawals, ensuring confirmed cancellations and refund-based returns immediately credit S-Pay and live-sync `OrdersHubTab`'s `Pesanan Barang` cards.

**Tech Stack:** Flutter 3.35.4 (Dart 3.9.2), `phosphor_flutter`, `flutter_animate`, `shared_preferences`, `lib/core/theme/` tokens, `assets/images/logo_spay.png`, `flutter_test` + `google_fonts` offline test config.

**Spec & Reference Documents:**
- Full Mobile Frontend PRD: [docs/PRD_FRONTEND.md](../../PRD_FRONTEND.md) (`CUST-16`..`CUST-21`)
- Detailed Analysis: [docs/customer/05-CART-CHECKOUT-ORDER-BARANG-DAN-SPAY.md](../../customer/05-CART-CHECKOUT-ORDER-BARANG-DAN-SPAY.md)
- Navigation & Bottom Bar Visibility: [docs/navigasi-menu.md](../../navigasi-menu.md)
- Design System: [docs/design.md](../../design.md)
- Strict Rules: [docs/rules.md](../../rules.md) & [AGENTS.md](../../../AGENTS.md)

---

## Global Constraints
- **Workspace Scope Guard:** Edit ONLY files inside `d:\website latihan\servio\servio_mobile\`. NEVER modify `d:\website latihan\servio\servio_web_13\`.
- **100% Frontend-Only:** Zero backend HTTP requests, zero database drivers, zero native OS image-picker/camera SDK calls (simulate return attachment uploads up to `3` photos cleanly in Dart state).
- **Single Theme Folder Rule (`lib/core/theme/`):** ZERO hardcoded `Color(0x...)`, `Colors.*` (except pre-existing `Colors.transparent` ink wrappers in `lib/shared/widgets/`), raw `fontSize:`, or `BorderRadius.` constructors anywhere inside `lib/features/`, `lib/shared/`, or `lib/app.dart`.
- **Modular & Strictly Under 1000 Lines:** Every `.dart` file MUST remain strictly `< 1000` lines (target `<= 400` lines per file); extract helper sections/models cleanly when approaching ~360 lines.
- **S-Pay Refund-Only Rule:** `SPayWalletController` and `SPayWalletScreen` enforce `REFUND_ONLY`: zero Top-Up UI/methods and zero Checkout-spend option (`>= Rp 20.000` bank withdrawal only, `min <= amount <= availableBalance`).
- **Responsive Overflow & 48dp Touch Target Gate:** Every screen and modal must pass `360px` width + `textScaler: TextScaler.linear(1.3)` in Dark Mode with zero `RenderFlex` overflows or `Stack` overlaps and `minHeight: 48` on interactive controls.
- **Timer & Controller Hygiene:** Cancel every `Timer` (checkout 6h timer, QR/VA expiry, simulated payment verification, 48h delivery auto-complete banner timer) and dispose every `TextEditingController` and `_owned*` controller in `dispose()`.

## Review Focus
1. **S-Pay Refund-Only Integrity & 2-Stage Withdrawal Guard:** `SPayWalletController` & UI must never expose Top-Up or Checkout Spend, must keep `"Cairkan Refund"` disabled below `Rp 20.000`, must reject unverified banks, and must require calculating transfer quote (Stage 1) before submitting withdrawal (Stage 2); pinned in Tasks 2 and 6 tests.
2. **Cart Selection, Stock Clamping & Multi-Merchant Checkout Sync:** Selecting partial cart items must keep unselected items in `CartController` after `"Buat Pesanan & Bayar"`, clamp quantity strictly to `1..stock`, and push new `PAYMENT_PENDING` product orders live into `OrdersHubTab` (`Pesanan Barang`); pinned in Tasks 1, 2, 3, and 7 tests.
3. **05A Cancellation State-Rules Across Canonical Statuses:** `CREATED`/`PAYMENT_PENDING` cancels entire checkout group (`CancelUnpaidCheckoutModal`), `CONFIRMED` issues 100% direct S-Pay refund (`CancelConfirmedModal`), `PROCESSING` submits 12h SLA request (`RequestCancellationModal`), `PACKED+` closes cancellation, and `DELIVERED` enables `ConfirmDeliveredModal` + 48h auto-complete timer; pinned in Tasks 2 and 5 tests.
4. **Checkout/Payment Terminal States & Countdown Timer Safety:** `ProductPaymentScreen` must clearly differentiate `PAID`, `EXPIRED`, `CANCELLED`, and `FAILED` from `PENDING` (never showing `"Lunas"` on cancelled/expired checkouts and stopping timers on terminal/paid states); pinned in Task 4 tests.
5. **Guest Boundary & Navigation Hygiene:** Guests can browse `/cart`, yet tapping Checkout on `/cart` or navigating directly to `/checkout/products`, `/payments/products/:id`, `/orders/products/:id`, `/tracking/shipment/:id`, or `/spay` must redirect to `/auth/login` with `returnUrl` preservation; pinned in Tasks 3 and 7 tests.

---

### Task 1: Phase 4 Routing (`RouteNames`), Extended `CartController` Grouping, `05A` & `S-Pay` Models, and Mock Repositories

**Files:**
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/state/cart_controller.dart`
- Create: `lib/features/product_orders/models/product_order_enums.dart`
- Create: `lib/features/product_orders/models/product_order_models.dart`
- Create: `lib/features/spay/models/spay_models.dart`
- Create: `lib/data/mock/mock_product_orders_05a.dart`
- Create: `lib/data/mock/mock_spay_wallet.dart`
- Modify: `test/core/router/app_router_test.dart`
- Test: `test/features/product_orders/phase4_models_and_cart_test.dart`

**Interfaces:**
- Consumes: `ProductOrderStatus`, `ProductOrderSummaryModel`, `MockServiceCycleDocs`, `MockProducts`, `MockProvidersMerchants`, `RouteGuards`
- Produces:
  - `RouteNames.productPayment`, `RouteNames.productOrderDetail`, `RouteNames.shipmentTracking`, `RouteNames.checkoutProductsWith`
  - Extended `CartController`: `CartStoreGroup`, `groupedByMerchant`, `selectedItems`, `isAllSelected`, `isMerchantSelected`, `selectAll`, `selectMerchant`, `clearCheckedOutItems`, plus optional `relatedServiceId`/`relatedServiceTitle` on `CartLineItem`
  - Canonical `05A` enums & models (`CanonicalOrderStatus`, `CheckoutPaymentStatus`, `DeliveryCourierOption`, `ProductPaymentChannel`, `PodEvidence`, `ShipmentCheckpoint`, `ProductOrderModel`, `CheckoutGroupModel`)
  - Refund-Only `S-Pay` models (`SPayRefundStatus`, `SPayRefundSource`, `SPayMovementType`, `BankVerificationStatus`, `WithdrawalStatus`, `SupportedBank`, `SPayRefundItem`, `SPayMovementItem`, `BankDestinationModel`, `WithdrawalQuoteModel`, `WithdrawalRequestModel`)

- [ ] **Step 1: Write failing unit tests for Phase 4 routes, `CartController` merchant grouping/selection/clearing, `05A` & `S-Pay` models, and mock datasets**

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/core/router/app_router_test.dart test/features/product_orders/phase4_models_and_cart_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `RouteNames`, `CartController` extensions, `05A` & `S-Pay` models, and mock repositories (`< 400` lines/file)**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test test/core/router/app_router_test.dart test/features/product_orders/phase4_models_and_cart_test.dart ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 1**

---

### Task 2: `ProductOrderController` (`05A` State Machine) & `SPayWalletController` (Refund-Only Ledger & 2-Stage Withdrawals)

**Files:**
- Create: `lib/features/spay/controllers/spay_wallet_controller.dart`
- Create: `lib/features/product_orders/controllers/product_order_transitions.dart`
- Create: `lib/features/product_orders/controllers/product_order_controller.dart`
- Test: `test/features/product_orders/phase4_controllers_test.dart`

**Interfaces:**
- Consumes: `CartController`, `SavedAddress`/`ActiveLocation`, `DistanceCalculator`, `MockProductOrders05a`, `MockSpayWallet`, `ProductOrderSummaryModel`
- Produces:
  - `SPayWalletController` (`availableBalance`, `withdrawalLocked`, `pendingRefundTotal`, `refunds`, `movements`, `banks`, `withdrawals`, `creditRefund`, `addBankAccount`, `verifyBankAccount`, `quoteWithdrawal`, `submitWithdrawal`, `resetForLogout`)
  - `ProductOrderController` (`orders`, `checkouts`, `orderSummaries`, `createCheckoutFromCart`, `switchPaymentChannel`, `regenerateQr`, `verifyCheckoutPayment`, `cancelUnpaidCheckout`, `cancelConfirmedOrder`, `requestCancellationProcessing`, `confirmDelivered`, `submitProductReturn`, `submitWarrantyClaim`, `submitOrderReview`, `advanceShipmentCheckpoint`, `resetForLogout`)

- [ ] **Step 1: Write failing unit tests for multi-merchant checkout creation, partial cart clear, payment verification, `CONFIRMED` 100% S-Pay refund sync, `PROCESSING` SLA cancel, `DELIVERED` confirm, `ProductReturn`, `S-Pay` 2-stage withdrawal validation (`>= 20.000`, `verified` bank), and `orderSummaries` mapping**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/product_orders/phase4_controllers_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `SPayWalletController`, `ProductOrderTransitions`, and `ProductOrderController` (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 2**

---

### Task 3: Keranjang Belanja (`/cart`, `CUST-16`) & Multi-Merchant Checkout Produk (`/checkout/products`, `CUST-17`)

**Files:**
- Create: `lib/features/cart/widgets/cart_item_row.dart`
- Create: `lib/features/cart/widgets/cart_merchant_group_card.dart`
- Create: `lib/features/cart/widgets/cart_sticky_summary_bar.dart`
- Create: `lib/features/cart/screens/cart_screen.dart`
- Create: `lib/features/checkout/widgets/checkout_address_card.dart`
- Create: `lib/features/checkout/widgets/checkout_merchant_card.dart`
- Create: `lib/features/checkout/widgets/payment_channel_selector_sheet.dart`
- Create: `lib/features/checkout/screens/product_checkout_screen.dart`
- Test: `test/features/cart/cart_and_checkout_test.dart`

**Interfaces:**
- Consumes: `CartController`, `LocationController`, `AppSessionController`, `ProductOrderController`, `LocationPickerSheet`, `FocusedPageScaffold`, `ServioBottomSheet`, `ServioButton`, `EmptyStateView`, `StatusBadge`, `CurrencyFormatter`, `DistanceCalculator`
- Produces: Complete `CartScreen` (`Pilih Semua`, store & item checkboxes, `1..stock` stepper, delete, related-service badge, empty cart CTA, Guest gate on Checkout) and `ProductCheckoutScreen` (mandatory address + change sheet, per-merchant courier `MERCHANT_DELIVERY`/`GOSEND` & notes, 6 payment channels, full cost breakdown, `"Buat Pesanan & Bayar"` -> `/payments/products/:checkoutId`).

- [ ] **Step 1: Write failing widget tests for `CartScreen` grouping/checkboxes/stock clamping/empty state/Guest gate & `ProductCheckoutScreen` courier switch/merchant notes/channel picker/checkout submit + `360px` Dark `1.3x` overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/cart/cart_and_checkout_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all modular `cart` and `checkout` widgets & screens (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 3**

---

### Task 4: Pembayaran Produk Multi-Merchant (`/payments/products/:paymentId`, `CUST-18`)

**Files:**
- Create: `lib/features/checkout/widgets/payment_instruction_panel.dart`
- Create: `lib/features/checkout/widgets/payment_success_view.dart`
- Create: `lib/features/checkout/screens/product_payment_screen.dart`
- Test: `test/features/checkout/product_payment_screen_test.dart`

**Interfaces:**
- Consumes: `ProductOrderController`, `PaymentChannelSelectorSheet`, `CountdownTimerPill`, `FocusedPageScaffold`, `ServioButton`, `StatusBadge`, `EmptyStateView`, `FloatingToast`
- Produces: `ProductPaymentScreen` supporting `PENDING` (dual 6h checkout & channel timers, `QRIS` + regenerate QR, VA copy, Mandiri Biller/Bill Key, merchant allocations, `Ganti Metode Pembayaran`, simulated `Cek Status Pembayaran` -> `PAID`, `Batalkan Pesanan`), `PAID` (`PaymentSuccessView` + `"Lihat Pesanan Saya"` & `"Lihat Kwitansi"`), and safe terminal views for `EXPIRED` / `CANCELLED` / `FAILED`.

- [ ] **Step 1: Write failing widget tests covering `PENDING` QRIS/VA/Mandiri instructions, regenerate QR, switch channel, simulated `PAID` -> `PaymentSuccessView` & receipt, cancel unpaid checkout, expired/cancelled views, timer disposal, & `360px` Dark `1.3x` overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/checkout/product_payment_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `PaymentInstructionPanel`, `PaymentSuccessView`, and `ProductPaymentScreen` (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 4**

---

### Task 5: Detail Order Barang `05A` (`/orders/products/:orderId`, `CUST-19`) & Tracking Pengiriman (`/tracking/shipment/:shipmentId`, `CUST-20`)

**Files:**
- Create: `lib/features/product_orders/widgets/pod_gallery_card.dart`
- Create: `lib/features/product_orders/widgets/product_order_status_stepper.dart`
- Create: `lib/features/product_orders/widgets/product_order_action_sheets.dart`
- Create: `lib/features/product_orders/widgets/product_return_sheet.dart`
- Create: `lib/features/product_orders/screens/product_order_detail_screen.dart`
- Create: `lib/features/product_orders/widgets/shipment_manifest_timeline.dart`
- Create: `lib/features/product_orders/screens/shipment_tracking_screen.dart`
- Test: `test/features/product_orders/product_order_detail_and_tracking_test.dart`

**Interfaces:**
- Consumes: `ProductOrderController`, `SPayWalletController`, `FocusedPageScaffold`, `CountdownTimerPill`, `ServioBottomSheet`, `ServioButton`, `StatusBadge`, `EmptyStateView`, `FloatingToast`
- Produces:
  - `ProductOrderDetailScreen`: 6h/48h timers, canonical `05A` status stepper (`CREATED..COMPLETED|CANCELLED`), address/items/shipping/4-photo POD + Lightbox viewer, price & refund banners, and all 9 integrated modals (`CancelUnpaidCheckoutModal`, `CancelConfirmedModal`, `RequestCancellationModal`, `ConfirmDeliveredModal`, `ReceiptModal`, `TrackingModal`, `ProductReturnModal`, `WarrantyClaimModal`, `OrderReviewModal`).
  - `ShipmentTrackingScreen`: courier, copyable tracking code, status badge, recipient POD summary, chronological manifest timeline, simulated step progression, and empty fallback.

- [ ] **Step 1: Write failing widget tests covering `05A` status rules, 4-photo POD Lightbox, all 9 modals (`CancelConfirmedModal` -> S-Pay refund, `RequestCancellationModal` 12h SLA, `ConfirmDeliveredModal`, `ProductReturnModal` 3-photo cap & min 10-char description), `ShipmentTrackingScreen`, & `360px` Dark `1.3x` overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/product_orders/product_order_detail_and_tracking_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement modular `product_orders` widgets, 9 modals, and both screens (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 5**

---

### Task 6: Dompet Refund S-Pay (`/spay`, `CUST-21`)

**Files:**
- Create: `lib/features/spay/widgets/spay_balance_hero_card.dart`
- Create: `lib/features/spay/widgets/spay_tabs_section.dart`
- Create: `lib/features/spay/widgets/refund_detail_sheet.dart`
- Create: `lib/features/spay/widgets/add_bank_account_sheet.dart`
- Create: `lib/features/spay/widgets/spay_withdraw_sheet.dart`
- Create: `lib/features/spay/screens/spay_wallet_screen.dart`
- Test: `test/features/spay/spay_wallet_screen_test.dart`

**Interfaces:**
- Consumes: `SPayWalletController`, `FocusedPageScaffold`, `GlassContainer`, `StatusBadge`, `ServioButton`, `ServioBottomSheet`, `ServioTextField`, `CurrencyFormatter`, `assets/images/logo_spay.png`
- Produces: Complete `SPayWalletScreen` enforcing `REFUND_ONLY` rules (Sky disclaimer banner + logo, Hero balance with eye mask & `withdrawalLocked`, 3 KPI cards, 4 tabs: `Riwayat Refund` + `RefundDetailSheet`, `Riwayat Mutasi Saldo`, `Rekening Bank` + inline verify, `Riwayat Pencairan`, `AddBankAccountSheet` [7 banks, digits-only], and 2-stage `SPayWithdrawSheet` [`20rb|50rb|100rb|Tarik Semua`, min `Rp 20.000`, BI-FAST quote -> submit]).

- [ ] **Step 1: Write failing widget tests for `SPayWalletScreen` (`REFUND_ONLY` disclaimer, eye mask, `< 20.000` withdraw disabled, 4 tabs, `RefundDetailSheet`, `AddBankAccountSheet` + verify demo, 2-stage `SPayWithdrawSheet`, & `360px` Dark `1.3x` overflow safety)**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/spay/spay_wallet_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 6 modular `spay` widgets & screen (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 6**

---

### Task 7: Full Phase 4 `ServioApp` Wiring, Live S-Pay & `OrdersHubTab` Sync, and End-to-End Integration Verification

**Files:**
- Modify: `lib/app.dart` (own & dispose `ProductOrderController` and `SPayWalletController`, wire `/cart`, `/checkout/products`, `/payments/products/:id`, `/orders/products/:id`, `/tracking/shipment/:id`, `/spay`, share controllers across `CustomerPhase1ShellScreen` & routes)
- Modify: `lib/features/customer_home/widgets/home_wallet_loyalty_strip.dart` (live S-Pay balance from `SPayWalletController`)
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart` (pass live `SPayWalletController` balance to `HomeWalletLoyaltyStrip`)
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (inject `ProductOrderController` & `SPayWalletController`, sync `activeOrdersCount`, wire `resetForLogout()` cleanly)
- Modify: `lib/features/service_orders/screens/orders_hub_tab.dart` & `lib/features/service_orders/widgets/product_order_card.dart` (read live `ProductOrderController.orderSummaries` when injected and route cards/quick CTAs to `/orders/products/:id`, `/payments/products/:id`, `/tracking/shipment/:id` + inline modals)
- Modify: `test/widget_test.dart` (Guest redirect on `/checkout/products` & `/spay`, plus full Authenticated Customer Phase 4 E2E journey: Product Detail -> Cart -> Multi-Merchant Checkout -> Product Payment -> OrdersHub `Pesanan Barang` -> `05A` Order Detail & `ConfirmDelivered` / `CancelConfirmed` -> `SPayWalletScreen` refund & 2-stage withdrawal)

**Interfaces:**
- Consumes: `AppRouter`, `ServioRouteBuilders`, `ServioPatternRoute`, `CartController`, `ProductOrderController`, `SPayWalletController`
- Produces: Complete end-to-end Phase 4 runnable application with live cross-screen cart, `05A` order, shipment tracking, and S-Pay refund/withdrawal sync.

- [ ] **Step 1: Write failing end-to-end Phase 4 integration test in `test/widget_test.dart`**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Wire all Phase 4 routes, controllers, Home S-Pay balance, and `OrdersHubTab` `05A` handoffs across `lib/app.dart`, `customer_home/`, `service_orders/`, and `test/widget_test.dart`**

- [ ] **Step 4: Run full `flutter test`, `flutter analyze`, hardcoded token scan, and `< 1000` line-count verification**

Run:
```powershell
flutter test
flutter analyze
Get-ChildItem -Recurse "lib" -Filter "*.dart" | Where-Object { (Get-Content $_.FullName).Count -ge 1000 }
```
Expected: All tests PASS, `No issues found!`, `0` files `>= 1000` lines, `0` hardcoded theme tokens outside `lib/core/theme/`, and `servio_web_13/` untouched.

- [ ] **Step 5: Commit Task 7**
