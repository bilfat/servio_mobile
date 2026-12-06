# Phase 6 Worker Portal (`WORK-01`–`WORK-06`) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the complete `WORKER_TECHNICIAN` mobile experience (`WORK-01` through `WORK-06`): Top Header + online readiness toggle, 3-tab Operational/Schedule/K3 Dashboard, 6-tab `05B` Jobs Hub + Warranty Rework `Rp 0`, full 13-stage Job Execution Detail (`/worker/jobs/:jobId`) + Diagnosis/Consent/Finish/Issue sheets + `/materials` & `/proof` sub-pages, Worker Chat (`WORK-04`), Shopee-style Worker Profile Hub + GPS Telemetry + 4-tab SOP Guide (`/worker/guide`), and Worker Notifications (`/worker/notifications`).

**Architecture:** Reuses canonical `05B` `ServiceOrderModel` & `ServiceOrderSubStatus` models, `ChatController`/`ChatInboxScreen`/`ChatRoomScreen`, `ServioButton.workerHighContrast`, `GlassContainer`, and `WorkerShellScaffold`. Worker operational state lives cleanly in `WorkerPortalController` + pure transition helpers `WorkerOrderTransitions`, keeping Customer `ServiceOrderController` tests untouched while providing identical 27-state `05B` fidelity plus Warranty Rework and Legacy `/materials` & `/proof` support.

**Tech Stack:** Flutter 3.38.x, Material 3, Phosphor Icons, `ChangeNotifier` controllers, local deterministic mock data, `flutter_test`.

**Spec:** [docs/PRD_FRONTEND.md](../../PRD_FRONTEND.md) (Bagian 4 `WORK-01`–`WORK-06`) · [docs/worker/02](../../worker/02-DASHBOARD-PROFIL-PANDUAN-DAN-CHAT-WORKER.md) · [docs/worker/03](../../worker/03-MANAJEMEN-PEKERJAAN-DAN-GARANSI-REWORK.md) · [docs/worker/04](../../worker/04-DETAIL-PEKERJAAN-EKSEKUSI-05B-DAN-LEGACY.md)

## Global Constraints

- **100% Frontend-Only:** Zero HTTP calls, zero DB drivers, zero real OS camera/GPS/platform channels.
- **Single Theme Source (`lib/core/theme/`):** Zero `Color(0x...)`, non-transparent `Colors.*`, raw `fontSize:`, or `BorderRadius.` outside `lib/core/theme/`.
- **High-Contrast Outdoor Worker CTA:** Primary Worker actions use `ServioButton.workerHighContrast` (solid fill, 48dp+ tap targets).
- **Modular Files:** Keep every source file `< 400` lines target and strictly `< 1000` lines hard cap.
- **Workspace Integrity:** Work ONLY inside `servio_mobile/`. Never touch `servio_web_13/` or `lib/main.dart`.

## Review Focus

1. **Scheduled vs Finish Validation:** `finishExecution` MUST require `beforePhotos.isNotEmpty && afterPhotos.isNotEmpty && workSummary.trim().isNotEmpty && testResults.trim().isNotEmpty`; future `TERJADWAL` jobs cannot start OTW prematurely.
2. **Customer-Own Sparepart & Earnings Isolation:** `SparepartSource.customerOwn` MUST lock effective line price to `Rp 0`, and Worker Job Summary (`Ringkasan Pekerjaan Teknisi`) MUST show gross labor + approved parts total without exposing platform commission deductions.
3. **Reject & Issue Form Guards:** Assignment rejection requires one of 5 preset reasons; payment/field issue reporting requires issue category and description `>= 5` chars.
4. **Strict Role Guards:** Guest/Customer navigating to `/worker/dashboard`, `/worker/jobs/:id`, `/worker/guide`, `/worker/notifications`, `/materials`, or `/proof` redirects to `/auth/login` (Guest) or `/` (Customer).
5. **Bottom Bar Visibility & Mobile Layout Safety:** Focused Worker routes (`/worker/jobs/:id`, `/materials`, `/proof`, `/worker/guide`, `/worker/notifications`) return `RouteNames.showsBottomBar == false`; all screens render cleanly at `360px` width + `1.3x` `TextScaler` in Dark Mode.

---

### Task 1: Core Routes, Worker Models (`05B` Worker, Rework, K3, SOP Guide, Materials/Proof, Notif) & Mock Repositories

**Files:**
- Modify: `lib/core/router/route_names.dart`
- Modify: `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md`
- Create: `lib/features/worker_portal/models/worker_portal_enums.dart`
- Create: `lib/features/worker_portal/models/worker_portal_models.dart`
- Create: `lib/data/mock/mock_worker_sop_guide.dart`
- Create: `lib/data/mock/mock_worker_portal.dart`
- Test: `test/features/worker_portal/worker_portal_models_routes_test.dart`

