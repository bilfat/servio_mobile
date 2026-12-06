# Phase 7 — Full Customer Role Parity Remediation Plan (`servio_web_13` -> `servio_mobile`)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans or superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Eliminate every UI, form, navigation, state-sync, tracking, refund/return/mediation, chat, profile/address, discovery, and auth-customer parity gap between `servio_web_13` (`src/app/(customer)` + `(public)`) and `servio_mobile` (`lib/`), while keeping the app **100% Frontend-Only** (deterministic local state & mock data) and preserving modular file hygiene.

**Architecture:** Organizes remediation across 8 sequential tasks matching Priorities 1–5 from the Customer parity audit: unifying After-Sales/Order controllers & unreachable routes first, then deepening Refund/Return/Warranty/Mediation/S-Pay parity, Tracking & Orders Hub parity, Booking/Checkout/Address forms, Auth/Discovery/Storefront/AI/Cart, Chat/Profile/Security/Account/Support polish, and a mandatory **Final Web-vs-Mobile Parity Re-Audit Gate** alongside `flutter analyze` + full `flutter test`.

**Tech Stack:** Flutter 3.38.x, Material 3, Phosphor Icons, `ChangeNotifier` controllers, `SharedPreferences` local persistence, `CustomPaint` visual maps/QR, `flutter_test`.

**Spec:** Full Role Customer Parity Audit (comparing `d:/website latihan/servio/servio_web_13/src/` vs `d:/website latihan/servio/servio_mobile/lib/`).

## Global Constraints

- **100% Frontend-Only:** Zero live HTTP/REST calls, zero DB drivers, zero native OS hardware/GPS/camera SDK plugins. Media uploads, QR rendering, maps/GPS, and OAuth/SSO use clean deterministic frontend UI simulations (visual thumbnail cards, vector QR matrix, interactive coordinate/GPS presets).
- **Focus Scope (`Customer Only`):** Remediate Customer & Public-Customer journeys exclusively; do not break existing Phase 6 Worker Portal functionality or tests.
- **Single Theme Source (`lib/core/theme/`):** Zero `Color(0x...)`, non-transparent `Colors.*`, raw `fontSize:`, or `BorderRadius.` outside `lib/core/theme/`.
- **Modular Files:** Target `< 400` lines per file, hard cap `< 1000` lines.
- **Workspace Integrity:** Read-only on `servio_web_13/`. Do not modify `servio_mobile/lib/main.dart`.
- **Mandatory Post-Completion Parity Verification:** Every task must pass `flutter analyze`, new & existing `flutter test` suites (`360px + 1.3x` Dark Mode clean), and Task 8 must execute an explicit line-by-line web-vs-mobile Customer checklist re-audit before declaring completion.

## Review Focus

1. **Zero Dead/Orphaned Routes & Broken Links:** Every route in `app.dart` (`/returns/new`, `/returns/:id`, `/complaints/:id`, `/reviews/:id`, `/auth/reset-password`, `/registration`, `/registration/status`, `/providers/:id/storefront`, `/merchants/:id/storefront`) MUST have working UI entry points.
2. **Unified After-Sales State:** Claims or returns created in `ProductOrderDetailScreen`, `ServiceOrderDetailScreen`, `WarrantiesHubScreen`, or `ReturnEligibilityScreen` MUST reflect immediately across `WarrantiesHubScreen` (Tab 2 & Tab 3), `ReturnDetailScreen`, `ComplaintMediationScreen`, and `SPayWalletScreen`.
3. **Physical Return Drop-Off & 6-Field Submission:** `ReturnShippingFormSheet` & `ReturnDetailScreen` MUST allow optional `trackingNumber` for direct drop-off / Kurir Toko while collecting shipping fee, receipt ref, fee proof ref, and notes.
4. **Address Edit Pre-fill & Explicit Consents:** Editing an existing address via `Ubah` MUST pre-populate `AddressCascadingForm` (`initialAddress` including `RT/RW`, `Kode Pos`, custom label); `BookingWizardState.termsAccepted` MUST default to `false`.
5. **Customer Review Split & Appeal Semantics:** Order review modals (`05A` & `05B`) MUST support per-item rating + separate Toko/Provider vs Teknisi rating + read-only Business Reply; `appealFullRefund` MUST transition complaint status to Supervisor Appeal (`2x24 jam`) rather than auto-crediting S-Pay instantly.

---

### Task 1 (Prioritas 1): Unifikasi State After-Sales, Aktifkan 4 Rute Mati & Footer Trust Card

