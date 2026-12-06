# Phase 3 Implementation Plan — Customer Booking Wizard, Orders Hub (`05B`), Live Tracking & Service Cycle (`CUST-11`..`CUST-15`)

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete Customer service-booking and `05B` lifecycle experience for **SERVIO Mobile** (`servio_mobile`): 4-Step Booking Wizard (`CUST-11`), Orders Hub Tab `Pesanan` (`CUST-12`), Service Order Detail `05B` with all 25 sub-statuses, 14 lifecycle stages & interactive sheets (`CUST-13`), Live Technician Tracking (`CUST-14`), and Quotation / Proof / Completion / Service Payment (`CUST-15`), all wired end-to-end into `ServioApp` and `CustomerPhase1ShellScreen`.

**Architecture:** 100% frontend-only Flutter architecture extending the existing `AppSessionController`, `LocationController`, `CartController`, and shared theme/layout system (`lib/core/theme/`, `lib/shared/`). A centralized `ServiceOrderController` (`ChangeNotifier`) manages bookings, `05B` order state transitions (including `SparepartSource` recalculation, diagnosis approval/rejection, payment confirmation, escrow completion release, follow-up Rp 0 draft creation, and review submission), alongside lightweight `ProductOrderSummaryModel` items so the 7 `Pesanan Barang` tabs in `OrdersHubTab` are immediately navigable before Phase 4 expands full `05A` detail.

**Tech Stack:** Flutter 3.35.4 (Dart 3.9.2), `phosphor_flutter`, `flutter_animate`, `shared_preferences`, `lib/core/theme/` tokens, `flutter_test` + `google_fonts` offline test config.

**Spec & Reference Documents:**
- Full Mobile Frontend PRD: [docs/PRD_FRONTEND.md](../../PRD_FRONTEND.md) (`CUST-11`..`CUST-15`)
- Detailed Analysis: [docs/customer/04-BOOKING-DAN-ORDER-JASA.md](../../customer/04-BOOKING-DAN-ORDER-JASA.md)
- Navigation & Bottom Bar Visibility: [docs/navigasi-menu.md](../../navigasi-menu.md)
- Design System: [docs/design.md](../../design.md)
- Strict Rules: [docs/rules.md](../../rules.md) & [AGENTS.md](../../../AGENTS.md)

---

