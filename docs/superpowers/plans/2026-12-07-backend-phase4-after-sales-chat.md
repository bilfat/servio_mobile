# Tahap 4: After-Sales (`:8008`) & Real-Time Chat (`:8009` + Reverb `:8089`) Implementation Plan

> **For agentic workers:** Execute task-by-task using strict TDD (`RED -> GREEN -> REFACTOR -> COMMIT`), keeping all `.dart` files strictly under 1,000 lines, preserving zero `X-Gateway-Key` / zero unconditional `dart:io`, and leaving git commits local (NO GitHub push).

**Goal:** Connect `servio_mobile` After-Sales (Warranties, Returns/Claims, Reviews on `:8008`) and Real-Time Chat (`ChatInboxScreen`, `ChatRoomScreen`, media upload on `:8009` + Laravel Reverb `:8089` WebSocket) to real backend APIs via `routes/api.php` + `Authorization: Bearer <token>`, while keeping **Mediasi Sengketa 3-Pihak** (`ComplaintMediationScreen`) mock-only per `docs/customer/rencana-implementasi.md`.

---

## Architecture & Decisions

1. **Backend Hardening (`servio_web_13`)**:
   - **`:8008` (`after-sales-service`)**: `AuthenticateAfterSalesActor` + `IdentityServiceClient` already perform Bearer token introspection via `POST /internal/v1/auth/sessions/introspect` with `X-Internal-Service-Key`. Verify `bootstrap/app.php` & PHPUnit (`BearerAuthIntrospectionTest`, customer warranty/case/review feature tests).
   - **`:8009` (`chat-service`)**:
     - Fix missing env keys in `chat-service/.env`: `IDENTITY_INTERNAL_BASE_URL=http://127.0.0.1:8001`, `IDENTITY_INTERNAL_SERVICE_KEY=servio_local_internal_service_key_2026`, `SERVICE_INTERNAL_SERVICE_KEY=servio_local_internal_service_key_2026`, `SERVICE_GATEWAY_KEY=servio_local_gateway_key_2026`.
     - Update `chat-service/config/services.php` so `identity.internal_key` falls back cleanly to `env('IDENTITY_INTERNAL_SERVICE_KEY', env('SERVICE_INTERNAL_SERVICE_KEY'))` and `gateway.key` falls back to `env('GATEWAY_INTERNAL_SECRET', env('SERVICE_GATEWAY_KEY'))`.
     - Verify `chat-service` `BearerAuthIntrospectionTest.php` passes across conversation initiation, inbox listing, messages, media upload, and presence heartbeat.

2. **Mobile After-Sales (`:8008`)**:
   - Note: `after_sales_controller.dart` is already 943 lines. Keep remote API wiring modular by placing HTTP calls in `AfterSalesApiService` + `after_sales_json_mappers.dart`, and implementing remote controller methods inside a clean `part` or mixin (`after_sales_remote_mixin.dart`) / cleanly organized collaborator so **no file exceeds 950 lines**.
   - Screens connected: `WarrantiesHubScreen`, `WarrantyDetailScreen`, `ReturnEligibilityScreen`, `ReturnDetailScreen`, `OrderReviewScreen`, plus `WarrantyClaimSheet`, `WarrantyDecisionSheets`, `ReturnShippingFormSheet`.
   - `ComplaintMediationScreen` remains mock-only per specification (`docs/customer/rencana-implementasi.md` §3.B.2).

