# Phase 13 Implementation Plan — Worker Portal Web Parity, Sidebar Drawer & Stage Sticky Actions

> **Execution:** Native (`superpowers:executing-plans`) with TDD, task-by-task commits, and final `flutter analyze` + full `flutter test` + whole-branch `pro` review.

**Goal:** Align `servio_mobile` Worker Portal 100% with `servio_web_13` (`RoleSidebar` + `Navbar` + `ServiceOrderCard` + `CurrentOrderStatusPanel` + Warranty Rework), replacing the bottom bar and stacked double headers with a clean 1-row Topbar + 3-line Hamburger Sidebar Drawer (`5` canonical sections/routes), fixing state-machine/tab classification bugs, removing dev simulation/jargon (`OTW`, `REWORK`, `LEGACY WORKSPACE`, `Simulasi`), unifying completion proof + readings, and locking per-stage sticky footer CTAs on `WorkerJobDetailScreen`.

## Global Constraints
- **100% Frontend-Only**: ZERO real network calls (`http`, `dio`, `HttpClient`, `WebSocket`); `NET_COUNT=0`.
- **Design Tokens**: Strictly use `context.servioColors`, `context.servioText`, `AppSpacing`, `AppRadius`, `ServioColorTokens`, `ServioDomainPalette`; ZERO hardcoded `Color(0x...)` or `Colors.*` (except `Colors.transparent` where semantically required).
- **No Left Accent Borders**: `BORDER_LEFT=0` across all created/edited files (`Border(left: ...)` strictly banned).
- **File Size Hygiene**: Every `lib/` `.dart` file `< 1000` lines (`BIG_COUNT=0`).
- **Accessibility & Overflow**: Zero `RenderFlex` overflows on `360x780` / `360x800` at `1.3x` `TextScaler` in Light & Dark modes; all interactive tap targets `>= 48dp`.
- **Scope Boundary**: Worker Portal + shared Worker shell widgets (`servio_mobile/lib/shared/layouts/worker_shell_scaffold.dart`, `lib/shared/widgets/worker_top_header.dart`, `lib/features/worker_*`, `lib/core/router/route_names.dart`, `lib/app.dart`, `lib/data/mock/mock_worker_portal.dart`) ONLY; do NOT modify Customer screens or `servio_web_13`.

## Review Focus
1. **Drawer Navigation vs Sub-Pages Stack**: Tapping any of the 5 Sidebar Drawer destinations (`Dashboard`, `Pekerjaan Saya`, `Chat Pelanggan`, `Bantuan & SOP`, `Profil & Portofolio`) closes the Drawer and switches shell index cleanly without pushing nested bottom bars/shells or losing Worker readiness state; `Keluar Akun` triggers session logout & route reset.
2. **State Machine & Tab Parity**: Orders in `workFinished`, `executionPending`, `paymentOverdue`, and `waitingWorkerCloseVisit` remain in `Berlangsung` (`ongoing`) until visit closure (`visitClosed` / `awaitingCustomerConfirmation` / `completed`), `rescheduleProposed` is scheduled without showing a broken `'Mulai Perjalanan'` button, and `materialsForJob(jobId)` isolates materials per exact `jobId`.
3. **Exact Stage Sticky Footer & Single Source of Truth**: Every `ServiceOrderSubStatus` renders exact Web-aligned sticky CTA(s) in `WorkerJobDetailScreen`, with `'Chat Pelanggan'` / `'Laporkan Kendala'` deduplicated, `LEGACY WORKSPACE` clutter removed, and `WorkerFinishWorkSheet` saving both proof and optional readings atomically.
4. **Warranty Rework Notifications & Cards**: Tapping a warranty rework notification (`wnot-03`) or card opens the exact warranty rework detail (`rework-01` -> `WarrantyClaimDetailSheet` / detail route) instead of an unrelated regular order, using plain-Indonesian labels (`Perbaikan Garansi (Rp 0)`, `Berangkat ke Lokasi`).
5. **Single Readiness Toggle & Zero Dev Leak**: `isOnline` & `isAvailable` stay synchronized across Topbar, Sidebar Header, Dashboard, and Profile; all dev simulation chips/buttons (`Simulasi Setuju`, `Simulasi Tolak`, 4 GPS permission chips) and internal codes (`OTW`, `REWORK`, `PAID`, `SLA 30M`, `SLA 72 JAM`, `D1–D14`) are removed from customer/worker UI.

---