**Files:**
- Modify: `lib/features/after_sales/controllers/after_sales_controller.dart`
- Modify: `lib/features/product_orders/controllers/product_order_controller.dart`
- Modify: `lib/features/product_orders/widgets/product_order_actions_section.dart`
- Modify: `lib/features/product_orders/widgets/product_order_after_sales_sheets.dart`
- Modify: `lib/features/service_orders/widgets/order_review_warranty_sheets.dart`
- Modify: `lib/features/service_orders/screens/service_completion_screen.dart`
- Modify: `lib/features/account/screens/customer_account_hub_tab.dart`
- Modify: `lib/app.dart`
- Create: `lib/features/account/widgets/customer_footer_trust_card.dart`
- Test: `test/features/after_sales/customer_after_sales_sync_test.dart`

- [ ] **Step 1:** Sync `ProductOrderController` (`requestReturn`, `submitWarrantyClaim`) and `ServiceOrderController` (`WarrantyClaimQuickSheet`) with `AfterSalesController` so claims/returns/complaints submitted anywhere in Customer order flows appear in `WarrantiesHubScreen`, `/returns/:id`, and `/complaints/:id`.
- [ ] **Step 2:** Wire UI buttons/links to `/returns/new`, `/returns/:id`, `/complaints/:id`, and `/reviews/:id` from `ProductOrderActionsSection`, `ServiceOrderDetailScreen`, `ServiceCompletionScreen` (opening `/complaints/disp-901` on dispute submit), and `WarrantiesHubScreen`.
- [ ] **Step 3:** Add `CustomerFooterTrustCard` (4 Trust cards, KBLI 2026 notice, Syarat/Privasi/Pengembalian sheet links) to `CustomerAccountHubTab`.
- [ ] **Step 4:** Run `flutter analyze` & `flutter test test/features/after_sales/customer_after_sales_sync_test.dart`, verify green, commit.

---

### Task 2 (Prioritas 2A): Pusat Garansi, Modal Sertifikat, Detail Garansi/Retur & Form Pengembalian Barang 6-Field

**Files:**
- Modify: `lib/features/after_sales/models/after_sales_models.dart`
- Modify: `lib/data/mock/mock_after_sales.dart`
- Modify: `lib/features/after_sales/screens/warranties_hub_screen.dart`
- Modify: `lib/features/after_sales/screens/warranty_detail_screen.dart`
- Modify: `lib/features/after_sales/screens/return_detail_screen.dart`
- Modify: `lib/features/after_sales/widgets/claim_progress_timeline.dart`
- Modify: `lib/features/after_sales/widgets/return_shipping_form_sheet.dart`
- Modify: `lib/features/after_sales/widgets/warranty_claim_sheet.dart`
- Modify: `lib/features/after_sales/widgets/warranty_decision_sheets.dart`
- Create: `lib/features/after_sales/widgets/warranty_certificate_sheet.dart`
- Create: `lib/features/after_sales/widgets/return_inspection_breakdown_cards.dart`
- Test: `test/features/after_sales/warranty_return_parity_test.dart`

- [ ] **Step 1:** Extend `WarrantiesHubScreen`: add `"Ajukan Klaim / Retur Baru"` & `"Cek Kelayakan Retur"` header CTAs; add Product Warranty Activation (`PERLU_DIAKTIFKAN`) section; upgrade Tab 2 `Sedang Diajukan` cards with inline adaptive milestone indicators, inline Accept/Decline solution, inline Escalate 72h, inline `"Konfirmasi Unit Diterima"` + GoSend link; include `resolvedCases` in Tab 3 `Riwayat Garansi`; add `WarrantyCertificateSheet` (`Lihat Sertifikat`).
- [ ] **Step 2:** Restrict `WarrantyClaimSheet` solutions (`Replacement` Product-only, `Rework` Service-only, `Refund` both) and show coverage/dates summary + visual preview cards.
- [ ] **Step 3:** Upgrade `ReturnShippingFormSheet` & `ReturnDetailScreen` to **6 fields** (`courierName`, optional `trackingNumber` for drop-off, `claimedFee`, `shippingReceiptRef`, `feeProofRef`, `customerNotes`) and add `ReturnInspectionBreakdownCards` (`Return Waived` banner, Warehouse Receipt card, Merchant QC Inspection card, 3-Component Shipping Breakdown, Replacement Shipment + Kurir Toko info, 3-Step Refund Stepper + `RefundBreakdown` card, Final Resolution).
- [ ] **Step 4:** Add `Multi-Claim Switcher (linkedCases)`, adaptive `ClaimProgressTimeline` with tappable step details, `PaidWorkQuote` banner + approval, `warrantyJob` rework status card, evidence thumbnail lightbox, and `REJECTED` + overdue reason-input Escalation in `WarrantyDetailScreen`.
- [ ] **Step 5:** Run `flutter analyze` & `flutter test test/features/after_sales/warranty_return_parity_test.dart` (incl. `360px + 1.3x` Dark Mode), commit.