## Global Constraints
- **Workspace Scope Guard:** Edit ONLY files inside `d:\website latihan\servio\servio_mobile\`. NEVER modify `d:\website latihan\servio\servio_web_13\`.
- **100% Frontend-Only:** Zero backend HTTP requests, zero database drivers, zero OS camera/file-picker plugin dependencies; simulate file attachments, GPS tracking, and QRIS/VA verification cleanly in local Dart state.
- **Single Theme Folder Rule (`lib/core/theme/`):** ZERO hardcoded `Color(0x...)`, `Colors.*` (except existing `Colors.transparent` ink wrappers in Phase 1 shared widgets), raw `fontSize:`, or `BorderRadius.` constructors anywhere inside `lib/features/`, `lib/shared/`, or `lib/app.dart`. Use `context.servioColors`, `context.servioText`, `AppSpacing`, `AppRadius`, `AppShadows`, `AppTypography.tabularStyle`, `CurrencyFormatter.formatIdr`, and `CountdownTimerPill`.
- **Modular & Strictly Under 1000 Lines:** Every `.dart` file MUST remain strictly `< 1000` lines (target `<= 400` lines per file); extract sub-widgets/helpers whenever a screen or modal grows past ~350 lines.
- **Responsive Overflow & Touch Target Gate:** Every screen and bottom sheet must pass `360px` width + `textScaler: TextScaler.linear(1.3)` in Dark Mode with zero `RenderFlex` overflows or `Stack` overlaps, and interactive buttons/chips must enforce `minHeight: 48` (`48x48dp` on icon actions).
- **Safe Teardown & Timers:** Any simulated payment/tracking `Timer` must be canceled cleanly on `dispose()` so widget tests never trip pending-timer assertions; owned vs injected `ChangeNotifier` controllers must only dispose `_owned*` instances.

## Review Focus
1. **Guest Access Boundary Enforcement:** Guests attempting to access `/bookings`, `/bookings/:id`, `/bookings/new`, `/orders`, `/orders/:id`, `/tracking/service/:id`, `/quotations/:id`, `/proof/:id`, `/completion/:id`, or `/payments/:id` MUST redirect to `/auth/login` with preserved `returnUrl`; pinned by unit & widget tests in Tasks 1 and 7.
2. **All 25 Sub-Statuses & 14 Stages Safety:** Every `ServiceOrderSubStatus` value—including all 7 `CANCELLED_*` branches and `IN_PROGRESS` branches—must map deterministically to a semantic stage (`1..14`), primary/secondary CTAs, and responsible party without uncaught enum switch omissions; pinned in Task 1 and Task 4 tests.
3. **Sparepart Source Recalculation (`Milik Pelanggan = Rp 0`):** Switching a sparepart item in `SparepartSourceModal` between `Dari Bengkel Provider`, `Beli di Toko SERVIO`, and `Milik Pelanggan Sendiri` must immediately recalculate item line cost (`0` for customer-owned), diagnosis total, and version number without leaving stale totals in `DiagnosisReviewModal` or `ServiceOrderDetailScreen`; pinned in Tasks 1 and 5 tests.
4. **Booking Wizard Step Validation & Coverage Guard:** Step 1 (`brand >= 2`, `issueDetails >= 5`, max `5` attachments), Step 2 (`street >= 5`, `COVERED` vs `NOT_COVERED` radius check), Step 3 (`NANTI` date >= today), and Step 4 (`paymentMethod` when `diagnosisFee > 0`, `termsAccepted == true`) must block invalid progression and create a real order visible immediately in `OrdersHubTab` and `ServiceOrderDetailScreen`; pinned in Task 2 and Task 7 tests.
5. **Lifecycle Timer & Sub-Screen Navigation Cleanup:** Payment `1800s` countdown, Quotation `2h` countdown, Proof revision dialog validation (`revisionNotes`), and Tracking simulation timers must dispose cleanly without pending timers, and `/bookings/:id` redirect or `/payments/:id` completion must not trap the user in duplicate shells; pinned in Tasks 6 and 7 tests.

---

### Task 1: Phase 3 Routing, `05B` State Machine Models, Product-Order Summary Seed & `ServiceOrderController`

**Files:**
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/router/route_guards.dart`
- Create: `lib/features/service_orders/models/service_order_enums.dart`
- Create: `lib/features/service_orders/models/service_order_models.dart`
- Create: `lib/features/service_orders/models/product_order_summary_model.dart`
- Create: `lib/data/mock/mock_service_orders.dart`
- Create: `lib/data/mock/mock_service_orders_extra.dart`
- Create: `lib/data/mock/mock_service_cycle_docs.dart`
- Create: `lib/features/service_orders/controllers/service_order_controller.dart`
- Modify: `test/core/router/app_router_test.dart`
- Test: `test/features/service_orders/service_order_state_machine_test.dart`

**Interfaces:**
- Consumes: `AppConstants`, `CurrencyFormatter`, `DistanceCalculator`, `AppSessionController`
- Produces:
  - `RouteNames` constants & builders (`bookings`, `bookingDetail`, `bookingsNewWith`, `orderDetail`, `trackingService`, `quotationDetail`, `proofReview`, `serviceCompletion`, `servicePayment`) + `RouteGuards` protection for `/bookings*`, `/quotations/*`, `/proof/*`, `/completion/*`, `/payments/*`
  - `ServiceOrderMainStatus`, `ServiceOrderSubStatus` (25 values), `SparepartSource`, `ServicePaymentMethod`, `ServiceOrderStage` (14 stages + resolver)
  - `ServiceOrderModel`, `ServiceOrderDiagnosis`, `ServiceOrderSparepartItem`, `ServiceOrderProof`, `QuotationModel`, `ProofReviewModel`, `ProductOrderSummaryModel`
  - `ServiceOrderController` (`createBooking`, `payOrder`, `approveDiagnosis`, `rejectDiagnosis`, `updateSparepartSources`, `confirmCompletion`, `cancelOrder`, `createFollowUpBooking`, `acceptQuotation`, `negotiateQuotation`, `approveProof`, `requestProofRevision`, `submitReview`, `advanceTrackingStage`)

- [ ] **Step 1: Write failing router & `05B` state-machine unit tests (25 sub-statuses, 14 stages, sparepart Rp 0 recalculation, diagnosis/completion/follow-up transitions, Guest route guards)**

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/core/router/app_router_test.dart test/features/service_orders/service_order_state_machine_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `RouteNames`, `RouteGuards`, `service_orders/models/*`, mock repositories (`mock_service_orders*`, `mock_service_cycle_docs.dart`), and `ServiceOrderController`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test test/core/router/app_router_test.dart test/features/service_orders/service_order_state_machine_test.dart ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 1**