### Task 1: State Machine, Tab Classification, Bug Fixes & Plain-Indonesian Copy Cleanup (TDD)
**Files:**
- Modify: `lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Modify: `lib/features/worker_portal/controllers/worker_order_transitions.dart`
- Modify: `lib/features/worker_portal/models/worker_portal_enums.dart`
- Modify: `lib/features/service_orders/models/service_order_enums.dart` (check/keep Customer tests intact!)
- Modify: `lib/data/mock/mock_worker_portal.dart`
- Modify: `lib/features/worker_portal/widgets/worker_sparepart_station_tabs.dart`
- Tests: `test/features/worker_portal/worker_jobs_models_transitions_test.dart`, `test/features/worker_portal/worker_notifications_parity_test.dart`

**Requirements:**
1. Move `workFinished`, `executionPending`, `paymentOverdue`, `waitingWorkerCloseVisit`, `diagnosisPending`, and `unassigned` into `WorkerJobTab.ongoing`, and `rescheduleProposed` into `WorkerJobTab.scheduled` (`_resolveTab`).
2. Fix `materialsForJob(String jobId)`: return `_materials.where((m) => m.jobId == jobId)` (remove buggy `|| jobId.startsWith('ord-w')`).
3. Sync `toggleReadiness()` and `updateAvailability(bool)`: updating either keeps `_isOnline == _isAvailable`.
4. Update `WorkerOrderTransitions.startTrip`: check return non-null cleanly; ensure `WorkerPortalController` also fixes notification `wnot-03` (`targetJobId: 'rework-01'`) and exposes `findReworkById(String id)`.
5. Remove dev simulation buttons (`Simulasi Setuju`, `Simulasi Tolak`) from `worker_sparepart_station_tabs.dart` and clean enum/copy jargon (`PERBAIKAN GARANSI (Rp 0)`, `Berangkat ke Lokasi`, `Menunggu Konfirmasi`, etc.) across `worker_portal_enums.dart` & `mock_worker_portal.dart`.

---

### Task 2: Clean 1-Row Topbar + Web-Parity Hamburger Sidebar Drawer Shell (No Bottom Bar) (TDD)
**Files:**
- Modify: `lib/shared/widgets/worker_top_header.dart`
- Modify: `lib/shared/layouts/worker_shell_scaffold.dart`
- Modify: `lib/features/worker_dashboard/screens/worker_phase1_shell_screen.dart`
- Modify: `lib/core/router/route_names.dart`
- Modify: `lib/app.dart`
- Tests: `test/core/router/app_router_test.dart`, `test/features/auth/phase1_shells_test.dart`, `test/features/discovery/home_navigation_spay_redesign_test.dart`, `test/shared/widgets/shared_widgets_test.dart`

**Requirements:**
1. `WorkerTopHeader`: single clean row with hamburger `IconButton` (`ValueKey('worker_sidebar_menu_btn')`, `PhosphorIconsBold.list`, `>= 48dp`), active `pageTitle`, compact readiness pill (`Siap Bertugas` / `Istirahat`, `>= 48dp`), and notification bell with count badge (`>= 48dp`). Remove duplicated `workerName`/`orgName`/`employeeId`/avatar from Topbar.
2. `WorkerShellScaffold`: remove `TelegramBottomBar` from Worker shell (`drawer` + `topHeader` + `body`); `ScaffoldState.openDrawer()` opens `_WorkerSidebarDrawer` with identity header (Avatar + `workerName` + `orgName · employeeId` + online toggle), 4 grouped sections with the 5 exact Website destinations (`Dashboard`, `Pekerjaan Saya` + badge, `Chat Pelanggan` + badge, `Bantuan & SOP`, `Profil & Portofolio`), and `Keluar Akun` footer button.
3. `WorkerPhase1ShellScreen`: 5 pages matching indices `0..4` (`Dashboard`, `Pekerjaan Saya`, `Chat Pelanggan`, `Bantuan & SOP` (`WorkerGuideScreen(showBackButton: false)`), `Profil & Portofolio`), updating `AppShell`/routes (`RouteNames.workerProfile` -> index `4`, `RouteNames.workerGuide` -> index `3` when opened cleanly).
4. `RouteNames.showsBottomBar`: returns `true` for `customerShellRoutes` only (`Worker` uses Sidebar Drawer). Keep `workerShellRoutes` for Worker Shell identification.

---

### Task 3: Simplified Dashboard, Profile (Unified Readiness, No GPS Dev Chips) & Clean Jobs Feed / Cards (TDD)
**Files:**
- Modify: `lib/features/worker_portal/screens/worker_dashboard_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_active_job_hero.dart`
- Modify: `lib/features/worker_portal/widgets/worker_k3_checklist_tab.dart`
- Modify: `lib/features/worker_portal/widgets/worker_schedule_tab.dart`
- Modify: `lib/features/worker_portal/screens/worker_profile_hub_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_gps_telemetry_card.dart`
- Modify: `lib/features/worker_portal/screens/worker_jobs_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_service_order_card.dart`
- Modify: `lib/features/worker_portal/widgets/worker_warranty_rework_card.dart`
- Modify: `lib/features/worker_portal/screens/worker_guide_screen.dart`
- Modify: `lib/features/worker_portal/screens/worker_notifications_screen.dart`
- Tests: `test/features/worker_portal/worker_activation_dashboard_parity_test.dart`, `test/features/worker_portal/worker_jobs_screen_test.dart`, `test/features/worker_portal/worker_order_card_reject_parity_test.dart`, `test/features/worker_portal/worker_warranty_rework_parity_test.dart`, `test/features/worker_portal/worker_profile_guide_subpages_test.dart`, `test/features/worker_portal/worker_chat_profile_guide_parity_test.dart`, `test/features/worker_portal/worker_notifications_parity_test.dart`

**Requirements:**
1. Remove `_WorkerJobsHeaderBar` double header from `WorkerJobsScreen` (keep subtle inline refresh button + metrics + search + 6 tabs); ensure >=48dp filter/tab pill heights across Jobs, Notifications, Schedule, and Guide.
2. Simplify `WorkerServiceOrderCard`: zero `Border(left: ...)`, remove redundant `'Teknisi Bertugas'` section, streamline header badges (`#order · Mode` + single `StatusBadge`), plain-Indonesian action labels (`'Mulai Perjalanan'`), 48dp Chat links + concise `'Lihat Detail'` + stage CTA.
3. Clean `WorkerWarrantyReworkCard`: plain Indonesian (`'Perbaikan Garansi (Rp 0)'`, `'Berangkat ke Lokasi'`, `'Mulai Perbaikan'`), tap card opens `WarrantyClaimDetailSheet`.
4. Simplify `WorkerDashboardScreen` & `WorkerProfileHubScreen`: unify readiness (remove separate conflicting `'Belum Check-In'` & remove 4 GPS permission dev simulation chips from `WorkerGpsTelemetryCard`), remove `'D1-D14'` jargon in `WorkerK3ChecklistTab`, direct `'Buka Detail'` / stage action from `WorkerActiveJobHero`.
5. Update `WorkerGuideScreen` (`showBackButton` param so it works cleanly inside Drawer shell OR standalone route).