---

### Task 3 (Prioritas 2B): Cek Kelayakan Retur (`/returns/new`), Mediasi (`/complaints/:id`), Ulasan Multi-Target & S-Pay Parity (`/spay`)

**Files:**
- Modify: `lib/features/after_sales/screens/return_eligibility_screen.dart`
- Modify: `lib/features/after_sales/screens/complaint_mediation_screen.dart`
- Modify: `lib/features/after_sales/screens/order_review_screen.dart`
- Modify: `lib/features/after_sales/controllers/after_sales_controller.dart`
- Modify: `lib/features/product_orders/widgets/product_order_after_sales_sheets.dart`
- Modify: `lib/features/service_orders/widgets/order_review_warranty_sheets.dart`
- Modify: `lib/features/spay/models/spay_models.dart`
- Modify: `lib/features/spay/controllers/spay_wallet_controller.dart`
- Modify: `lib/features/spay/screens/spay_wallet_screen.dart`
- Modify: `lib/features/spay/widgets/spay_tabs_section.dart`
- Modify: `lib/features/spay/widgets/refund_detail_sheet.dart`
- Modify: `lib/features/spay/widgets/spay_withdraw_sheet.dart`
- Test: `test/features/after_sales/mediation_review_spay_parity_test.dart`

- [ ] **Step 1:** Upgrade `ReturnEligibilityScreen`: add `orderItemId` input, default `hasUnboxingVideo: true`, policy badge, 4 quota metadata cards, and Step 12 Handoff Preview (`EXCHANGE` vs `REFUND` + photo thumbnails).
- [ ] **Step 2:** Upgrade `ComplaintMediationScreen`: add `"Tambah Foto Bukti"` selector on reply bar, Dispute Reason/Requested Resolution card, Related Parties card, and fix `appealFullRefund()` to transition status to Supervisor Appeal (`2x24 jam`, non-auto-payout).
- [ ] **Step 3:** Upgrade `OrderReviewScreen` (7 preset tags, image previews, `orderedAt`/`submittedAt`) AND upgrade `Product` & `Service` in-order review sheets to per-item rating, separate Toko/Provider vs Technician rating, preset tags, and permanent read-only mode showing Business Reply.
- [ ] **Step 4:** Upgrade `SPayWalletScreen` & sheets: align BI-FAST fee to `Rp 0 (Gratis)` + `"Hitung Estimasi Biaya Transfer"`; add manual `Refresh` button & tab counters; add sub-breakdown (`product_subtotal_idr`, `shipping_customer_idr`, `app_fee_allocated_idr`, `case_id`, `REVERSED`), 3 timestamps & 4 links in `RefundDetailSheet`; add Direction filter + Search + `Bukti Mutasi S-Pay` detail sheet in Tab 2; add inline `+ Tambah Rekening Baru`, Step 2 spinner, Step 3 struk, and `Simulasi Berhasil`/`Simulasi Gagal` modes in `SPayWithdrawSheet`.
- [ ] **Step 5:** Run `flutter analyze` & tests, commit.

---

### Task 4 (Prioritas 3): Tracking Order Jasa & Pengiriman Barang, Orders Hub & Detail `05B` / `05A` Parity

**Files:**
- Modify: `lib/features/service_orders/models/service_order_models.dart`
- Modify: `lib/features/service_orders/controllers/service_order_controller.dart`
- Modify: `lib/features/service_orders/screens/orders_hub_tab.dart`
- Modify: `lib/features/service_orders/screens/live_service_tracking_screen.dart`
- Modify: `lib/features/service_orders/screens/service_order_detail_screen.dart`
- Modify: `lib/features/service_orders/screens/quotation_review_screen.dart`
- Modify: `lib/features/service_orders/widgets/complete_summary_sections.dart`
- Modify: `lib/features/service_orders/widgets/product_order_card.dart`
- Create: `lib/features/service_orders/widgets/service_legacy_sheets.dart`
- Modify: `lib/features/product_orders/models/product_order_models.dart`
- Modify: `lib/features/product_orders/screens/shipment_tracking_screen.dart`
- Modify: `lib/features/product_orders/screens/product_order_detail_screen.dart`
- Modify: `lib/features/product_orders/widgets/pod_gallery_card.dart`
- Modify: `lib/features/product_orders/widgets/product_order_info_sections.dart`
- Test: `test/features/service_orders/tracking_orders_parity_test.dart`