**Interfaces:**
- Produces: `RouteNames.workerNotifications`, `RouteNames.workerJobMaterials(String jobId)`, `RouteNames.workerJobProof(String jobId)`, enums (`WorkerDashboardTab`, `WorkerScheduleFilter`, `WorkerJobTab`, `WorkerReworkStatus`, `WorkerNotificationCategory`, `WorkerGuideTab`, `WorkerMaterialStatus`), models (`WorkerWarrantyReworkModel`, `WorkerK3ChecklistItem`, `WorkerNotificationItem`, `WorkerSopStepModel`, `WorkerCompetencyNode`, `WorkerGpsTelemetryState`, `WorkerMaterialUsageItem`, `WorkerProofReadings`), and `MockWorkerPortal` / `MockWorkerSopGuide` factories.

- [ ] **Step 1:** Write failing unit test `test/features/worker_portal/worker_portal_models_routes_test.dart` verifying new route paths, `showsBottomBar` hiding focused Worker routes while preserving Worker shell routes, `RouteGuards` protecting `/worker/notifications`, `/worker/guide`, `/worker/jobs/ord-w01/materials`, `/worker/jobs/ord-w01/proof`, plus mock seed completeness (`8` SOP steps, `6` K3 items, rework jobs, legacy jobs, notifications).
- [ ] **Step 2:** Implement `RouteNames` additions, enums, models, `MockWorkerSopGuide`, and `MockWorkerPortal`.
- [ ] **Step 3:** Run `flutter analyze` and `flutter test test/features/worker_portal/worker_portal_models_routes_test.dart`, verify green, commit `feat(phase6-task1): add Worker routes, domain models, SOP guide & mock data`.

---

### Task 2: Worker Controllers (`WorkerOrderTransitions`, `WorkerPortalController`, `WorkerNotificationController`) & Worker Chat Support

