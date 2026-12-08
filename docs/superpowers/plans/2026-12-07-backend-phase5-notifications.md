# Backend Integration Phase 5 — `notification-service` (`:8010`), S2S Dispatchers (`:8005`–`:8009`), & Mobile Wiring Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `subagent-driven-development` (recommended) or `executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and verify the new **`notification-service` (`:8010`, DB `servio_notification_db`)**, add best-effort internal S2S notification triggers across `:8005`–`:8009`, register `:8010` in the PowerShell operational scripts, and connect `servio_mobile` (`CustomerNotificationsScreen`, `WorkerNotificationsScreen`, badges, & `AppControllerRegistry`) via `routes/api.php` + Bearer token auth.

**Architecture:**
- **`notification-service` (`:8010`)**: Laravel 12 microservice with MySQL (`servio_notification_db` in `.env`, SQLite `:memory:` in `phpunit.xml`), authenticating actors via `X-Gateway-Key` + actor headers OR `Authorization: Bearer <token>` introspection against `identity-service` (`:8001`), and authenticating internal S2S callers via `X-Internal-Service-Key`.
- **S2S Dispatchers (`:8005`–`:8009`)**: Each service emits best-effort non-blocking (`timeout(2)`, `try/catch \Throwable`, idempotent `dedup_key`) `POST /internal/v1/notifications` calls on key post-commit domain transitions.
- **Mobile (`servio_mobile`)**: `NotificationsApiService` connects `CustomerNotificationController` and `WorkerNotificationController` to `:8010` when `hasLiveSession` is active, preserving zero-arg seeded mock constructors for guest/unit-test compatibility. Keep all `.dart` files strictly `< 1,000` lines.
- **Git constraint:** Keep all commits strictly **local** (`servio_web_13` `main`, `servio_mobile` `feat/phase5-notifications`). Do **NOT** push to GitHub.

---

### Task 1: Scaffold `notification-service` (`:8010`) & Operational PS1 Scripts (`servio_web_13`)

**Files:**
- Create: `servio_web_13/backend/services/notification-service/` (Laravel 12 structure mirrored from `after-sales-service`: `artisan`, `composer.json`, `composer.lock`, `public/index.php`, `bootstrap/app.php`, `bootstrap/providers.php`, `config/{app,auth,cache,database,logging,notification,services}.php`, `.env`, `.env.example`, `.env.testing`, `phpunit.xml`, `.gitignore`)
- Create: `servio_web_13/backend/services/notification-service/database/migrations/2026_12_07_000001_create_notifications_table.php`
- Create: `servio_web_13/backend/services/notification-service/app/Models/NotificationRecord.php`
- Create: `servio_web_13/backend/services/notification-service/app/Support/{ApiResponse,AuthenticatedActor}.php`
- Create: `servio_web_13/backend/services/notification-service/app/Infrastructure/Identity/IdentityServiceClient.php`
- Create: `servio_web_13/backend/services/notification-service/app/Http/Middleware/{AuthenticateNotificationActor,RequireInternalServiceKey}.php`
- Create: `servio_web_13/backend/services/notification-service/app/Services/{NotificationFeedService,OutboxEventMapper}.php`
- Create: `servio_web_13/backend/services/notification-service/app/Http/Controllers/Api/{HealthController,NotificationController}.php`
- Create: `servio_web_13/backend/services/notification-service/app/Http/Controllers/Internal/InternalNotificationController.php`
- Create: `servio_web_13/backend/services/notification-service/routes/{api,internal,web,console}.php`
- Create: `servio_web_13/backend/services/notification-service/tests/Feature/{NotificationApiTest,InternalNotificationIngestTest}.php`
- Modify: `servio_web_13/start-microservices-background.ps1`, `status-microservices.ps1`, `stop-microservices.ps1`

**Acceptance Criteria:**
- `GET /api/v1/notifications/health` and `GET /api/health` return 200 OK.
- `GET /api/v1/notifications`, `GET /api/v1/notifications/unread-count`, `POST /api/v1/notifications/{id}/read`, `POST /api/v1/notifications/read-all` authenticate via Bearer token introspection (`:8001`) and gateway headers, enforce anti-IDOR (`recipient_user_id === actor.id`), filter by `category` (`ORDER|PAYMENT|WARRANTY|CHAT|SYSTEM`) and `unread_only`.
- `POST /internal/v1/notifications` (single or batch `items`) and `POST /internal/v1/notifications/events` (compatible with `after-sales:dispatch-outbox`) require `X-Internal-Service-Key` and deduplicate idempotently via `dedup_key`.
- PHPUnit passes 100%, XAMPP MySQL DB `servio_notification_db` (when available/started briefly for migration) migrates cleanly, and all 3 PS1 scripts include port `8010`.