---

### Task 2: Booking List (`/bookings`) & 4-Step Booking Wizard (`/bookings/new`) (`CUST-11`)

**Files:**
- Create: `lib/features/bookings/models/booking_wizard_state.dart`
- Create: `lib/features/bookings/widgets/wizard_step1_issue.dart`
- Create: `lib/features/bookings/widgets/wizard_step2_location.dart`
- Create: `lib/features/bookings/widgets/wizard_step3_schedule.dart`
- Create: `lib/features/bookings/widgets/wizard_step4_summary.dart`
- Create: `lib/features/bookings/screens/booking_wizard_screen.dart`
- Create: `lib/features/bookings/screens/bookings_list_screen.dart`
- Test: `test/features/bookings/booking_wizard_test.dart`

**Interfaces:**
- Consumes: `MockServices`, `MockProvidersMerchants`, `LocationController`, `ServiceOrderController`, `DistanceCalculator`, `FocusedPageScaffold`, `ServioButton`, `StatusBadge`, `ServioBottomSheet`
- Produces: Complete `BookingsListScreen` (4 filter tabs + cards) and 4-step `BookingWizardScreen` (media cap 5 <= 10MB, address book sheet & `COVERED`/`NOT_COVERED` check, `SEKARANG`/`NANTI` 24h schedule + 12 quick slots, survey fee + payment method + terms checkbox -> creates order & routes to `/orders/:id`).

- [ ] **Step 1: Write failing widget tests for `BookingWizardScreen` validation, 5-attachment cap, out-of-coverage location check, 24h schedule chips, conditional payment selector, order creation redirect, `BookingsListScreen` tabs, & 360px Dark Mode 1.3x overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/bookings/booking_wizard_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement modular `bookings` model, 4 step widgets, and both screens (`< 400` lines/file, theme tokens only)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 2**

---

### Task 3: Tab `Pesanan` Hub (`/orders`) & Live Shell / `ActiveOrderBanner` Integration (`CUST-12`)