**Files:**
- Modify: `lib/features/chat/controllers/chat_controller.dart`
- Create: `lib/features/worker_portal/controllers/worker_order_transitions.dart`
- Create: `lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Create: `lib/features/worker_portal/controllers/worker_notification_controller.dart`
- Test: `test/features/worker_portal/worker_portal_controller_test.dart`

**Interfaces:**
- Consumes: Task 1 models & `ServiceOrderModel`/`ServiceOrderSubStatus`, `ChatConversationModel`.
- Produces: `ChatController.forWorker()`, `WorkerOrderTransitions` pure helpers, `WorkerPortalController` (`toggleReadiness`, `toggleAvailability`, `toggleK3Item`, `acceptAssignment`, `rejectAssignment`, `startTrip`, `arriveAtLocation`, `submitDiagnosis`, `recordInPersonConsent`, `startExecution`, `finishExecution`, `closeVisit`, `reportPaymentIssue`, `advanceRework`, `completeRework`, `toggleGpsTracking`, `updateAvatar`, `removeAvatar`, `addMaterialItem`, `toggleMaterialStatus`, `removeMaterialItem`, `submitProofReadings`, `resetForLogout`), `WorkerNotificationController` (`markAsRead`, `markAllRead`, `filteredBy`, `resetForLogout`).

- [ ] **Step 1:** Write failing unit tests covering all `05B` Worker transitions (`assignedPending` -> `workerAccepted` -> `workerOtw` -> `workerArrived` -> `diagnosing` -> `waitingCustomerConsent` -> `priceApproved` -> `executing` -> `workFinished` -> `waitingWorkerCloseVisit` -> `visitClosed`), validation guards (missing before/after photos, empty reject reason, `< 5` char issue report, `customerOwn` Rp 0 price), rework 4-step workflow, K3 toggles, GPS toggle, notifications read state, and `ChatController.forWorker()`.
- [ ] **Step 2:** Implement transitions & controllers.
- [ ] **Step 3:** Run `flutter analyze` & controller tests, verify green, commit `feat(phase6-task2): implement Worker portal & notification controllers and Worker chat support`.

---

### Task 3: `WORK-01` & `WORK-06`: Worker Dashboard 3-Tab (`Operasional`, `Jadwal`, `Performa & SOP K3`) & Worker Notifications Screen

**Files:**
- Create: `lib/features/worker_portal/screens/worker_dashboard_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_kpi_grid.dart`
- Create: `lib/features/worker_portal/widgets/worker_active_job_hero.dart`
- Create: `lib/features/worker_portal/widgets/worker_schedule_tab.dart`
- Create: `lib/features/worker_portal/widgets/worker_k3_checklist_tab.dart`
- Create: `lib/features/worker_portal/screens/worker_notifications_screen.dart`
- Test: `test/features/worker_portal/worker_dashboard_notifications_test.dart`

**Interfaces:**
- Consumes: `WorkerPortalController`, `WorkerNotificationController`, `RouteNames.workerJobDetail`, `RouteNames.workerGuide`.
- Produces: `WorkerDashboardScreen` and `WorkerNotificationsScreen`.

- [ ] **Step 1:** Write failing widget tests checking 3 dashboard tabs (`Operasional`, `Jadwal`, `Performa & SOP K3`), 4 KPI cards, contextual high-contrast Hero button advancing `ASSIGNED -> ACCEPTED -> OTW -> ARRIVED`, search & 5 filter pills in Jadwal, 6-item K3 interactive checklist + 14-stage grid + SOP Guide link, Worker Notifications filter pills & mark-all-read, plus `360px + 1.3x` Dark Mode overflow test.
- [ ] **Step 2:** Build modular dashboard widgets and notifications screen using theme tokens only.
- [ ] **Step 3:** Run `flutter analyze` & widget tests, verify zero hardcoded tokens, commit `feat(phase6-task3): implement WORK-01 Dashboard 3-Tab and WORK-06 Notifications screen`.

---

### Task 4: `WORK-02`: Worker Jobs Hub 6-Tab (`Tugas Masuk` .. `Riwayat`), Warranty Rework Cards & Modals

**Files:**
- Create: `lib/features/worker_portal/screens/worker_jobs_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_warranty_rework_card.dart`
- Create: `lib/features/worker_portal/widgets/worker_service_order_card.dart`
- Create: `lib/features/worker_portal/widgets/reject_assignment_sheet.dart`
- Create: `lib/features/worker_portal/widgets/complete_warranty_rework_sheet.dart`
- Create: `lib/features/worker_portal/widgets/warranty_claim_detail_sheet.dart`
- Test: `test/features/worker_portal/worker_jobs_screen_test.dart`

**Interfaces:**
- Consumes: `WorkerPortalController`, `ChatController`.
- Produces: `WorkerJobsScreen`, `RejectAssignmentSheet`, `CompleteWarrantyReworkSheet`, `WarrantyClaimDetailSheet`.

- [ ] **Step 1:** Write failing widget tests covering 4 operational metrics, live search (order#, claim#, customer, city), 6 operational status tabs (`Tugas Masuk`, `Hari Ini`, `Terjadwal`, `Berlangsung`, `Selesai`, `Riwayat`), rejecting an assignment with 5 radio presets, advancing & completing a `Rp 0` Warranty Rework case with photo preset + mandatory completion note, opening Claim Detail Lightbox, and `360px + 1.3x` Dark Mode test.
- [ ] **Step 2:** Implement `WorkerJobsScreen` and sub-widgets cleanly (`< 350L` each, local `StatefulWidget` modal disposal).
- [ ] **Step 3:** Run `flutter analyze` & tests, verify zero hardcoded tokens, commit `feat(phase6-task4): implement WORK-02 Worker Jobs 6-Tab Hub, Rework Cards & Modals`.

---

### Task 5: `WORK-03` Detail & Execution: `/worker/jobs/:jobId`, 14-Stage Banner, 13-Branch Hero Panel & 4 Execution Sheets

**Files:**
- Create: `lib/features/worker_portal/screens/worker_job_detail_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_status_hero_panel.dart`
- Create: `lib/features/worker_portal/widgets/worker_diagnosis_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_in_person_consent_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_finish_work_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_report_issue_sheet.dart`
- Test: `test/features/worker_portal/worker_job_detail_test.dart`

**Interfaces:**
- Consumes: `WorkerPortalController`, `ChatController`, `ServiceStageBanner`.
- Produces: `WorkerJobDetailScreen` supporting `05B` orders (all 13 Worker hero branches), Legacy `SRV-`/`SC-`/`WRK-` IDs (with direct links to `/materials` & `/proof`), and empty/missing state.

- [ ] **Step 1:** Write failing widget tests covering all 13 status hero branches, `WorkerDiagnosisSheet` (`IN_PERSON` vs `REMOTE`, dynamic `workItems[]` + `spareparts[]` with `CUSTOMER -> Rp 0` lock), `WorkerInPersonConsentSheet`, `WorkerFinishWorkSheet` (`>= 1` Before & `>= 1` After photo validation + mandatory summary & testResults), `WorkerReportIssueSheet`, `Ringkasan Pekerjaan Teknisi` hiding platform commission, plus `360px + 1.3x` Dark Mode test.
- [ ] **Step 2:** Implement detail screen, hero panel, and 4 sheets cleanly.
- [ ] **Step 3:** Run `flutter analyze` & tests, verify zero hardcoded tokens, commit `feat(phase6-task5): implement WORK-03 Job Detail, 13-Branch Hero & Execution Modals`.

---

### Task 6: `WORK-03` Sub-Pages (`/materials`, `/proof`) & `WORK-05` Worker Profile Hub & SOP Guide (`/worker/guide`)

**Files:**
- Create: `lib/features/worker_portal/screens/worker_materials_screen.dart`
- Create: `lib/features/worker_portal/screens/worker_proof_readings_screen.dart`
- Create: `lib/features/worker_portal/screens/worker_profile_hub_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_competency_tree_card.dart`
- Create: `lib/features/worker_portal/widgets/worker_gps_telemetry_card.dart`
- Create: `lib/features/worker_portal/screens/worker_guide_screen.dart`
- Create: `lib/features/worker_portal/widgets/sop_step_accordion_card.dart`
- Test: `test/features/worker_portal/worker_profile_guide_subpages_test.dart`

**Interfaces:**
- Consumes: `WorkerPortalController`, `AppSessionController`, `ThemeController`.
- Produces: `WorkerMaterialsScreen`, `WorkerProofReadingsScreen`, `WorkerProfileHubScreen`, `WorkerGuideScreen`.

- [ ] **Step 1:** Write failing widget tests verifying `/materials` (7 sparepart station tabs, `USED`/`RETURNED_TO_SHOP` toggle, add material modal validation), `/proof` (Before/After photos, numeric test readings validation `technicianNotes >= 10` chars + `confirmedAllChecks` + digital signature tap box), `WorkerProfileHubScreen` (avatar picker/remove, availability toggle, 4 metric cards, competency hierarchy tree, GPS telemetry toggle, quick menu, `ThemeSwitcherTile`, logout), `WorkerGuideScreen` (8-node workflow diagram, 4 tabs: `8 Langkah SOP` search + `Buka Semua`/`Tutup Semua`, `Batasan Wewenang` 10 vs 10, `Biaya & Sparepart`, `Garansi & Uang Aman`), and `360px + 1.3x` Dark Mode test.
- [ ] **Step 2:** Implement all sub-pages, profile hub, and guide screens.
- [ ] **Step 3:** Run `flutter analyze` & tests, verify zero hardcoded tokens, commit `feat(phase6-task6): implement WORK-03 Materials/Proof sub-pages & WORK-05 Profile Hub + SOP Guide`.

---

### Task 7: `WORK-04` Wiring, `WorkerPhase1ShellScreen` & `ServioApp` Integration + Phase 6 E2E Tests

**Files:**
- Modify: `lib/features/chat/screens/chat_room_screen.dart`
- Modify: `lib/features/worker_dashboard/screens/worker_phase1_shell_screen.dart`
- Modify: `lib/app.dart`
- Modify: `test/features/auth/phase1_shells_test.dart`
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: Tasks 1–6 screens & controllers.
- Produces: Complete end-to-end wired `WorkerPhase1ShellScreen` (all 4 live tabs: `Dashboard`, `Pekerjaan` + dynamic badge, `Chat` + unread badge, `Profil`), Worker notification route `/worker/notifications`, Worker guide `/worker/guide`, Worker job detail/materials/proof focused routes with bottom bar hidden, and clean `resetForLogout()`.

- [ ] **Step 1:** Add `test/widget_test.dart` Phase 6 tests: Worker/Customer/Guest guard matrix for `/worker/*` routes AND full end-to-end Worker flow (`Login Worker` -> `Dashboard` Hero accept/OTW -> `Pekerjaan` 6-tab & Rework -> `Job Detail` Diagnosis/Consent/Finish + `/materials` + `/proof` -> `Chat` Worker inbox/room context card to Job Detail -> `Notif` Worker -> `Profil` + GPS + `Guide` -> `Logout`).
- [ ] **Step 2:** Wire `ChatRoomScreen` worker deep link, `WorkerPhase1ShellScreen`, and `ServioApp`; keep `phase1_shells_test.dart` green.
- [ ] **Step 3:** Run FULL verification gate (`flutter analyze`, full `flutter test`, hardcoded token scan outside `lib/core/theme/`, `>= 1000` line scan across `lib/`, `servio_web_13/` untouched check), commit `feat(phase6-task7): wire full Worker Portal WORK-01-06 into ServioApp and verify E2E`, and complete roadmap.