- [ ] **Step 1:** Upgrade `LiveServiceTrackingScreen`: add `lastUpdated` freshness label, manual `Refresh` action, optional 10s auto-refresh toggle, lat/lng coordinate projection readout, and `TRACKING_STALE` warning banner.
- [ ] **Step 2:** Upgrade `ShipmentTrackingScreen` & `ProductOrderShippingCard`: add GoSend external `trackingUrl` `"Lacak Pengiriman di Gojek"` preview + missing-link amber fallback, clickable `Telepon` & `WhatsApp` actions + `"Pengiriman Sendiri Tanpa GPS"` banner for Kurir Toko, `attempts` failed-delivery history, and visual photo preview tiles in `PodGalleryCard`.
- [ ] **Step 3:** Upgrade `OrdersHubTab` & `ProductOrderCard`: add Search bar (`#orderNumber`, title, store/provider, resi), `Muat Data` refresh button with shimmer pulse, `"Ada Balasan Toko / Penyedia"` badge, inline countdown & POD/Chat Toko shortcuts.
- [ ] **Step 4:** Upgrade `ServiceOrderDetailScreen`, `QuotationReviewScreen` & `ProductOrderDetailScreen`: add `Section I` (Pembatalan & Refund) in `CompleteOrderSummarySheet`, separate `Tolak Kuotasi` action, `RESCHEDULE_PROPOSED` customer accept/reject modal, Legacy `SRV-`/`SC-` flows (`PriceAdjustmentSheet`, 3-option Partner Sparepart card, `INV-...` Invoice modal, 6-category Dispute modal, 1-click Rebook), plus `addOperatingHours` 12h Mon–Sat SLA clock & `Chat Toko` button on `ProductOrderDetailScreen`.
- [ ] **Step 5:** Run `flutter analyze` & tests, commit.

---

### Task 5 (Prioritas 4): Bug Fix Edit Alamat, Checkout 9-Field, Booking Wizard & Payment Gateways

**Files:**
- Modify: `lib/features/location/models/saved_address.dart`
- Modify: `lib/core/state/location_controller.dart`
- Modify: `lib/features/location/widgets/address_cascading_form.dart`
- Modify: `lib/features/account/widgets/address_book_section.dart`
- Modify: `lib/features/checkout/screens/product_checkout_screen.dart`
- Modify: `lib/features/checkout/widgets/checkout_address_card.dart`
- Modify: `lib/features/checkout/screens/product_payment_screen.dart`
- Modify: `lib/features/checkout/widgets/payment_instruction_panel.dart`
- Modify: `lib/features/checkout/widgets/payment_success_view.dart`
- Create: `lib/shared/widgets/qr_matrix_preview.dart`
- Modify: `lib/features/bookings/models/booking_wizard_state.dart`
- Modify: `lib/features/bookings/screens/booking_wizard_screen.dart`
- Modify: `lib/features/bookings/widgets/wizard_step1_dropzone.dart`
- Modify: `lib/features/bookings/widgets/wizard_step2_location.dart`
- Modify: `lib/features/bookings/widgets/wizard_step3_schedule.dart`
- Modify: `lib/features/bookings/widgets/wizard_step4_summary.dart`
- Modify: `lib/features/service_orders/screens/service_payment_screen.dart`
- Test: `test/features/bookings/forms_address_checkout_parity_test.dart`