**Files:**
- Create: `lib/features/service_orders/widgets/order_status_tabs.dart`
- Create: `lib/features/service_orders/widgets/service_order_card.dart`
- Create: `lib/features/service_orders/widgets/product_order_card.dart`
- Create: `lib/features/service_orders/screens/orders_hub_tab.dart`
- Modify: `lib/features/customer_home/widgets/active_order_banner.dart`
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart`
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire Tab 2 `OrdersHubTab`, dynamic `activeOrdersCount`, optional `ServiceOrderController`)
- Test: `test/features/service_orders/orders_hub_tab_test.dart`

**Interfaces:**
- Consumes: `ServiceOrderController`, `MockServiceCycleDocs`, `AppSessionController`, `EmptyStateView`, `StatusBadge`, `CurrencyFormatter`, `RouteNames`
- Produces: `OrdersHubTab` with `Garansi & Klaim` shortcut, `Pesanan Jasa` (6 tabs + `Penilaian` subfilter) vs `Pesanan Barang` (7 tabs + `Penilaian` subfilter), live `ActiveOrderBanner` driven by `ServiceOrderController`, and live `activeOrdersCount` badge in `CustomerPhase1ShellScreen`.

- [ ] **Step 1: Write failing widget tests for `OrdersHubTab` domain toggle, all 6 Jasa / 7 Barang tabs, `Penilaian` subfilters, empty states, live `ActiveOrderBanner` & `CustomerPhase1ShellScreen` badge, plus 360px Dark 1.3x overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/orders_hub_tab_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement modular `OrdersHubTab`, cards, `OrderStatusTabs`, and wire into `CustomerHomeTab` + `CustomerPhase1ShellScreen`**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 3**

---

### Task 4: Detail Order Jasa `05B` Core Screen, 14-Stage Banner, Dynamic Hero Panel & Timeline (`CUST-13` Part 1)

**Files:**
- Create: `lib/features/service_orders/widgets/service_stage_banner.dart`
- Create: `lib/features/service_orders/widgets/current_order_status_panel.dart`
- Create: `lib/features/service_orders/widgets/service_timeline_card.dart`
- Create: `lib/features/service_orders/widgets/service_order_info_cards.dart`
- Create: `lib/features/service_orders/screens/service_order_detail_screen.dart`
- Test: `test/features/service_orders/service_order_detail_test.dart`

**Interfaces:**
- Consumes: `ServiceOrderController`, `FocusedPageScaffold`, `CountdownTimerPill`, `GlassContainer`, `StatusBadge`, `EmptyStateView`
- Produces: `ServiceOrderDetailScreen` (reusable action slots for modals & sub-screens, expandable 14-stage stepper, semantic status hero across all 25 sub-statuses, technician card, diagnosis/cost summary, before-after proof preview, 8-step vertical timeline + audit log, full breakdown & complaint card, `SRV-`/`SC-` legacy badge + not-found empty state).

- [ ] **Step 1: Write failing widget tests covering 14-stage expansion, all 5 main status hero panels (`PENDING_PAYMENT`, `SCHEDULED`, `IN_PROGRESS` consent & tracking, `COMPLETED`, `CANCELLED_SPAREPART_UNAVAILABLE`), 8-step timeline, not-found empty state, & 360px Dark 1.3x overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/service_order_detail_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `ServiceStageBanner`, `CurrentOrderStatusPanel`, `ServiceTimelineCard`, `ServiceOrderInfoCards`, and `ServiceOrderDetailScreen`**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 4**

---

### Task 5: Order Jasa `05B` Interactive Modals & Bottom Sheets (`CUST-13` Part 2)

**Files:**
- Create: `lib/features/service_orders/widgets/diagnosis_review_sheet.dart`
- Create: `lib/features/service_orders/widgets/sparepart_source_sheet.dart`
- Create: `lib/features/service_orders/widgets/confirm_completion_sheet.dart`
- Create: `lib/features/service_orders/widgets/complete_summary_sheet.dart`
- Create: `lib/features/service_orders/widgets/follow_up_booking_sheet.dart`
- Create: `lib/features/service_orders/widgets/order_action_sheets.dart`
- Modify: `lib/features/service_orders/screens/service_order_detail_screen.dart` (wire all 10 modal/sheet actions cleanly)
- Test: `test/features/service_orders/service_order_modals_test.dart`

**Interfaces:**
- Consumes: `ServiceOrderController`, `ServioBottomSheet`, `ServioButton`, `CurrencyFormatter`, `FloatingToast`
- Produces: Complete interactive `DiagnosisReviewSheet` (approve, reject with mandatory `rejectReason`, edit sparepart sources), `SparepartSourceSheet` (`PROVIDER` vs `MERCHANT_05A` vs `CUSTOMER` Rp 0 live math), `ConfirmCompletionSheet` (mandatory checklists), `CompleteSummarySheet` (multi-tab `Semua` + `A..I`), `FollowUpBookingSheet` (Rp 0 diagnosis + 2 checkboxes), plus `OrderActivityHistorySheet`, `CancelOrderSheet`, `ServicePaymentSheet`, `OrderReviewSheet`, and `WarrantyClaimQuickSheet`.

- [ ] **Step 1: Write failing widget tests for Sparepart Rp 0 recalculation, Diagnosis approve/reject validation, Completion checklist, Complete Summary tabs `A..I`, Follow-Up Booking Rp 0 submission, Inline Payment & Review sheets, & 360px Dark 1.3x overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/service_order_modals_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 6 modal/sheet modules and wire into `ServiceOrderDetailScreen`**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 5**

---

### Task 6: Live Tracking Teknisi (`CUST-14`) & Service Cycle Screens (`CUST-15`)

**Files:**
- Create: `lib/features/service_orders/widgets/simulated_route_map_card.dart`
- Create: `lib/features/service_orders/screens/live_service_tracking_screen.dart`
- Create: `lib/features/service_orders/screens/quotation_review_screen.dart`
- Create: `lib/features/service_orders/screens/proof_review_screen.dart`
- Create: `lib/features/service_orders/screens/service_completion_screen.dart`
- Create: `lib/features/service_orders/screens/service_payment_screen.dart`
- Test: `test/features/service_orders/tracking_and_cycle_screens_test.dart`

**Interfaces:**
- Consumes: `ServiceOrderController`, `FocusedPageScaffold`, `CountdownTimerPill`, `ServioButton`, `StatusBadge`, `FloatingToast`, `RouteNames`
- Produces:
  - `LiveServiceTrackingScreen` (`/tracking/service/:orderId` with `SimulatedRouteMapCard`, simulated progression `OTW -> Dekat Lokasi -> Tiba`, ETA/distance tabular pill, `Salin Link Tracking`, `Chat Teknisi`, inactive fallback card)
  - `QuotationReviewScreen` (`/quotations/:quotationId` with 2-hour countdown, `surveyFeeDeduction`, `Terima Kuotasi`, `Tolak / Negosiasi` sheet requiring `negoNote`)
  - `ProofReviewScreen` (`/proof/:orderId` with `Semua | Before | After` filter, `testedParameters` table, SOP checklist, `Setujui Bukti` -> `/completion/:id`, `Minta Revisi` with bound `revisionNotes`)
  - `ServiceCompletionScreen` (`/completion/:orderId` with `23:41` auto-release escrow countdown, `Konfirmasi Pekerjaan Selesai`, `Laporkan Kendala / Komplain`)
  - `ServicePaymentScreen` (`/payments/:paymentId` with `QRIS`, `BCA VA`, `Mandiri VA`, `GoPay`, `1800s` countdown, copy VA, `PriceBreakdown`, simulated `Cek Status Pembayaran` -> updates order & routes back cleanly)

- [ ] **Step 1: Write failing widget tests for `LiveServiceTrackingScreen`, `QuotationReviewScreen` (`negoNote` & accept), `ProofReviewScreen` (`Before/After` & bound `revisionNotes`), `ServiceCompletionScreen`, `ServicePaymentScreen` (method select + copy VA + simulated status check), safe timer disposal, & 360px Dark 1.3x overflow safety**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/tracking_and_cycle_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `SimulatedRouteMapCard` and all 5 focused service-cycle screens (`< 400` lines/file)**

- [ ] **Step 4: Run full `flutter test` & `flutter analyze` to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 6**

---

### Task 7: Full Phase 3 `ServioApp` Router Wiring, Discovery Booking Handoffs & End-to-End Integration Verification

**Files:**
- Modify: `lib/app.dart` (own/dispose `ServiceOrderController`, share across `CustomerPhase1ShellScreen`, `/bookings`, `/bookings/:id`, `/bookings/new`, `/orders/:orderId`, `/tracking/service/:orderId`, `/quotations/:quotationId`, `/proof/:orderId`, `/completion/:orderId`, `/payments/:paymentId`, plus query param extraction)
- Modify: `lib/features/discovery/screens/service_detail_screen.dart` (pass `RouteNames.bookingsNewWith(serviceId: service.id, providerId: service.providerId, cityCode: _selectedCityCode)`)
- Modify: `lib/features/discovery/screens/provider_storefront_screen.dart` (pass `RouteNames.bookingsNewWith(providerId: provider.id)`)
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart` (wire `ActiveOrderBanner` tap -> `/orders/:activeId` or `/tracking/service/:activeId` and `onProviderBookTap` -> `RouteNames.bookingsNewWith(providerId: ...)`)
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire `OrdersHubTab` + `ServiceOrderController`, reset order filter/cart safely on logout)
- Modify: `test/widget_test.dart` (end-to-end Authenticated Customer journey: Home / Service Detail -> Booking Wizard -> New Order Detail -> Payment -> Tracking -> Orders Hub Tab -> Diagnosis/Modal -> Complete)

