# Phase 3 Implementation Plan: Customer Booking Wizard 4-Langkah, Pesanan Hub, Order Jasa 05B (25 Sub-Status, 14 Tahap & Seluruh Modal), Live Tracking & Siklus Jasa

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the complete Customer Service Ordering subsystem (`CUST-11` through `CUST-15`, plus `Logbook /history`): Bookings list, 4-step Booking Wizard, unified `Pesanan` Hub Tab 2, 25-sub-status / 14-stage `05B` Service Order Detail with all interactive diagnosis/sparepart/completion/summary/history/follow-up/payment modals, Live Technician Tracking, Quotation Review, Proof Review, Escrow Completion, Service Payment, and Digital Service Logbook—100% frontend-only with reactive mock state.

**Architecture:** Extract shared transactional UI primitives (`CountdownTimerPill`, `PriceBreakdownCard`, `TimelineStepRow`, `MediaLightboxDialog`) into `lib/shared/widgets/` and complete `05B` domain models + `OrderJasaController` (`ChangeNotifier`) + mock repositories into `lib/data/mock/` and `lib/features/service_orders/` before building focused screens and sheets (`<= 400` lines/file target). `ServioApp` owns and injects `OrderJasaController` across `CustomerPhase1ShellScreen` (live Tab 2 badge + Orders Hub) and all Phase 3 routes via `AppRouter`.

**Tech Stack:** Flutter 3.35.4 (Dart 3.9.2), `phosphor_flutter`, `flutter_animate`, `shared_preferences`, `lib/core/theme/` (`AppTheme`, `AppColors`, `AppTypography.tabularStyle`, `AppSpacing`, `AppRadius`), `flutter_test` (with `GoogleFonts.config.allowRuntimeFetching = false`).

**Spec & Design References:**
- PRD Frontend: `docs/PRD_FRONTEND.md` (`CUST-11`..`CUST-15`, Bagian 1, Bagian 5)
- Web Parity Analysis: `docs/customer/04-BOOKING-DAN-ORDER-JASA.md` & `docs/customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md`
- Navigation & Guards: `docs/navigasi-menu.md`
- Design System: `docs/design.md` (Operate-mode clarity, Telegram Floating Capsule Bottom Bar clearance, `TabularFigures`, Light & Deep Navy-Slate Dark themes)
- Coding Rules: `AGENTS.md` & `docs/rules.md`
- Applied Craft Frameworks (`during` mode): `ui-ux-pro-max` (explicit step progress indicators, keyed stateful lists, `CustomScrollView`/single-scroll layout, consistent confirmation & error feedback), `impeccable` (`Operate` mode: restrained accent exclusively for active state/primary CTAs, inline clarity, 150-250ms functional state transitions, skeleton/empty/error states), and `antislop` (`R-02` zero em-dash `—` in UI copy, `R-03`/`R-35` zero overflow at `360px` + `1.3x` `textScaler` in Dark Mode, `>= 48dp` interactive tap targets, `R-25` icon+text status pairing, `R-10`/`R-12` dosed glass & shadows, zero emoji decoration in UI copy).

---

## Global Constraints