- [ ] **Step 1:** Fix `AddressCascadingForm` & `AddressBookSection`: add `initialAddress` pre-fill on `Ubah`, required `recipientName` & `phone` validation, `RT/RW` field, editable `Kode Pos` field, custom label (`Lainnya`) input, `Jadikan sebagai alamat utama` checkbox, `"Gunakan GPS"` autofill button inside form, and interactive map pin preview.
- [ ] **Step 2:** Upgrade `CheckoutAddressCard` recipient editor to full 9-field address editing synced with `LocationController`, plus `/profile/addresses` link & dependency/quote error alert toggle.
- [ ] **Step 3:** Upgrade `BookingWizard`: Step 1 visual media thumbnails; Step 2 per-address `Dalam Jangkauan / Di Luar Jangkauan` badge + `serviceMode` selector; Step 3 7 quick-date pills; Step 4 **fix `termsAccepted = false` default**, render 4 SLA policy cards, dynamic submit label, and route to `/payments/:id` when `surveyFee > 0`.
- [ ] **Step 4:** Add `QrMatrixPreview` (`CustomPaint` deterministic QR grid) to `ProductPaymentScreen` & `ServicePaymentScreen`, add 6s auto-check toggle + `Struk Email Resmi` status on `PaymentSuccessView`, and add `billerCode` + `billKey` Mandiri Bill & fee breakdown on `ServicePaymentScreen`.
- [ ] **Step 5:** Run `flutter analyze` & tests, commit.

---

### Task 6 (Prioritas 5A): Auth Customer/Publik Parity, Home Extras, Discovery, Storefront, AI & Cart