**Interfaces:**
- Consumes: `AppRouter`, `ServioRouteBuilders`, `ServioPatternRoute`, `ServiceOrderController`, all Phase 3 screens
- Produces: Complete runnable Phase 3 navigation across Guest (all protected booking/order/tracking/payment routes redirected to Login) and Authenticated Customer (`ServiceDetail` -> `BookingWizard` -> `ServiceOrderDetail` -> `ServicePayment` -> `LiveTracking` -> `Proof/Completion` -> `OrdersHubTab`).

- [ ] **Step 1: Write failing end-to-end Phase 3 integration test in `test/widget_test.dart`**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Wire all Phase 3 routes, `ServiceOrderController` lifecycle, and booking query handoffs across `lib/app.dart`, `service_detail_screen.dart`, `provider_storefront_screen.dart`, `customer_home_tab.dart`, and `customer_phase1_shell_screen.dart`**

- [ ] **Step 4: Run full `flutter test`, `flutter analyze`, hardcoded token scan, and `< 1000` line-count verification**

Run:
```powershell
flutter test
flutter analyze
Get-ChildItem -Recurse "lib" -Filter "*.dart" | Where-Object { (Get-Content $_.FullName).Count -ge 1000 }
```
Expected: All tests PASS, `No issues found!`, `0` files `>= 1000` lines, `0` hardcoded theme tokens outside `lib/core/theme/`, and `servio_web_13/` untouched.

- [ ] **Step 5: Commit Task 7**
