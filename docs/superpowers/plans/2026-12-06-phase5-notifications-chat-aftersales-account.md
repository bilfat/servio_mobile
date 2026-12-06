# Phase 5 Implementation Plan: Customer Notifikasi, Chat Realtime, After-Sales (Garansi, Retur, Komplain, Ulasan) & Akun Hub (`CUST-22`–`CUST-27`)

> **For Claude:** REQUIRED SUB-SKILL: Use `superpowers:executing-plans` (or `superpowers:subagent-driven-development` when subagent pool is available) to execute this plan task-by-task cleanly with TDD RED->GREEN, modular `< 400`-line files (`< 1000` hard cap), and `0` hardcoded UI tokens outside `lib/core/theme/`.

**Goal:** Build and wire the complete Customer post-transaction, communication, protection, loyalty, maintenance, and account management experience (`CUST-22`–`CUST-27`), seamlessly integrated with Phases 1–4 (`ServioApp`, `CustomerPhase1ShellScreen`, `OrdersHubTab`, `ProductOrderDetailScreen`, `ServiceOrderDetailScreen`, and `SPayWalletController`).

**Architecture:**
- Strictly 100% frontend-only Flutter with deterministic local mock state (`lib/data/mock/`) and `ChangeNotifier` controllers (`CustomerNotificationController`, `ChatController`, `AfterSalesController`, `AccountHubController`, plus extended `AppSessionController` & `LocationController`).
- Single Theme Folder Rule (`lib/core/theme/`): `0` hardcoded `Color(0x...)`, `Colors.*` (except `Colors.transparent`), `fontSize:`, or `BorderRadius.` outside `lib/core/theme/`.
- Every file kept modular (`< 400` lines target, strictly `< 1000` lines hard cap) and verified for overflow safety at `360px` width + `1.3x` `textScaler` in Dark Mode.
- `servio_web_13/` stays 100% untouched.

---

### Task 1: Phase 5 Core Extensions (`RouteNames`, `RouteGuards`, `AppUser`, `AppSessionController`, `LocationController`) & Models/Mock Repositories

**Files:**
- Modify: `lib/core/router/route_names.dart` (add `chatRoom`, `warrantyDetail`, `returns`, `returnsNew`, `returnDetail`, `complaintDetail`, `orderReview`, `maintenanceDetail`, `profileAddresses`)
- Modify: `lib/core/router/route_guards.dart` (protect `/chat/`, `/maintenance/`, `/reviews/` dynamic routes for Guest while keeping `/support`, `/how-it-works`, `/faq`, `/contact` public)
- Modify: `lib/features/auth/models/app_user.dart` (add optional `bio`, `emergencyContact`)
- Modify: `lib/core/state/app_session_controller.dart` (add `updateProfile`, `completeNik` permanent 16-digit, `changePassword`)
- Modify: `lib/core/state/location_controller.dart` (add `setDefaultAddress`, `removeAddress` with fallback default promotion)
- Create: `lib/features/notifications/models/notification_models.dart` & `lib/data/mock/mock_notifications.dart`
- Create: `lib/features/chat/models/chat_models.dart` & `lib/data/mock/mock_chat_conversations.dart`
- Create: `lib/features/after_sales/models/after_sales_models.dart` & `lib/data/mock/mock_after_sales.dart`
- Create: `lib/features/account/models/account_feature_models.dart` & `lib/data/mock/mock_account_features.dart`
- Modify: `test/core/router/app_router_test.dart` & `test/core/state/app_session_controller_test.dart`
- Create: `test/features/after_sales/phase5_models_and_core_test.dart`

- [ ] **Step 1: Write failing unit/router tests for new Phase 5 routes, guards, `AppUser`/`AppSessionController` profile/NIK/password helpers, `LocationController` delete/default CRUD, and Phase 5 models**
- [ ] **Step 2: Run tests to verify RED**
- [ ] **Step 3: Implement all Task 1 extensions, models, and Indonesian mock repositories**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 1**

---

### Task 2: Phase 5 State Controllers (`CustomerNotificationController`, `ChatController`, `AfterSalesController`, `AccountHubController`)

**Files:**
- Create: `lib/features/notifications/controllers/customer_notification_controller.dart`
- Create: `lib/features/chat/controllers/chat_controller.dart`
- Create: `lib/features/after_sales/controllers/after_sales_controller.dart`
- Create: `lib/features/account/controllers/account_hub_controller.dart`
- Create: `test/features/after_sales/phase5_controllers_test.dart`

