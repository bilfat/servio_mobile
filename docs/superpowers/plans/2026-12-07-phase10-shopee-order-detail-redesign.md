# Phase 10 Implementation Plan — Customer Shopee-Style Order Detail (`05B` Jasa & `05A` Barang)

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign Customer **Order Jasa (`05B`)** and **Order Barang (`05A`)** detail screens in `servio_mobile` to a **Shopee-inspired vertical layout** while preserving **100% feature and data parity with `servio_web_13`**, featuring a unified top **Active Timeline (`>`) + Divider + Customer Address** card, right-aligned payment prices, and status-driven **Sticky Bottom Action Bars**.

**Architecture:** Extract reusable Shopee-style section cards (`OrderTimelineAddressCard`, flush-right price rows, sticky bottom bars via `FocusedPageScaffold.bottomBar`) using existing `ServioColorTokens`, `ServioDomainPalette`, `GlassContainer`, `ServioButton`, and `ServioPhotoPreviewArt` with zero hardcoded design tokens (`TOK_COUNT=0`), files `< 1000` lines (`BIG_COUNT=0`), zero network plugins (`NET_COUNT=0`), and zero one-sided left accent bars (`BORDER_LEFT=0`).

**Tech Stack:** Flutter + Dart (100% Frontend-Only, local mock controllers).

---

### Task 1: Shopee-Style Order Jasa (`05B`) Detail Layout & Sticky Bottom Bar
**Files:**
- Create: `lib/shared/widgets/shopee_order_detail_cards.dart` (reusable `OrderTimelineAddressCard` joining active status/timeline `>` trigger + thin `Divider` + customer address/schedule block; shared `ShopeePriceRow` enforcing label left + right-aligned tabular price `TextAlign.end`; shared `StickyBottomActionBar`)
- Create: `lib/features/service_orders/widgets/service_selected_detail_card.dart` (replaces vertical dump in `OrderOverviewCard` on detail screen with Shopee-style Layanan card: thumbnail, kategori & mode layanan, provider, garansi, brand, keluhan + symptoms + visual photo thumbnails + `Ringkasan A–I` trigger)
- Create: `lib/features/service_orders/widgets/service_order_sticky_bar.dart` (status-aware 1–2 action sticky CTA bar)
- Modify: `lib/features/service_orders/widgets/payment_breakdown_card.dart` (split `Riwayat Biaya Survei` vs `Rincian Tagihan Pengerjaan`, order/invoice ref, flush-right prices via `ShopeePriceRow`)
- Modify: `lib/features/service_orders/widgets/service_order_info_cards.dart` (`AssignedWorkerCard` adds `Terkonfirmasi` / `Mitra Terverifikasi Servio` & concise phone display cleanly)
- Modify: `lib/features/service_orders/screens/service_order_detail_screen.dart` (reordered to: Header AppBar + `GARANSI` tag -> Card 1 `[Active Timeline (>) | Alert Khusus | --- | Alamat + Jadwal]` -> Card 2 `AssignedWorkerCard` -> Card 3 `ServiceSelectedDetailCard` -> Card 4 `DiagnosisSummaryCard` -> Card 5 `WorkProofCard` -> Card 6 `PaymentBreakdownCard` -> Sticky Bottom Bar; tapping `>` opens BottomSheet containing full 14-stage `ServiceStageBanner` + 8-step `ServiceTimelineCard` + `Riwayat Lengkap` trigger).

- [ ] Step 1.1: Implement `lib/shared/widgets/shopee_order_detail_cards.dart` with `OrderTimelineAddressCard`, `ShopeePriceRow`, and `StickyBottomActionBar`.
- [ ] Step 1.2: Implement `ServiceSelectedDetailCard`, `ServiceOrderStickyBar`, and upgrade `PaymentBreakdownCard` & `AssignedWorkerCard` (WCAG Dark Mode safe, flush-right prices, `< 400` lines each).
- [ ] Step 1.3: Wire `ServiceOrderDetailScreen` with `OrderTimelineAddressCard`, full timeline BottomSheet on `>`, card ordering (1–6), and `FocusedPageScaffold.bottomBar`.
- [ ] Step 1.4: Verify `flutter analyze`, targeted `service_orders` tests (after aligning expectations or adding helper tests), commit cleanly.

---