**Files:**
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/core/router/route_guards.dart`
- Modify: `lib/app.dart`
- Modify: `lib/features/auth/screens/login_screen.dart`
- Modify: `lib/features/auth/screens/register_customer_screen.dart`
- Modify: `lib/features/auth/screens/worker_invitation_screen.dart`
- Create: `lib/features/auth/screens/reset_password_screen.dart`
- Create: `lib/features/auth/screens/partner_registration_screen.dart`
- Modify: `lib/features/customer_home/screens/customer_home_tab.dart`
- Modify: `lib/features/customer_home/widgets/guest_home_hero_card.dart`
- Modify: `lib/features/customer_home/widgets/ai_promo_sandbox_card.dart`
- Modify: `lib/features/discovery/screens/services_catalog_screen.dart`
- Modify: `lib/features/discovery/widgets/product_filter_sheet.dart`
- Modify: `lib/features/discovery/screens/product_detail_screen.dart`
- Modify: `lib/features/discovery/widgets/product_detail_sections.dart`
- Modify: `lib/features/discovery/widgets/product_related_section.dart`
- Modify: `lib/features/discovery/widgets/service_detail_sections.dart`
- Modify: `lib/features/discovery/screens/provider_storefront_screen.dart`
- Modify: `lib/features/discovery/screens/merchant_storefront_screen.dart`
- Modify: `lib/features/ai_diagnosis/screens/ai_discovery_tab.dart`
- Modify: `lib/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart`
- Modify: `lib/features/cart/screens/cart_screen.dart`
- Modify: `lib/features/cart/widgets/cart_merchant_group_card.dart`
- Modify: `lib/features/cart/widgets/cart_item_row.dart`
- Test: `test/features/discovery/discovery_storefront_auth_parity_test.dart`

- [ ] **Step 1:** Add `/auth/reset-password` (`ResetPasswordScreen`), `/login` & `/register` route aliases, `/registration` & `/registration/status` (`PartnerRegistrationScreen`), Login Google OAuth simulation + active-session banner + inline forgot-password modal, Register optional Customer Step 2 KYC (NIK + KTP + Address) & 1h OTP `SharedPreferences` persistence, and token visibility toggle on `WorkerInvitationScreen`.
- [ ] **Step 2:** Home Tab: add popular search pills + `"Aktifkan GPS"` on Guest Hero, Active Warranty summary card (remaining days), `"Aset Rumah Saya"` quick tile, and `"Lihat Jasa Cocok"` CTA inside `AiPromoSandboxCard` preview.
- [ ] **Step 3:** Discovery, Storefront & Cart: quick sort chip on `/services`, Subcategory multi-select in `ProductFilterSheet`, sticky **`Chat Toko`** + inline Qty stepper + structured Warranty card + Merchant/Provider Reputation box + `Toko Ini` vs `Merchant Lain` filter in `ProductRelatedSection`; `/providers/:id/storefront` & `/merchants/:id/storefront` aliases + `Kategori Etalase` + `Hanya Layanan Aktif` toggle + Store Guarantee card; clickable item/merchant links & thumbnail in `CartScreen`.
- [ ] **Step 4:** AI Discovery: visual thumbnail media previews, local `SharedPreferences` session persistence, AI model status badge, and direct `/bookings/new?...` conversion CTA.
- [ ] **Step 5:** Run `flutter analyze` & tests, commit.

---

### Task 7 (Prioritas 5B): Chat Header/Thumbnails, Profil Avatar & e-KTP, Security Google SSO, Maintenance/Loyalty/Favorit/Logbook/Rekomendasi & Support/Contact

**Files:**
- Modify: `lib/features/chat/widgets/chat_context_card.dart`
- Modify: `lib/features/chat/screens/chat_room_screen.dart`
- Modify: `lib/features/auth/models/app_user.dart`
- Modify: `lib/core/state/app_session_controller.dart`
- Modify: `lib/features/account/screens/profile_detail_screen.dart`
- Modify: `lib/features/account/widgets/edit_profile_sheet.dart`
- Modify: `lib/features/account/screens/security_screen.dart`
- Modify: `lib/features/account/controllers/account_hub_controller.dart`
- Modify: `lib/features/account/screens/maintenance_detail_screen.dart`
- Modify: `lib/features/account/screens/loyalty_wallet_screen.dart`
- Modify: `lib/features/account/screens/service_logbook_screen.dart`
- Modify: `lib/features/account/screens/favorites_screen.dart`
- Modify: `lib/features/account/screens/recommendations_screen.dart`
- Modify: `lib/features/account/screens/support_hub_screen.dart`
- Modify: `lib/features/account/screens/faq_screen.dart`
- Modify: `lib/features/account/screens/how_it_works_screen.dart`
- Modify: `lib/features/account/screens/contact_us_screen.dart`
- Test: `test/features/account/account_chat_support_parity_test.dart`

- [ ] **Step 1:** Chat parity: add visual thumbnail preview inside `ChatContextCard`, add Phone / 3-dot Options / `Detail Order` buttons + dismissible safety notice in `ChatRoomScreen` header, and render visual preview frames in `_openLightbox`.
- [ ] **Step 2:** Profile & Security parity: add `avatarLabel` + avatar picker/remover, e-KTP preview modal/card, Account ID + quick-links (`Logbook Servis`, `Garansi Aktif`) in `ProfileDetailScreen`, calendar `showDatePicker` in `EditProfileSheet`, and **Google SSO link/unlink** card + revoke confirmation dialog in `SecurityScreen`.
- [ ] **Step 3:** Ecosystem polish: `Maintenance` (`assetId` + `snoozeUntil` + WA/Email reminder), `Loyalty` (`domainRestriction`, `Rp` value equivalent, `Tukarkan Poin` modal), `Logbook` (`EmptyStateView` + `rebookOrderId`), `Favorites` (`defaultMode`, `technicianName`, `lastBookedDate`, remove toast, empty CTA), `Recommendations` (`category` badge, 👍/👎 toast, `source=ai-advisor`).
- [ ] **Step 4:** Support, FAQ, How-It-Works & Contact parity: add 3 Support channels (`/chat`, `/complaints/disp-901`, Call Center dialog); FAQ Reset button, tags & CTA banner; How-It-Works 3 feature bullets + CTA -> `/services`; Contact `phone` field, file attachment selector, 2 extra categories, clickable Live Chat/WhatsApp/Tel/Email cards, SLA & Office Hours cards.
- [ ] **Step 5:** Run `flutter analyze` & tests, commit.

---

### Task 8: Full Customer E2E Regression & Mandatory Web-vs-Mobile Parity Audit Gate

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md`
- Create: `.superpowers/sdd/2026-12-06-phase7-customer-parity-remediation/final-parity-audit.md`

- [ ] **Step 1:** Expand `test/widget_test.dart` with end-to-end Customer Parity journeys covering all previously orphaned routes (`/returns/new`, `/returns/:id`, `/complaints/:id`, `/reviews/:id`, `/auth/reset-password`, `/registration`), 6-field drop-off & tracking return shipping, 3-step refund + S-Pay sync, multi-item reviews, address edit pre-fill (`RT/RW`, `Kode Pos`), and Booking Wizard explicit consent.
- [ ] **Step 2:** Run full `flutter analyze`, full `flutter test`, hardcoded token scan outside `lib/core/theme/`, `>= 1000` line scan across `lib/`, and verify `lib/main.dart` & `servio_web_13/` remain untouched.
- [ ] **Step 3:** Run an explicit final verification audit across ALL 4 Customer domains (`servio_web_13/src` vs `servio_mobile/lib`) recording proof that every frontend feature & flow gap from Priorities 1–5 is now `[x]` implemented, save `final-parity-audit.md`, update roadmap & SDD ledger, and commit.