- [ ] **Step 1: Write failing controller unit tests (notification filters + `markAllRead`, chat search/send/context/delivery status progression, `AfterSalesController` one-claim-per-transaction + 72h SLA overdue + S-Pay refund sync + physical return shipping + complaint mediation + 1x permanent review + eligibility rules, `AccountHubController` maintenance snooze/freq + loyalty promo claim + device session revoke + support ticket `SRV-TCK-XXXXXX`)**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement all 4 modular controllers (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 2**

---

### Task 3: Tab `Notif` (`CUST-22`) & Realtime Chat UI (`CUST-23`)

**Files:**
- Create: `lib/features/notifications/widgets/notification_filter_pills.dart`
- Create: `lib/features/notifications/widgets/notification_item_card.dart`
- Create: `lib/features/notifications/screens/customer_notifications_screen.dart`
- Create: `lib/features/chat/widgets/chat_context_card.dart`
- Create: `lib/features/chat/widgets/chat_message_bubble.dart`
- Create: `lib/features/chat/widgets/camera_capture_sheet.dart`
- Create: `lib/features/chat/screens/chat_inbox_screen.dart`
- Create: `lib/features/chat/screens/chat_room_screen.dart`
- Create: `test/features/chat/notifications_and_chat_test.dart`

- [ ] **Step 1: Write failing widget tests for `CustomerNotificationsScreen` (4 filter pills, `Tandai Semua Dibaca`, tap navigation), `ChatInboxScreen` (live search, 4 tabs, unread badges, Guest/Customer/Worker role display prep), `ChatRoomScreen` (security banner, 6 context cards with Lihat/Send/Dismiss, gallery + `CameraCaptureSheet` front/back retake/use, quick chips, delivery ticks, Lightbox), & `360px + 1.3x` Dark Mode safety**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement notifications & chat modular screens/widgets (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 3**

---

### Task 4: Pusat Garansi & Detail Garansi / Kasus (`CUST-24`, `/warranties` & `/warranties/:warrantyId`)

**Files:**
- Create: `lib/features/after_sales/widgets/claim_progress_timeline.dart`
- Create: `lib/features/after_sales/widgets/warranty_claim_sheet.dart`
- Create: `lib/features/after_sales/widgets/return_shipping_form_sheet.dart`
- Create: `lib/features/after_sales/widgets/warranty_decision_sheets.dart`
- Create: `lib/features/after_sales/screens/warranties_hub_screen.dart`
- Create: `lib/features/after_sales/screens/warranty_detail_screen.dart`
- Create: `test/features/after_sales/warranties_screens_test.dart`

- [ ] **Step 1: Write failing widget tests for `WarrantiesHubScreen` (4 clickable KPIs, 3 tabs, filters/search, `WarrantyClaimSheet` min-10-char + max-4-photos + 1-claim transition out of Active), `WarrantyDetailScreen` (`caseId`/`warrantyId`/`orderId` resolution, interactive `ClaimProgressTimeline` popover, SLA 72h overdue escalation, `ReturnShippingFormSheet`, solution Accept/Decline, extra evidence, confirm completion), & `360px + 1.3x` Dark Mode safety**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement warranties modular widgets & screens (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 4**

---

### Task 5: Retur Barang (`CUST-25`) & Komplain Mediasi + Rating/Ulasan (`CUST-26`)

**Files:**
- Create: `lib/features/after_sales/screens/return_eligibility_screen.dart`
- Create: `lib/features/after_sales/screens/return_detail_screen.dart`
- Create: `lib/features/after_sales/screens/complaint_mediation_screen.dart`
- Create: `lib/features/after_sales/widgets/star_rating_picker.dart`
- Create: `lib/features/after_sales/screens/order_review_screen.dart`
- Create: `test/features/after_sales/returns_complaints_reviews_test.dart`

- [ ] **Step 1: Write failing widget tests for `/returns/new` eligibility checks + warranty diversion banner, `/returns/:returnId` warehouse copy + resi input + QC/finance refund status, `/complaints/:caseId` 3-party timeline + CS escrow recommendation + `Terima Solusi Mediasi` / `Ajukan Banding`, `/reviews/:orderId` 1x permanent multi-target rating + `StarRatingPicker` 48dp + preset tags + 3 photos + read-only verified view, & `360px + 1.3x` Dark Mode safety**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement returns, mediation, and review screens (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 5**

---

### Task 6: Tab `Akun` Hub Shopee-Style, Profil & Buku Alamat CRUD, & Keamanan (`CUST-27` Bagian 1)

**Files:**
- Create: `lib/features/account/widgets/shopee_orders_shortcut_card.dart`
- Create: `lib/features/account/screens/customer_account_hub_tab.dart`
- Create: `lib/features/account/widgets/edit_profile_sheet.dart`
- Create: `lib/features/account/widgets/address_book_section.dart`
- Create: `lib/features/account/screens/profile_detail_screen.dart`
- Create: `lib/features/account/screens/security_screen.dart`
- Create: `test/features/account/account_profile_security_test.dart`

- [ ] **Step 1: Write failing widget tests for `CustomerAccountHubTab` (Shopee `Pesanan Saya` 5 shortcut counters, Dompet & Perlindungan, Aktivitas & Pengaturan, ThemeSwitcherTile, Guest mode access to `/support`/`/faq`/`/how-it-works`), `ProfileDetailScreen` (6 identity boxes, permanent 16-digit `Lengkapi NIK`, `EditProfileSheet`, `AddressBookSection` add/edit/set-default/delete with confirm), `SecurityScreen` (Change Password `min 8` revokes other sessions, active devices revoke & revoke-all, NO 2FA/PIN), & `360px + 1.3x` Dark Mode safety**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement Account Hub, Profile, Address Book CRUD, and Security screens (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 6**

---

### Task 7: Perawatan Berkala, Loyalty Wallet, Logbook, Favorit, Rekomendasi & Support/FAQ (`CUST-27` Bagian 2)

**Files:**
- Create: `lib/features/account/screens/maintenance_list_screen.dart`
- Create: `lib/features/account/screens/maintenance_detail_screen.dart`
- Create: `lib/features/account/screens/loyalty_wallet_screen.dart`
- Create: `lib/features/account/screens/service_logbook_screen.dart`
- Create: `lib/features/account/screens/favorites_screen.dart`
- Create: `lib/features/account/screens/recommendations_screen.dart`
- Create: `lib/features/account/screens/support_hub_screen.dart`
- Create: `lib/features/account/screens/how_it_works_screen.dart`
- Create: `lib/features/account/screens/faq_screen.dart`
- Create: `lib/features/account/screens/contact_us_screen.dart`
- Create: `test/features/account/account_ecosystem_screens_test.dart`

- [ ] **Step 1: Write failing widget tests for Maintenance (list + detail snooze 7d/14d, interval 1|3|6|12m, Booking Wizard handoff), Loyalty Wallet (tier hero, Servio Koin, auto-uppercase promo claim, copy voucher), Logbook (PDF toast + same technician rebook), Favorites & Recommendations (`👍/👎` + Booking Wizard handoff), Support/FAQ/HowItWorks/Contact (Guest FAQ search/filters, 12 FAQs, contact form -> `SRV-TCK-XXXXXX`), & `360px + 1.3x` Dark Mode safety**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Implement all 10 modular account ecosystem screens (`< 400` lines/file)**
- [ ] **Step 4: Run `flutter test` & `flutter analyze` to verify GREEN**
- [ ] **Step 5: Commit Task 7**

---

### Task 8: Full Phase 5 `ServioApp` Wiring, Shell Integration, Cross-Phase Handoffs & E2E Verification

**Files:**
- Modify: `lib/app.dart` (own & dispose Phase 5 controllers, wire all Phase 5 static + pattern routes including `/profile/addresses` -> `/profile` and `/returns` -> `/warranties`)
- Modify: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (wire real Tab 3 `CustomerNotificationsScreen`, Tab 4 `CustomerAccountHubTab`, live `unreadNotifCount`, `resetForLogout()` across Phase 5 controllers)
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart` (pass live `loyaltyPoints` / loyalty tier from `AccountHubController` when injected)
- Modify: `lib/features/discovery/screens/service_detail_screen.dart` / `product_detail_screen.dart` / `service_order_detail_screen.dart` / `product_order_detail_screen.dart` (wire real `Chat` context & `Warranty` / `Review` route handoffs where appropriate without breaking existing unit tests)
- Modify: `test/widget_test.dart` (Guest access check on `/support` + `/faq` vs redirect on `/chat` + `/warranties` + `/profile`, plus full Authenticated Customer Phase 5 E2E journey: Notifications -> Chat + Context + Camera -> Warranties Claim + Detail -> Returns & Mediation & Review -> Shopee Account Hub -> Profile/NIK/Address -> Security -> Maintenance/Loyalty/Support)

- [ ] **Step 1: Write failing Phase 5 E2E tests in `test/widget_test.dart`**
- [ ] **Step 2: Run test to verify RED**
- [ ] **Step 3: Wire all Phase 5 routes, controllers, and cross-phase handoffs cleanly**
- [ ] **Step 4: Run full `flutter test`, `flutter analyze`, hardcoded token scan (`0` violations), `< 1000` line scan (`0` files), and verify `servio_web_13/` untouched**
- [ ] **Step 5: Commit Task 8**