1. **Workspace Isolation:** Work ONLY inside `d:\website latihan\servio\servio_mobile\`. NEVER modify or write inside `d:\website latihan\servio\servio_web_13\`.
2. **100% Frontend-Only:** Zero HTTP calls, zero database drivers, zero native OS file/camera/GPS plugins. All uploads, tracking telemetry, countdowns, PDF logbook export, and QRIS/VA payment checks are deterministic in-memory simulations safe for `flutter test`.
3. **Single Theme Folder (`lib/core/theme/`):** ZERO hardcoded `Color(0x...)`, `Colors.*` (except existing `Colors.transparent` inkwell wrappers), raw `fontSize:`, or raw `BorderRadius.` inside `lib/features/`, `lib/shared/`, `lib/data/`, or `lib/app.dart`.
4. **Modular File Size Rule:** Every `.dart` file MUST stay strictly below `1000` lines, targeting `120–400` lines per file by splitting controllers, cards, tabs, and modal sheets.
5. **Tabular Numerals & Indonesian Formatting:** Every currency (`Rp ...`), countdown (`MM:SS` / `HH:MM:SS`), percentage, quantity, and stage index (`1/14`) MUST use `AppTypography.tabularStyle(...)` + `CurrencyFormatter.formatIdr`.
6. **Zero Em-Dash & Zero Emoji UI Copy (`antislop` R-02 / R-04):** NEVER use the em dash character (`—`) or decorative emojis inside any user-facing UI string; use `,`, `:`, `.`, `·`, or `phosphor_flutter` icons.
7. **Accessible Mobile Ergonomics (`antislop` R-03 / R-25 & `impeccable` Operate Mode):** All interactive buttons/chips/toggles/remove actions enforce minimum `48dp` touch target height/width; status indicators always pair semantic color with icon + clear Indonesian text; zero `RenderFlex` overflow or `Stack` overlap at `360px` width + `1.3x` `textScaler` in Light & Dark themes.
8. **Timer & Controller Hygiene:** Dispose every `TextEditingController`, `ScrollController`, `PageController`, `AnimationController`, `Timer`, and locally owned `ChangeNotifier`; guard timer callbacks with `mounted` / `_disposed` / `_epoch` so widget tests tear down with zero pending timers.
9. **Protected Route Enforcement:** Direct Guest access to `/bookings`, `/bookings/:id`, `/bookings/new`, `/orders`, `/orders/:id`, `/tracking/service/:id`, `/quotations/:id`, `/proof/:id`, `/completion/:id`, `/payments/:id`, `/history` redirects to `/auth/login` via `RouteGuards`.

---

## Review Focus (5 High-Risk Failure Modes + Pinned Verification Tests)

1. **Booking Wizard Cross-Step & Fee/Schedule Edge Cases:** Submitting Step 3 (`NANTI`) with a past date/invalid slot or Step 4 with `diagnosisFee > 0` without selecting a payment method (`QRIS`, `BCA_VA`, `MANDIRI_VA`, `BRI_VA`, `BNI_VA`) or unchecking `termsAccepted` must block progression with visible Indonesian inline validation errors; `diagnosisFee == 0` skips payment method selection cleanly. *(Pinned in Task 3 test `booking_wizard_screen_test.dart`.)*
2. **25 Sub-Status State Machine & Sparepart Source Recalculation (`05B`):** Toggling individual spareparts between `PROVIDER`, `MERCHANT_05A`, and `CUSTOMER` (`Rp 0`) inside `SparepartSourceModal` must live-recalculate diagnosis total without mutating committed order history until confirmed, and rejecting diagnosis without a non-empty `rejectReason` must fail validation cleanly. *(Pinned in Task 2 & Task 6 tests.)*
3. **`/orders/:id` vs `/orders/products/:id` Route Collision & Legacy `SRV-`/`SC-` Fallback:** `AppRouter` pattern order must never hijack `/orders/products/...` into `ServiceOrderDetailScreen`, and opening `SRV-*` or `SC-*` IDs renders the legacy service detail fallback rather than crashing, while unknown IDs render `'Pesanan Jasa Tidak Ditemukan'`. *(Pinned in Task 1 & Task 5 tests.)*
4. **Countdown & Telemetry Timer Leaks on Route Pop:** `CountdownTimerPill` and `LiveServiceTrackingScreen` periodic timers must stop cleanly on `dispose()` so leaving a tracking, quotation, completion, or payment screen mid-tick triggers zero `setState after dispose` or pending-timer test exceptions. *(Pinned in Task 1 & Task 7 tests.)*
5. **Narrow-Screen Layout (`360px` + `1.3x` `textScaler` Dark Mode) Across Long Stepper & Modal Tables:** The 14-stage `ServiceStageBanner`, 4-step wizard header, `6`/`7` `OrderStatusTabs`, `CompleteOrderSummaryModal` (`A..I` tabs), and `testedParameters` table in `ProofReviewScreen` must wrap/scroll gracefully with zero horizontal overflow or control overlap. *(Pinned across Tasks 3–7 narrow-width overflow tests.)*

---

## File Map Overview (Planned Targets, Each `<= 400` Lines)

- `lib/core/router/`: `route_names.dart`, `route_guards.dart` (Phase 3 route helpers & protected prefixes)
- `lib/shared/widgets/`: `countdown_timer_pill.dart`, `price_breakdown_card.dart`, `timeline_step_row.dart`, `media_lightbox_dialog.dart`
- `lib/features/service_orders/models/`: `service_order_enums.dart` (5 statuses, 25 sub-statuses, 14 stages), `service_order_models.dart`, `service_order_support_models.dart` (Quotations, Proofs, Tracking, Logs), `booking_draft_model.dart`
- `lib/data/mock/`: `mock_service_orders.dart`, `mock_service_orders_extra.dart`, `mock_quotations_proofs.dart`, `mock_tracking_history.dart`
- `lib/features/service_orders/controllers/`: `order_jasa_controller.dart`, `booking_wizard_controller.dart`, `live_tracking_controller.dart`
- `lib/features/booking/`: `screens/bookings_list_screen.dart`, `screens/booking_wizard_screen.dart`, `widgets/booking_wizard_progress.dart`, `widgets/wizard_step1_issue.dart`, `widgets/wizard_step2_location.dart`, `widgets/wizard_step3_schedule.dart`, `widgets/wizard_step4_summary.dart`
- `lib/features/orders_hub/`: `screens/orders_hub_screen.dart`, `widgets/order_status_tabs.dart`, `widgets/service_order_card.dart`, `widgets/product_order_preview_card.dart`
- `lib/features/service_orders/screens/`: `service_order_detail_screen.dart`, `live_service_tracking_screen.dart`, `quotation_review_screen.dart`, `proof_review_screen.dart`, `service_completion_screen.dart`, `service_payment_screen.dart`, `service_history_logbook_screen.dart`
- `lib/features/service_orders/widgets/`: `service_stage_banner.dart`, `current_order_status_panel.dart`, `service_technician_card.dart`, `service_diagnosis_summary_card.dart`, `service_proof_preview_card.dart`, `service_timeline_card.dart`, `service_payment_breakdown_card.dart`, `diagnosis_review_sheet.dart`, `sparepart_source_sheet.dart`, `confirm_completion_sheet.dart`, `complete_summary_sheet.dart`, `order_activity_history_sheet.dart`, `follow_up_booking_sheet.dart`, `cancel_order_sheet.dart`, `service_payment_sheet.dart`, `order_after_sales_sheets.dart`, `simulated_route_map_card.dart`
- Integration: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart`, `lib/app.dart`