---

### Task 2: S2S Notification Dispatchers in `:8005`, `:8006`, `:8007`, `:8008`, `:8009` (`servio_web_13`)

**Files:**
- Modify/Create in `:8005` (`order-barang-service`): `NotificationClient.php`, `config/order.php`, `.env`, hook in `OrderTransitionService.php`, `CancellationService.php`, `InternalOrderEventController.php`, feature test.
- Modify/Create in `:8006` (`finance-service`): `NotificationClient.php`, `config/finance.php`, `.env`, hook in `PaymentVerificationService.php`, `RefundExecutionService.php`, `WithdrawalService.php`, feature test.
- Modify/Create in `:8007` (`order-jasa-service`): `NotificationClient.php`, `config/order_jasa.php`, `.env`, hook in `ProviderOrderController.php`, `ProviderDispatchService.php`, `WorkerLifecycleService.php`, `ConsentService.php`, `CompletionAndSettlementService.php`, `CancellationService.php`, `InternalOrderJasaController.php`, `WorkerTaskController.php`, feature test.
- Modify/Create in `:8008` (`after-sales-service`): `NotificationClient.php`, `.env`, hook in `CaseService.php`, `DecisionService.php`, `PhysicalReturnService.php`, `ResolutionService.php`, `BusinessCaseController.php`, `SlaService.php`, `ReviewService.php`, feature test.
- Modify/Create in `:8009` (`chat-service`): `NotificationClient.php`, `config/services.php`, `.env`, hook in `MessageController.php`, feature test.

**Acceptance Criteria:**
- Every S2S notification call is post-commit (or non-blocking inside `try/catch \Throwable` + `Log::warning`), timeout `2s`, never fails the primary transaction when `:8010` is offline or slow.
- Uses exact mobile deep links matching `RouteNames` (`/orders/...`, `/orders/products/...`, `/tracking/...`, `/quotations/...`, `/proof/...`, `/spay`, `/warranties/...`, `/returns/...`, `/reviews/...`, `/chat/...`, `/worker/jobs/...`).
- PHPUnit tests pass across all 5 modified services.

---

### Task 3: Mobile `:8010` API Service, Mappers & Controllers (`servio_mobile`)

**Files:**
- Modify: `lib/core/network/api_config.dart` (add `notificationBaseUrl` on `:8010` + `SERVIO_NOTIFICATION_URL` env override)
- Create: `lib/features/notifications/services/{notification_json_mappers,notifications_api_service}.dart`
- Modify: `lib/features/notifications/models/notification_models.dart` (preserve existing constructor/fields + add `backendCategory` & helper mapping `ORDER`/`CHAT` -> `orderUpdate`, `PAYMENT`/`WARRANTY` -> `warrantySpay`, `SYSTEM` -> `maintenancePromo`)
- Modify: `lib/features/notifications/controllers/customer_notification_controller.dart`
- Modify: `lib/features/worker_portal/controllers/worker_notification_controller.dart`
- Create: `test/features/notifications/{notifications_api_service_test,notification_controllers_sync_test}.dart`

**Acceptance Criteria:**
- `CustomerNotificationController` and `WorkerNotificationController` preserve backward-compatible zero-arg constructors (`MockNotifications` / `MockWorkerPortal`) while syncing live from `:8010` when `canUseRemote()` is `true`.
- Optimistic `markAsRead` and `markAllRead` persist to `:8010` in the background and revert/report cleanly if remote fails, updating `unreadCount` accurately.
- Unit tests pass 100%.

---

### Task 4: Mobile Notification UI, AppControllerRegistry & Full Verification (`servio_mobile`)

**Files:**
- Modify: `lib/features/notifications/screens/customer_notifications_screen.dart` (sync on open when live, `RefreshIndicator`, loading/error banner with retry, safe route navigation fallback)
- Modify: `lib/features/worker_portal/screens/worker_notifications_screen.dart` (sync on open when live, `RefreshIndicator`, non-blocking status feedback)
- Modify: `lib/core/state/app_controller_registry.dart` (wire `notificationService` into `notificationController` and `workerNotifController`, sync in `refreshLiveSessionSync()` per active role, clean reset on logout)
- Create/Update: `test/features/notifications/customer_notifications_live_widget_test.dart`

**Acceptance Criteria:**
- `flutter analyze --no-pub` -> `No issues found!`.
- Full `flutter test --no-pub` passes 100%.
- All `.dart` files strictly `< 1,000` lines.
- All backend PHPUnit suites (`:8005`–`:8010`) pass cleanly.
- Commits stay strictly local on `servio_web_13` `main` and `servio_mobile` `feat/phase5-notifications`.