3. **Mobile Real-Time Chat (`:8009` + Reverb `:8089`)**:
   - Add `ApiConfig.reverbWsUrl` (`ws://<host>:8089/app/<key>?protocol=7&client=dart&version=1.0&flash=false`) and `ApiConfig.resolveMediaUrl(...)` support for `:8009/storage/...`.
   - Create `ChatApiService` (`lib/features/chat/services/chat_api_service.dart`) + `chat_json_mappers.dart` for `/chat/conversations/initiate`, `/chat/conversations`, `/chat/conversations/{id}/messages`, `/chat/conversations/{id}/status`, `/chat/upload-media`, `/chat/presence/heartbeat`.
   - Create cross-platform `ReverbSocketClient` (`lib/features/chat/services/reverb_socket_client.dart` with conditional `reverb_socket_connector_io.dart` / `reverb_socket_connector_stub.dart` — zero unconditional `dart:io`) handling Pusher/Reverb protocol (`pusher:connection_established`, `pusher:subscribe`, `pusher:ping`/`pong`, `message.new`, `message.status_updated`) plus graceful timer fallback on Web/offline.
   - Connect `ChatController`, `ChatInboxScreen`, `ChatRoomScreen`, `AppControllerRegistry` (`chatController` wired for customer live sessions, `refreshLiveSessionSync`, `resetForLogout`).

---

## Task Breakdown

- **Task 1 (Backend `:8008` & `:8009` Bearer Auth Verification & Runtime Env Fix)**:
  - Update `chat-service/.env`, `chat-service/config/services.php`, verify `chat-service` `bootstrap/app.php` (`encryptCookies` except `servio_session`/`servio_token`).
  - Expand/run `chat-service` `BearerAuthIntrospectionTest` + `after-sales-service` `BearerAuthIntrospectionTest`, `CaseSubmissionAndValidationTest`, `ReviewAndRatingPolicyTest`.
  - Commit in `servio_web_13` (`main`, local only).

- **Task 2 (Mobile After-Sales `:8008` API Service, Mappers & `AfterSalesController` Sync)**:
  - Write RED unit tests (`test/features/after_sales/after_sales_api_service_test.dart` & `after_sales_api_sync_test.dart`).
  - Create `after_sales_json_mappers.dart`, `after_sales_api_service.dart`, and wire remote methods (`syncFromRemote`, `submitWarrantyClaimRemote`, `addAdditionalEvidenceRemote`, `decideSolutionProposalRemote`, `escalateOrReportRejectedClaimRemote`, `submitReturnShippingRemote`, `confirmCaseCompletionRemote`, `submitOrderReviewRemote`, `loadOrderReviewRemote`) onto `AfterSalesController` without exceeding 1,000 lines.
  - Run `flutter analyze --no-pub` & tests -> GREEN -> commit.

- **Task 3 (Wire After-Sales Screens & Modals + Keep Mediation Mock)**:
  - Connect `WarrantiesHubScreen`, `WarrantyDetailScreen`, `ReturnEligibilityScreen`, `ReturnDetailScreen`, `OrderReviewScreen`, `WarrantyClaimSheet`, `WarrantyDecisionSheets`, `ReturnShippingFormSheet`.
  - Run existing + new after-sales tests -> GREEN -> commit.

- **Task 4 (Mobile Chat `:8009` API Service, Reverb `:8089` Client & `ChatController` Wiring)**:
  - Write RED unit tests (`test/features/chat/chat_api_and_reverb_test.dart`).
  - Update `ApiConfig` (`reverbWsUrl`), create `chat_json_mappers.dart`, `chat_api_service.dart`, `reverb_socket_connector_stub.dart`, `reverb_socket_connector_io.dart`, `reverb_socket_client.dart`.
  - Connect `ChatController` (`syncInboxRemote`, `openOrCreateConversationRemote`, `loadMessagesRemote`, `sendMessageRemote`, `markConversationReadRemote`, `connectRealtimeChannel`, `disconnectRealtimeChannel`, `sendPresenceHeartbeat`).
  - Run `flutter analyze --no-pub` & tests -> GREEN -> commit.

- **Task 5 (Wire Chat Screens, AppControllerRegistry & Full Whole-Branch Verification)**:
  - Connect `ChatInboxScreen`, `ChatRoomScreen`, `AppControllerRegistry` (`afterSalesController`, `chatController`, `refreshLiveSessionSync`, `resetForLogout`).
  - Verify all `.dart` files `< 1,000` lines, run full `flutter analyze --no-pub` (0 issues), full `flutter test --no-pub` (100% pass), and final backend PHPUnit verification in `servio_web_13`.