---

### Task 1: Phase 3 Route Guards, Route Helpers & Reusable Transactional UI Primitives

**Files:**
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/router/route_guards.dart`
- Create: `lib/shared/widgets/countdown_timer_pill.dart`
- Create: `lib/shared/widgets/price_breakdown_card.dart`
- Create: `lib/shared/widgets/timeline_step_row.dart`
- Create: `lib/shared/widgets/media_lightbox_dialog.dart`
- Test: `test/core/router/app_router_test.dart` (extend route & guard assertions)
- Test: `test/shared/widgets/phase3_shared_primitives_test.dart`

**Interfaces:**
- Consumes: `lib/core/theme/*`, `CurrencyFormatter`, `AppRouter`
- Produces:
  - `RouteNames.bookings`, `RouteNames.bookingDetail(id)`, `RouteNames.bookingsNewWith(...)`, `RouteNames.ordersWith(...)`, `RouteNames.serviceOrderDetail(id)`, `RouteNames.trackingService(id)`, `RouteNames.quotationReview(id)`, `RouteNames.proofReview(id)`, `RouteNames.serviceCompletion(id)`, `RouteNames.servicePayment(id)`
  - `CountdownTimerPill({required Duration initialRemaining, String prefix = 'Sisa waktu', VoidCallback? onExpired, bool urgent = false})`
  - `PriceLineItem({required String label, required int amount, bool isDiscount = false, bool isHighlight = false})`
  - `PriceBreakdownCard({required String title, required List<PriceLineItem> lines, required int totalAmount, String? statusLabel})`
  - `TimelineStepRow({required String title, String? subtitle, String? timestampLabel, required bool isCompleted, required bool isActive, bool isError = false, bool isLast = false})`
  - `MediaLightboxDialog.show(BuildContext context, {required String title, required String caption, required IconData icon, String? badgeLabel})`

- [ ] **Step 1: Write failing tests for Phase 3 routes/guards and shared transactional widgets**

In `test/core/router/app_router_test.dart` and `test/shared/widgets/phase3_shared_primitives_test.dart`:
- Assert `RouteGuards.isCustomerProtectedRoute` returns `true` for `/bookings`, `/bookings/bk-1`, `/bookings/new`, `/orders/ord-1`, `/tracking/service/ord-1`, `/quotations/qt-1`, `/proof/ord-1`, `/completion/ord-1`, `/payments/ord-1`, `/history`, and `resolveRedirect(..., role: ServioRole.guest)` returns `/auth/login`.
- Assert `RouteNames.serviceOrderDetail('ord-1') == '/orders/ord-1'` and `RouteNames.showsBottomBar('/orders') == true` while `showsBottomBar('/orders/ord-1') == false` and `showsBottomBar('/bookings/new') == false`.
- Assert `CountdownTimerPill` renders tabular countdown ticks, triggers `onExpired` when reaching zero, and disposes its `Timer` cleanly without pending-timer errors on unmount.
- Assert `PriceBreakdownCard` formats discount & total with `TabularFigures`, and `MediaLightboxDialog.show` opens & dismisses cleanly (`>= 48dp` close target).

- [ ] **Step 2: Run tests to verify RED**

Run: `flutter test test/core/router/app_router_test.dart test/shared/widgets/phase3_shared_primitives_test.dart`
Expected: FAIL (missing routes and shared widgets).

- [ ] **Step 3: Update `route_names.dart` / `route_guards.dart` and implement the 4 shared UI primitives**

Ensure all widgets adhere to `lib/core/theme/*`, zero hardcoded UI tokens, zero em-dashes (`—`), `>= 48dp` interactive targets, and zero overflow at `360px` + `1.3x` `textScaler` Dark Mode.

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 1**

```powershell
git add -A ; git commit -m "feat(phase3-task1): add phase 3 route guards and shared transactional UI primitives"
```

---

### Task 2: `05B` Order Jasa State Machine (5 Statuses, 25 Sub-Statuses, 14 Stages), Supporting Models, Mock Data & `OrderJasaController`

**Files:**
- Create: `lib/features/service_orders/models/service_order_enums.dart`
- Create: `lib/features/service_orders/models/service_order_models.dart`
- Create: `lib/features/service_orders/models/service_order_support_models.dart`
- Create: `lib/features/service_orders/models/booking_draft_model.dart`
- Create: `lib/data/mock/mock_service_orders.dart`
- Create: `lib/data/mock/mock_service_orders_extra.dart`
- Create: `lib/data/mock/mock_quotations_proofs.dart`
- Create: `lib/data/mock/mock_tracking_history.dart`
- Create: `lib/features/service_orders/controllers/order_jasa_controller.dart`
- Test: `test/features/service_orders/order_jasa_controller_test.dart`

**Interfaces:**
- Consumes: `MockServices`, `MockProvidersMerchants`, `MockProducts`, `DistanceCalculator`, `SavedAddress`, `RouteNames`
- Produces:
  - `ServiceOrderMainStatus` (5 values), `ServiceOrderSubStatus` (25 exact values matching PRD/04 doc), `SparepartSource` (`provider`, `merchant05A`, `customer`), `ServiceOrderStatusMetadata.resolve(ServiceOrderModel order)` (stage `1..14`, cancellation stage mapping, semantic tone, responsible party, next step, deadline label, primary/secondary action types)
  - `ServiceOrderModel`, `OrderDiagnosisModel`, `OrderSparepartItemModel`, `OrderWorkItemModel`, `OrderProofModel`, `TestedParameterItem`, `OrderTimelineEvent`, `ServiceQuotationModel`, `ServiceTrackingSnapshot`, `ServiceLogEntry`
  - `OrderJasaController extends ChangeNotifier`:
    - Queries: `orders`, `bookings`, `findById(String id)` (resolves `05B` IDs + `SRV-`/`SC-` legacy fallback), `ordersForTab(CustomerServiceOrderTab tab)`, `activeOrderCount`, `quotationById(String id)`, `proofForOrder(String orderId)`, `trackingForOrder(String orderId)`, `serviceLogs`
    - Mutations: `createBooking(...) -> ServiceOrderModel`, `payDiagnosisFee(orderId, method)`, `approveDiagnosis(orderId)`, `rejectDiagnosis(orderId, reason)`, `updateSparepartSources(orderId, Map<String, SparepartSource>)`, `payExecutionFee(orderId, method)`, `confirmCustomerCompleted(orderId)`, `cancelOrder(orderId, reason)`, `createFollowUpOrder(orderId, date, slot)`, `submitOrderReview(orderId, rating, comment)`, `submitWarrantyClaim(orderId, issue)`, `acceptQuotation(quotationId)`, `updateQuotationStatus(quotationId, {required bool reject, String? note})`, `approveProof(orderId)`, `requestProofRevision(orderId, String notes)`, `confirmLegacyCompletion(orderId)`

- [ ] **Step 1: Write failing unit tests for 25-sub-status metadata, sparepart source recomputation, `OrderJasaController` mutations, and legacy `SRV-`/`SC-` resolution**

Test assertions must pin:
- Every one of the 25 `ServiceOrderSubStatus` values resolves non-empty title, semantic tone, responsible party, and valid lifecycle stage `1..14`.
- `updateSparepartSources` converts `CUSTOMER` parts to `Rp 0`, recalculates `grandTotal`, and increments diagnosis version.
- `rejectDiagnosis` rejects empty `reason`; valid reason transitions order to `CANCELLED_PRICE_REJECTED`.
- `createFollowUpOrder` on `CANCELLED_SPAREPART_UNAVAILABLE` creates a new `Rp 0` diagnosis-fee order linked cleanly.
- `createBooking` produces an order immediately visible in `bookings` and `orders`, transitioning cleanly through payment -> scheduled -> completion.

- [ ] **Step 2: Run unit test to verify RED**

Run: `flutter test test/features/service_orders/order_jasa_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all models, interconnected mock datasets (split under 400 lines/file), and `OrderJasaController`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 2**

```powershell
git add -A ; git commit -m "feat(phase3-task2): add 05B 25-sub-status models, mock datasets, and OrderJasaController"
```

---

### Task 3: Daftar Booking (`/bookings`) & Wizard Booking 4-Langkah (`/bookings/new`) (`CUST-11`)

**Files:**
- Create: `lib/features/booking/controllers/booking_wizard_controller.dart`
- Create: `lib/features/booking/widgets/booking_wizard_progress.dart`
- Create: `lib/features/booking/widgets/wizard_step1_issue.dart`
- Create: `lib/features/booking/widgets/wizard_step2_location.dart`
- Create: `lib/features/booking/widgets/wizard_step3_schedule.dart`
- Create: `lib/features/booking/widgets/wizard_step4_summary.dart`
- Create: `lib/features/booking/screens/booking_wizard_screen.dart`
- Create: `lib/features/booking/screens/bookings_list_screen.dart`
- Test: `test/features/booking/booking_wizard_screen_test.dart`

**Interfaces:**
- Consumes: `OrderJasaController`, `LocationController`, `AppSessionController`, `MockServices`, `MockProvidersMerchants`, `MockTrackingHistory` (for `rebook`), `LocationPickerSheet`, `PriceBreakdownCard`, `FocusedPageScaffold`, `ServioButton`
- Produces:
  - `BookingsListScreen({required OrderJasaController orderController})` (4 filter pills: `Semua`, `Menunggu Konfirmasi`, `Dikonfirmasi`, `Selesai`; `+ Booking Baru` CTA; tapping card opens `RouteNames.serviceOrderDetail(id)`)
  - `BookingWizardScreen({required OrderJasaController orderController, required LocationController locationController, required AppSessionController session, String? initialServiceId, String? initialProviderId, String? initialMode, String? rebookLogId})`

- [ ] **Step 1: Write failing widget tests for `/bookings` filters and 4-step `/bookings/new` validation, attachment limit (`<= 5`), coverage badge, schedule mode (`SEKARANG` vs `NANTI` 12 chips + 24h picker), diagnosis fee payment methods, and order creation redirect**

Pin Review Focus #1 & #5:
- Empty/short `brand` (< 2 chars) or `issueDetails` (< 5 chars) blocks Step 1->2; staging 6th attachment is blocked cleanly.
- Switching address triggers `TERJANGKAU` vs `DI LUAR AREA` coverage evaluation; short `street` (< 5 chars) blocks Step 2->3.
- Selecting `NANTI` with 12 quick time chips updates selected slot; past-date/invalid selection fails Step 3 validation.
- Step 4 requires `paymentMethod` (`QRIS | BCA_VA | MANDIRI_VA | BRI_VA | BNI_VA`) when `diagnosisFee > 0`, skips it when `diagnosisFee == 0`, requires `termsAccepted == true`, and calls `orderController.createBooking` navigating to `/orders/:newId`.
- Zero overflow at `360px` width + `1.3x` `textScaler` in Dark Mode across Steps 1–4 and `BookingsListScreen`.

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/booking/booking_wizard_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `BookingWizardController`, 4 modular step widgets, `BookingWizardScreen`, and `BookingsListScreen`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 3**

```powershell
git add -A ; git commit -m "feat(phase3-task3): implement bookings directory and 4-step booking wizard"
```

---

### Task 4: Tab `Pesanan` Hub (`/orders`) & Live Shell Tab 2 Integration (`CUST-12`)

**Files:**
- Create: `lib/features/orders_hub/widgets/order_status_tabs.dart`
- Create: `lib/features/orders_hub/widgets/service_order_card.dart`
- Create: `lib/features/orders_hub/widgets/product_order_preview_card.dart`
- Create: `lib/features/orders_hub/screens/orders_hub_screen.dart`
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire Tab 2 to `OrdersHubScreen` with live `OrderJasaController` badge count)
- Test: `test/features/orders_hub/orders_hub_screen_test.dart`

**Interfaces:**
- Consumes: `OrderJasaController`, `AppSessionController`, `ServiceOrderModel`, `ServiceOrderStatusMetadata`, `StatusBadge`, `EmptyStateView`, `RouteNames`
- Produces:
  - `OrdersHubScreen({required AppSessionController session, required OrderJasaController orderController, String initialDomain = 'service', String? initialTab, ValueChanged<String>? onOpenOrderDetail})`
  - Note: Supports both Authenticated Customer (header `"Pesanan Saya"` + `"Garansi & Klaim"` `/warranties` shortcut, Domain Toggle `Pesanan Jasa` vs `Pesanan Barang`, 6 Jasa tabs + live count pills + `Penilaian` sub-filter `Semua | Belum Diulas | Sudah Diulas`, 7 Barang tabs ready for Phase 4 full `05A`, contextual quick CTAs on `ServiceOrderCard`, safe bottom clearance above `TelegramBottomBar`) AND Guest prompt cleanly.

- [ ] **Step 1: Write failing widget tests for `OrdersHubScreen` domain switch, 6 Jasa status tabs & live counts, `Penilaian` sub-filters, contextual quick actions (`Bayar`, `Lacak`, `Tinjau Diagnosa`, `Konfirmasi Selesai`, `Beri Ulasan`), Guest gate, and `360px` + `1.3x` Dark Mode**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/orders_hub/orders_hub_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement modular `orders_hub` widgets/screen and wire Tab 2 in `CustomerPhase1ShellScreen`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 4**

```powershell
git add -A ; git commit -m "feat(phase3-task4): implement Orders Hub tab and wire live Pesanan tab in shell"
```

---

### Task 5: Detail Order Jasa `05B` — Core Layout, 14-Stage Stepper, Hero Status Panel, Cards & Timeline (`CUST-13` Part 1)

**Files:**
- Create: `lib/features/service_orders/widgets/service_stage_banner.dart`
- Create: `lib/features/service_orders/widgets/current_order_status_panel.dart`
- Create: `lib/features/service_orders/widgets/service_technician_card.dart`
- Create: `lib/features/service_orders/widgets/service_diagnosis_summary_card.dart`
- Create: `lib/features/service_orders/widgets/service_proof_preview_card.dart`
- Create: `lib/features/service_orders/widgets/service_timeline_card.dart`
- Create: `lib/features/service_orders/widgets/service_payment_breakdown_card.dart`
- Create: `lib/features/service_orders/screens/service_order_detail_screen.dart`
- Test: `test/features/service_orders/service_order_detail_core_test.dart`

**Interfaces:**
- Consumes: `OrderJasaController`, `ServiceOrderModel`, `ServiceOrderStatusMetadata`, `CountdownTimerPill`, `PriceBreakdownCard`, `TimelineStepRow`, `MediaLightboxDialog`, `FocusedPageScaffold`, `EmptyStateView`
- Produces:
  - `ServiceOrderDetailScreen({required String orderId, required OrderJasaController orderController, bool showPaymentSuccessBanner = false})`
  - Top bar with back, `#orderNumber`, status pill, `Chat Provider` & `Chat Teknisi` (`>= 48dp` targets), expandable `ServiceStageBanner` (Stages `1..14` + cancellation mapping), `CurrentOrderStatusPanel` (title, semantic tone, responsible party, next step, deadline timer, primary & secondary CTAs), technician card, diagnosis & cost breakdown card, clickable `Before-After` proof preview opening `MediaLightboxDialog`, 8-step vertical timeline + collapsible audit log, full payment breakdown, initial complaint/address/schedule card, legacy `SRV-`/`SC-` resolution, and `'Pesanan Jasa Tidak Ditemukan'` fallback.

- [ ] **Step 1: Write failing widget tests for `ServiceOrderDetailScreen` covering unknown ID empty state, legacy `SRV-` fallback, expandable 14-stage `ServiceStageBanner`, `CurrentOrderStatusPanel` states across `PENDING_PAYMENT` / `WAITING_CUSTOMER_CONSENT` / `EXECUTING` / `COMPLETED` / `CANCELLED_SPAREPART_UNAVAILABLE`, proof lightbox zoom, collapsible timeline log, and `360px` + `1.3x` Dark Mode overflow**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/service_order_detail_core_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 8 modular Task 5 detail widgets & `ServiceOrderDetailScreen`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 5**

```powershell
git add -A ; git commit -m "feat(phase3-task5): implement 05B Service Order Detail core screen, 14-stage banner, and timeline"
```

---

### Task 6: Detail Order Jasa `05B` — All 10 Interactive Modals & Bottom Sheets (`CUST-13` Part 2)

**Files:**
- Create: `lib/features/service_orders/widgets/diagnosis_review_sheet.dart`
- Create: `lib/features/service_orders/widgets/sparepart_source_sheet.dart`
- Create: `lib/features/service_orders/widgets/confirm_completion_sheet.dart`
- Create: `lib/features/service_orders/widgets/complete_summary_sheet.dart`
- Create: `lib/features/service_orders/widgets/order_activity_history_sheet.dart`
- Create: `lib/features/service_orders/widgets/follow_up_booking_sheet.dart`
- Create: `lib/features/service_orders/widgets/cancel_order_sheet.dart`
- Create: `lib/features/service_orders/widgets/service_payment_sheet.dart`
- Create: `lib/features/service_orders/widgets/order_after_sales_sheets.dart` (Review & Warranty Claim bottom sheets on `COMPLETED` orders)
- Modify: `lib/features/service_orders/screens/service_order_detail_screen.dart` (wire every modal trigger & action cleanly)
- Test: `test/features/service_orders/service_order_modals_test.dart`

**Interfaces:**
- Consumes: `OrderJasaController`, `ServiceOrderModel`, `ServioBottomSheet`, `PriceBreakdownCard`, `MediaLightboxDialog`, `FloatingToast`
- Produces:
  - `DiagnosisReviewSheet.show(...)`: displays findings, `rootCause`, damage photos, work items, spareparts; actions `Setujui Biaya`, `Tolak Diagnosa` (mandatory `rejectReason` validation), and opens `SparepartSourceSheet`.
  - `SparepartSourceSheet.show(...)`: toggles each sparepart between `PROVIDER`, `MERCHANT_05A`, `CUSTOMER` (`Rp 0`) with live grand-total recomputation and submit incrementing diagnosis version.
  - `ConfirmCompletionSheet.show(...)`, `CompleteSummarySheet.show(...)` (`Semua` + `A..I` multi-tab complete order documentation), `OrderActivityHistorySheet.show(...)`, `FollowUpBookingSheet.show(...)` (for `CANCELLED_SPAREPART_UNAVAILABLE`: `Rp 0` diagnosis fee, date/slot, 2 required checkboxes), `CancelOrderSheet.show(...)`, `ServicePaymentSheet.show(...)` (switch method, copy VA/QRIS, simulate paid), and `OrderAfterSalesSheets` (rating + warranty claim).

- [ ] **Step 1: Write failing widget tests for all modals (Diagnosis approve vs empty-reason reject error, Sparepart source `CUSTOMER` Rp 0 live total update, Confirm Completion mandatory checklist, Complete Summary `A..I` tab switching, Follow-Up Rp 0 booking 2-checkbox guard, Cancel validation, Payment simulation, Completed review/warranty sheets, and `360px` + `1.3x` Dark Mode)**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/service_order_modals_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement all 9 modal files and wire them into `ServiceOrderDetailScreen`**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 6**

```powershell
git add -A ; git commit -m "feat(phase3-task6): implement all interactive 05B diagnosis, sparepart, completion, summary, and payment modals"
```

---

### Task 7: Live Tracking Teknisi (`/tracking/service/:orderId`), Supporting Cycle Pages (`/quotations/:id`, `/proof/:id`, `/completion/:id`, `/payments/:id`) & Logbook (`/history`) (`CUST-14`, `CUST-15`)

**Files:**
- Create: `lib/features/service_orders/controllers/live_tracking_controller.dart`
- Create: `lib/features/service_orders/widgets/simulated_route_map_card.dart`
- Create: `lib/features/service_orders/screens/live_service_tracking_screen.dart`
- Create: `lib/features/service_orders/screens/quotation_review_screen.dart`
- Create: `lib/features/service_orders/screens/proof_review_screen.dart`
- Create: `lib/features/service_orders/screens/service_completion_screen.dart`
- Create: `lib/features/service_orders/screens/service_payment_screen.dart`
- Create: `lib/features/service_orders/screens/service_history_logbook_screen.dart`
- Test: `test/features/service_orders/tracking_cycle_logbook_test.dart`

**Interfaces:**
- Consumes: `OrderJasaController`, `CountdownTimerPill`, `PriceBreakdownCard`, `MediaLightboxDialog`, `FocusedPageScaffold`, `EmptyStateView`, `FloatingToast`, `RouteNames`
- Produces:
  - `LiveServiceTrackingScreen({required String orderId, required OrderJasaController orderController})` — `CustomPainter` interactive route map card (`DEPARTED`, `NEARBY`, `ARRIVED`), live ETA/distance pills, `"Salin Link Tracking"`, `"Chat Teknisi"`, fallback warning when telemetry inactive, safe timer disposal.
  - `QuotationReviewScreen({required String quotationId, required OrderJasaController orderController})` — 2-hour `CountdownTimerPill`, itemized breakdown with `surveyFeeDeduction`, `Terima Kuotasi` -> `RouteNames.servicePayment(orderId)`, `Tolak / Negosiasi` modal with validated `negoNote`.
  - `ProofReviewScreen({required String orderId, required OrderJasaController orderController})` — `Semua | Before | After` filter tabs, `testedParameters` table (`CustomScrollView`/reflowable cards at 360px), SOP checklist, `Setujui Bukti` -> `RouteNames.serviceCompletion(orderId)`, `Minta Revisi` dialog WITH bound `TextEditingController` `revisionNotes` validation!
  - `ServiceCompletionScreen({required String orderId, required OrderJasaController orderController})` — Escrow auto-release countdown (`23:41`), escrow summary card, `Konfirmasi Pekerjaan Selesai`, `Laporkan Kendala / Komplain`.
  - `ServicePaymentScreen({required String paymentId, String? quotationId, required OrderJasaController orderController})` — `QRIS | BCA VA | Mandiri VA | GoPay`, 30-min (`1800s`) countdown, copyable VA / mock QRIS card, `PriceBreakdownCard`, `Cek Status Pembayaran` -> simulation -> `/orders/:id?paymentSuccess=true`.
  - `ServiceHistoryLogbookScreen({required OrderJasaController orderController})` — `MOCK_SERVICE_LOGS` cards, `"Ekspor PDF Logbook"` toast, `"Panggil Teknisi yang Sama"` -> `RouteNames.bookingsNewWith(rebookLogId: log.id)`.

- [ ] **Step 1: Write failing widget tests for all 6 screens covering timer disposal safety, telemetry-inactive fallback, quotation accept & negoNote validation, proof filter + bound revisionNotes dialog, completion escrow actions, payment method copy/verify flow, logbook rebook link, and `360px` + `1.3x` Dark Mode overflow**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/tracking_cycle_logbook_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `LiveTrackingController`, `SimulatedRouteMapCard`, and all 6 Task 7 screens**

- [ ] **Step 4: Run tests & analyzer to verify GREEN**

Run: `flutter test ; flutter analyze`
Expected: PASS and `No issues found!`

- [ ] **Step 5: Commit Task 7**

```powershell
git add -A ; git commit -m "feat(phase3-task7): implement live tracking, quotation, proof, completion, service payment, and logbook"
```

---

### Task 8: Complete Phase 3 `ServioApp` Ownership, `AppRouter` Wiring, Shell `Pesanan` Integration & End-to-End Tests

**Files:**
- Modify: `lib/app.dart` (own/dispose `OrderJasaController`, wire `/bookings`, `/bookings/:id`, `/bookings/new`, `/orders`, `/orders/:id`, `/tracking/service/:id`, `/quotations/:id`, `/proof/:id`, `/completion/:id`, `/payments/:id`, `/history` carefully ordered so `/orders/products/:id` won't collide in Phase 4)
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (inject `orderController`, wire live active-order count badge on Tab 2 `TelegramBottomBar`, wire `ActiveOrderBanner` tap directly to active service order detail `/orders/:id`)
- Modify: `lib/features/customer_home/widgets/active_order_banner.dart` (optionally show real active `ServiceOrderModel` from `OrderJasaController` when provided)
- Create: `test/features/service_orders/phase3_end_to_end_test.dart`
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: Tasks 1–7 deliverables, `ServioApp`, `CustomerPhase1ShellScreen`, `ActiveOrderBanner`
- Produces: Complete interconnected Phase 3 app where Customers book a new service from Home/Detail/Logbook, see it in Tab 2 `Pesanan` Hub, review diagnosis + switch sparepart source + approve/pay/track/verify proof/complete + leave review, and Guests are cleanly gated to Login on every protected route.

- [ ] **Step 1: Write failing end-to-end tests covering full `ServioApp` flow (Login Customer -> Service Detail -> Booking 4-Step Wizard -> Created Order `05B` -> Diagnosis Review -> Sparepart Source `CUSTOMER` Rp 0 -> Payment -> Tab 2 `Pesanan` Hub + Live Badge) plus Guest redirect verification**

- [ ] **Step 2: Run test to verify RED**

Run: `flutter test test/features/service_orders/phase3_end_to_end_test.dart test/widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Wire `OrderJasaController` and all Phase 3 routes in `lib/app.dart`, update `CustomerPhase1ShellScreen` & `ActiveOrderBanner`**

- [ ] **Step 4: Run full verification suite (`flutter test`, `flutter analyze`, token scan, zero em-dash `—` UI copy scan, `< 1000` line scan, `servio_web_13/` untouched)**

Run:
```powershell
flutter analyze
flutter test
Select-String -CaseSensitive -Path "lib\features\**\*.dart","lib\shared\**\*.dart","lib\app.dart" -Pattern "Color\(0x|Colors\.|fontSize:|BorderRadius\." | Where-Object { $_.Line -notmatch "Colors\.transparent" -and $_.Line -notmatch "context\.servioColors" }
Get-ChildItem -Recurse "lib" -Filter "*.dart" | Where-Object { (Get-Content $_.FullName).Count -ge 1000 }
```
Expected: All tests PASS, `No issues found!`, `0` hardcoded UI tokens, `0` `.dart` files `>= 1000` lines, and `0` em-dashes in UI copy.

- [ ] **Step 5: Commit Task 8**

```powershell
git add -A ; git commit -m "feat(phase3-task8): wire OrderJasaController and complete Phase 3 end-to-end routing"
```

---

## Plan Self-Review Summary
- **Spec Coverage:** Covers every item in `docs/PRD_FRONTEND.md` Grup C (`CUST-11`..`CUST-15`) and `docs/customer/04-BOOKING-DAN-ORDER-JASA.md` (`5` main statuses, `25` sub-statuses, `14` lifecycle stages, `10` interactive `05B` modals, Live Tracking, Quotation, Proof with fixed bound `revisionNotes`, Completion Escrow, Payment Jasa, and Logbook `/history`).
- **UI/UX Pro Max + Impeccable + Antislop Alignment:** Operate-mode visual restraint, explicit progress steps, `TabularFigures`, `>= 48dp` targets, `0` em-dashes in UI strings, `0` emoji UI decoration, timer disposal guards, `360px` + `1.3x` Dark Mode checks on every screen/modal, and `<= 400` lines/file decomposition.
- **Type Consistency & No Backend:** All routes, enums, controller methods, and model signatures match cleanly across Tasks 1–8 using local reactive mock state + `SharedPreferences` only.