---

### Task 4: `WorkerJobDetailScreen` Web-Parity Layout, Sticky Stage Footer & Unified Finish Sheet (TDD)
**Files:**
- Modify: `lib/features/worker_portal/screens/worker_job_detail_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_status_hero_panel.dart`
- Modify: `lib/features/worker_portal/widgets/worker_finish_work_sheet.dart`
- Modify: `lib/features/worker_portal/widgets/worker_photo_gallery_field.dart`
- Modify: `lib/features/worker_portal/widgets/worker_job_detail_cards.dart`
- Modify: `lib/features/worker_portal/widgets/worker_job_execution_cards.dart`
- Modify: `lib/features/worker_portal/widgets/worker_order_summary_sheet.dart`
- Tests: `test/features/worker_portal/worker_job_detail_test.dart`, `test/features/worker_portal/worker_job_detail_legacy_parity_test.dart`, `test/features/worker_portal/worker_profile_guide_subpages_test.dart`

**Requirements:**
1. `WorkerJobDetailScreen`:
   - Fix `_handleDiagnosis` to re-read latest order after `beginDiagnosis(order.id)`.
   - Fix `startTrip` check (`if (updated != null)` before toast).
   - If `jobId` resolves to a `WorkerWarrantyReworkModel` (`rework-01`), render a dedicated clean Warranty Rework detail view (showing complaint, customer photos, instructions, schedule, completion report + sticky stage CTA) so notification deep links work accurately!
   - Remove duplicate body `'Chat Pelanggan'` / `'Laporkan Kendala'` / `'Stasiun Material'` / `'Alat Uji & TTD'` buttons and remove `LEGACY WORKSPACE` card wall; keep `'Kelola Sparepart & Material'` visible ONLY during active work (`diagnosing`..`executing`).
   - Move stage-specific action buttons into `FocusedPageScaffold.bottomBar` (`Sticky Footer`) matching every single Website stage (and fix `rescheduleProposed` to show disabled schedule status instead of `'Mulai Perjalanan'`).
2. `WorkerFinishWorkSheet`:
   - Embed optional/clean technical test fields (`Tegangan (V)`, `Arus (A)`, `Freon (PSI)`, `Suhu Output (°C)`) inside `WorkerFinishWorkSheet` and persist `WorkerProofReadings` cleanly via `WorkerPortalController` alongside `finishExecution(...)`, unifying completion + readings in 1 flow!
3. Touch Targets `>= 48dp` in `WorkerPhotoGalleryField` delete buttons and `WorkerOrderSummarySheet` filter pills.

---

### Task 5: End-to-End Test Updates (`widget_test.dart`) & Unused Code Removal
**Files:**
- Modify: `test/widget_test.dart` (Phase 6 & Phase 8 Worker E2E journeys for Sidebar Drawer navigation, new labels, and sticky stage actions)
- Modify/Clean: `lib/features/worker_dashboard/widgets/worker_phase1_dashboard_tab.dart` (remove unused Phase 1 dead widget if unreferenced)

---

### Task 6: Whole-Branch Verification & Final `pro` Review
- Run `flutter analyze --no-pub`, invariant scans (`BIG_COUNT=0`, `NET_COUNT=0`, `BORDER_LEFT=0`, Customer/Web untouched check), and full `flutter test`.
- Dispatch ONE fresh `pro` reviewer subagent on full Phase 13 diff (`d15c037..HEAD`).
- Resolve any findings, re-verify, clean `.superpowers/sdd/phase13`, and present final verified summary.