### Task 2: Shopee-Style Order Barang (`05A`) Detail Layout & Sticky Bottom Bar
**Files:**
- Create: `lib/features/product_orders/widgets/product_order_sticky_bar.dart` (status-aware sticky CTA bar for `unpaid/confirmed/processing/packed/delivering/delivered/completed/cancelled`)
- Modify: `lib/features/product_orders/widgets/product_order_info_sections.dart`:
  - Upgrade `ProductOrderItemsCard` with `Toko Terverifikasi` badge, `Chat Toko` pill, `#OrderNumber` + Copy button, product thumbnail (`ServioPhotoPreviewArt`), `Varian` + `SKU` badges, `qty × price` & flush-right subtotal.
  - Upgrade `ProductOrderFeeBreakdownCard` with distance `(~X km)` in Ongkos Kirim, checkout group + ordered timestamp, and flush-right `ShopeePriceRow` lines.
  - Add reusable `ProductOrderAddressSectionBody` (address label badge `Rumah`, recipient + phone, structured address + amber landmark notes box) usable inside Card 1 below the hairline divider.
- Modify: `lib/features/product_orders/widgets/product_order_actions_section.dart` (re-scope to compact `Aktivitas & Purnajual` card for secondary actions when relevant: Active Retur/Mediation status, `Lihat Struk Digital`, `Ajukan Klaim Garansi / Pusat Garansi`, `Ajukan Retur Barang`, `Ulasan Tersimpan`).
- Modify: `lib/features/product_orders/screens/product_order_detail_screen.dart` (reordered to: AppBar -> Card 1 `[Active Timeline (>) + Countdown/Resi/Kurir/POD-4/Refund | --- | Alamat Pengiriman]` -> Card 2 `ProductOrderItemsCard` -> Card 3 `ProductOrderFeeBreakdownCard` -> Card 4 secondary After-Sales card when applicable -> Sticky Bottom Bar; tapping `>` opens BottomSheet containing full `ProductOrderStatusStepper` + `ShipmentManifestTimeline` + `/tracking/shipment/:id` shortcut).

- [ ] Step 2.1: Implement `ProductOrderStickyBar`, upgrade `ProductOrderItemsCard` & `ProductOrderFeeBreakdownCard` with flush-right pricing and SKU/verified shop details.
- [ ] Step 2.2: Re-architect `ProductOrderDetailScreen` using shared `OrderTimelineAddressCard` (`>` opens full 05A Stepper + Manifest BottomSheet), contextual Kurir/POD-4/Refund blocks, secondary After-Sales card, & `FocusedPageScaffold.bottomBar`.
- [ ] Step 2.3: Verify `flutter analyze` and run `product_orders` + `after_sales` tests, commit cleanly.

---

### Task 3: Test Alignment, Dark Mode / Accessibility Coverage & Phase 10 E2E Regression
**Files:**
- Modify: `test/features/service_orders/service_order_detail_test.dart`
- Modify: `test/features/service_orders/service_order_modals_test.dart`
- Modify: `test/features/service_orders/tracking_orders_parity_test.dart`
- Modify: `test/features/product_orders/product_order_detail_and_tracking_test.dart`
- Modify: `test/features/after_sales/customer_after_sales_sync_test.dart`
- Modify: `test/widget_test.dart` (align any detail-screen assertions in Phase 3/4/5/7 E2E + add Phase 10 Shopee Order Detail E2E check)
- Create: `test/features/service_orders/phase10_shopee_order_detail_test.dart` (verifies exact Shopee section vertical order `[Timeline+Address > Worker > Layanan > Payment]`, `[Timeline+Address > Barang > Payment]` using `getTopLeft().dy`, hairline divider pairing, `>` opening full timeline modal, flush-right `ShopeePriceRow` alignment via `getRect().right`, sticky `bottomBar` presence without scrolling, `360px + 1.3x` Light & Dark Mode zero overflow & WCAG contrast).

- [ ] Step 3.1: Align existing `service_orders`, `product_orders`, `after_sales`, and `widget_test.dart` tests to trigger `>` Full Timeline modal or sticky CTA buttons without weakening any assertions.
- [ ] Step 3.2: Add comprehensive `phase10_shopee_order_detail_test.dart` layout, alignment, sticky bar, modal timeline, and `360px + 1.3x` Light/Dark tests.
- [ ] Step 3.3: Run full `flutter analyze` and `flutter test --reporter expanded`, commit cleanly.

---

### Task 4: Whole-Branch Final Verification & Audit Report
- [ ] Step 4.1: Update `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md` with Phase 10 completion.
- [ ] Step 4.2: Run `flutter analyze`, full `flutter test --reporter expanded`, hygiene scans (`TOK_COUNT=0`, `BIG_COUNT=0`, `NET_COUNT=0`, `BORDER_LEFT=0`), and scope check (`Worker` & `servio_web_13` untouched).
- [ ] Step 4.3: Final whole-branch review and write `.superpowers/sdd/2026-12-07-phase10-shopee-order-detail-redesign/final-audit.md`.

