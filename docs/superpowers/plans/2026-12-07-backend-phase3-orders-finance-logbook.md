# Tahap 3 — Order Barang (05A), Order Jasa (05B), Payment & S-Pay (:8006) + Buku Logbook Servis Implementation Plan

> **For agentic workers:** Executing inline via `superpowers:executing-plans` (strict TDD, ledgered rulings, `< 1000` lines/file `.dart`, no push to GitHub).

**Goal:** Connect `servio_mobile` Cart/Checkout/Order Barang (`:8005`), Booking/Order Jasa/Quotation/Proof/Completion (`:8007`), Payment & S-Pay Wallet (`:8006`), and Buku Logbook Servis (`:8007 /logbook`), while removing live GPS map UI from tracking screens.

**Architecture:**
1. **Backend (`servio_web_13`):** Harden `:8006` `AuthenticateFinanceActor` (`servio_token` cookie fallback, org/membership flags, production `test_` key rejection) + add `BearerAuthIntrospectionTest`; add `GET /api/v1/order-jasa/logbook` on `:8007` (`CustomerOrderController@logbook`) returning completed service history with `diagnosisVersions.workItems`, `partItems`, technician, provider, and cost breakdown.
2. **Mobile (`servio_mobile`):** Remove `SimulatedRouteMapCard` and fake GPS coordinates/controls from customer `LiveServiceTrackingScreen` while keeping status cards and timeline. Build `OrderBarangApiService` (`:8005`), `FinanceApiService` (`:8006`), and `OrderJasaApiService` (`:8007`), integrate them into `CartController`, `ProductOrderController`, `SPayWalletController`, `AccountHubController` (logbook), and `ServiceOrderController` with `Idempotency-Key` support, `_disposed` guards, and offline/mock fallback for standalone widget tests, wired through `AppControllerRegistry`.

**Spec:** [rencana-implementasi.md](file:///d:/website%20latihan/servio/servio_mobile/docs/customer/rencana-implementasi.md)

## Global Constraints
- **Opsi 1 Auth:** Mobile uses `Authorization: Bearer <token>` only; never ship `X-Gateway-Key`.
- **Workspace Rules (`AGENTS.md`):** Every `.dart` file `< 1000` lines; Light + Dark theme tokens only; Web-safe (`kIsWeb`, zero unconditional `dart:io`).
- **GPS Map Removal:** Remove live GPS map UI (`SimulatedRouteMapCard` & coordinate/telemetry drift controls) from customer `LiveServiceTrackingScreen`; preserve status progression and timeline checkpoints from `:8005` / `:8007`.
- **Offline Compatibility:** Preserve zero-arg constructors and deterministic mock fallbacks on `CartController`, `ProductOrderController`, `ServiceOrderController`, `SPayWalletController`, and `AccountHubController` so existing tests stay green when `canUseRemote()` is false.
- **No Push:** Keep all commits local on `servio_web_13` `main` and `servio_mobile` `feat/phase3-orders-finance-logbook`.

---

### Task 1: Backend Finance Bearer Auth Hardening (`:8006`) & Logbook Endpoint (`:8007`)
- Harden `:8006` `AuthenticateFinanceActor` (`servio_token` cookie fallback, `organization_is_active`/`membership_is_active`, production `test_` key check) + `tests/Feature/BearerAuthIntrospectionTest.php`.
- Add `GET /api/v1/order-jasa/logbook` (`CustomerOrderController@logbook` in `:8007`) returning `COMPLETED` service orders scoped by `customer_id` + optional `?search=` & `?per_page=` with work items, installed spareparts, provider/technician info, and total cost + `tests/Feature/ServiceLogbookFeatureTest.php`.
- Commit on `servio_web_13` `main`.

### Task 2: Mobile Live GPS Map Removal & Tracking Cleanup
- Remove `SimulatedRouteMapCard`, `_TelemetryControlBar`, GPS lat/lng toast/text, and `StaleTelemetryBanner` GPS drift controls from `LiveServiceTrackingScreen`; preserve `TrackingStageProgressionCard`, `TrackingWorkerSummaryCard`, timeline section, Refresh button, Salin Link, and Chat Teknisi.
- Verify `ShipmentTrackingScreen` has no GPS map widget and renders status + manifest checkpoints.
- Update `tracking_and_cycle_screens_test.dart` & `tracking_orders_parity_test.dart` to assert `find.byType(SimulatedRouteMapCard)` is `findsNothing` while status/timeline assertions pass.
- Commit on `feat/phase3-orders-finance-logbook`.

### Task 3: Mobile `:8005`, `:8006`, `:8007` API Services & JSON Mappers (TDD)
- Create `order_barang_json_mappers.dart` & `order_barang_api_service.dart` (`:8005` cart, quote, checkout, payment-intent, cancel-unpaid, orders, confirm-received, cancel, cancellation-requests).
- Create `finance_json_mappers.dart` & `finance_api_service.dart` (`:8006` payment-channels, payments/show, sync-status, receipt, spay/me, spay/me/movements, me/refunds, bank-destinations, withdrawals/quote, withdrawals).
- Create `order_jasa_json_mappers.dart` & `order_jasa_api_service.dart` (`:8007` orders list/detail/timeline/payments/retry/switch-method/create/consent/complete/cancel/issues + `GET /logbook`).
- Write `MockClient` unit tests for all 3 API services cleanly.
- Commit on `feat/phase3-orders-finance-logbook`.

### Task 4: Mobile `05A` Cart, Checkout, Payment, Order Detail & Shipment Tracking Integration
- Wire `CartController` & `ProductOrderController` (with `_disposed`/`_safeNotify`, `Idempotency-Key`, remote sync + fallback) to `:8005` & `:8006`.
- Wire `CartScreen`, `ProductCheckoutScreen`, `ProductPaymentScreen`, `ProductOrderDetailScreen`, and `ShipmentTrackingScreen`.
- Write controller + widget integration tests; verify targeted + `flutter analyze --no-pub`.
- Commit on `feat/phase3-orders-finance-logbook`.

### Task 5: Mobile `S-Pay Wallet` (`:8006`) & `Buku Logbook Servis` (`:8007`) Integration
- Wire `SPayWalletController` (`REFUND_ONLY` enforced) + `SPayWalletScreen` (bank add, quote, withdrawal submission, movement/refund sync) to `FinanceApiService`.
- Wire `AccountHubController` + `ServiceLogbookScreen` to `OrderJasaApiService.fetchLogbook()`.
- Write unit + widget tests; verify targeted + `flutter analyze --no-pub`.
- Commit on `feat/phase3-orders-finance-logbook`.

### Task 6: Mobile `05B` Bookings, Service Orders, Quotation, Proof, Completion, Payment & `AppControllerRegistry` Wiring
- Wire `ServiceOrderController` (with `_disposed`/`_safeNotify`, `Idempotency-Key`, remote sync + fallback) to `OrderJasaApiService` & `FinanceApiService`.
- Wire `BookingWizardScreen`, `BookingsListScreen`, `OrdersHubTab`, `ServiceOrderDetailScreen`, `LiveServiceTrackingScreen`, `QuotationReviewScreen`, `ProofReviewScreen`, `ServiceCompletionScreen`, `ServicePaymentScreen`, and `AppControllerRegistry` + `AppRouter` (`refreshLiveSessionSync` + `resetForLogout`).
- Check every `.dart` file `< 1000` lines, run `flutter analyze --no-pub`, and run FULL `flutter test --no-pub`.
- Commit on `feat/phase3-orders-finance-logbook`.
