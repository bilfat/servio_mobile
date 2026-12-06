# Phase 8 — Full Worker Role Parity Remediation Plan (`servio_web_13` -> `servio_mobile`)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Eliminate every UI, card-detail, form, navigation, state-sync, lifecycle transition, sparepart station (`D1–D11`), legacy workspace, chat, profile/GPS, SOP guide, and worker-activation parity gap between `servio_web_13` (`src/app/(business)/worker/*` + `src/app/(public)/auth/invitation` + `src/features/order-jasa/components/*` + `src/components/features/worker/*`) and `servio_mobile` (`lib/`), while keeping the app **100% Frontend-Only** (deterministic local state, `SharedPreferences` & mock data) and preserving modular file hygiene.

**Architecture:** Organizes remediation across 8 sequential tasks covering all 5 Worker audit areas cleanly: foundational Worker Order/Rework/Sparepart models & Jobs List shell first, then `05B` Order Card financial/assignment/cancellation details + 5 inline CTAs + non-cancelling Reject modal, Warranty Rework cards & detail/complete sheets, Job Detail timeline + 3 summary/history/follow-up modals + Legacy `SRV-*` Workspace, Diagnosis/Consent/Finish sheets + 7-Tab Sparepart Station (`/materials`) + Proof-to-Order sync (`/proof`), `/worker/activate` + `STAFF` invitation + Shell/Dashboard/Check-In/SOS, Worker Chat + Profil/GPS/Kompetensi + Buku Saku SOP 4-Tab, and a mandatory **Final Web-vs-Mobile Worker Parity Cross-Check Gate**.

**Tech Stack:** Flutter 3.38.x, Material 3, Phosphor Icons, `ChangeNotifier` controllers, `SharedPreferences` local persistence, `ServioPhotoPreviewArt` & `CustomPaint` visual previews, `flutter_test`.

**Spec:** Full Role Worker Parity Audit comparing `d:/website latihan/servio/servio_web_13/src/` (`worker/`, `order-jasa/`, `components/features/worker/`, `components/chat/`, `auth/invitation/`) vs `d:/website latihan/servio/servio_mobile/lib/`.

## Global Constraints

- **100% Frontend-Only:** Zero live HTTP/REST calls, zero WebSocket/DB drivers, zero native OS hardware/GPS/camera/launcher SDK plugins (`http`, `dio`, `url_launcher`, `geolocator`, `image_picker`, `camera`). Device media picking, geolocation permissions, telephone/WhatsApp triggers, and real-time sync use deterministic local UI simulations (`ServioPhotoPreviewArt`, simulated permission states, confirmation sheets, in-memory controller state & `SharedPreferences`).
- **Focus Scope (`Worker Only`):** Remediate Role Worker (`WORKER_TECHNICIAN`) features, sub-pages, shared `ServiceOrderModel` / `Chat` extensions without breaking any Phase 1–7 Customer journeys or tests.
- **Single Theme Source (`lib/core/theme/`):** Zero `Color(0x...)`, non-transparent `Colors.*`, raw `fontSize:`, or `BorderRadius.` outside `lib/core/theme/`.
- **Modular Files:** Target `< 400` lines per file, hard cap `< 1000` lines (`lib/`). Split large modals/tabs into focused widget files (`worker_sparepart_station_tabs.dart`, `worker_legacy_workspace_section.dart`, `worker_order_summary_sheet.dart`, etc.).
- **Workspace Integrity:** Read-only on `servio_web_13/`. Do not modify `servio_mobile/lib/main.dart`.
- **Mandatory Post-Completion Verification:** Every task must pass `flutter analyze`, new & existing `flutter test` suites (`360px + 1.3x` Dark Mode overflow check), and Task 8 must execute an explicit Web-vs-Mobile Worker parity re-audit (`final-parity-audit.md`) alongside full repo `flutter test`.

## Review Focus

1. **Reject Assignment Semantics & Cancellation Preservation:** Rejecting an assignment via `RejectAssignmentSheet` MUST set worker assignment status to `REJECTED` and return the job cleanly to unassigned Provider queue (visible in Worker's `Batal & Ditolak` tab) without falsely cancelling the customer's underlying order; cancelled/rejected cards MUST display the rose financial refund box (`Refund 100% S-Pay`).
2. **All 5 Missing Inline Card CTAs (`WorkerServiceOrderCard`):** Beyond `assignedPending`, `workerAccepted`, and `workerOtw`, the card itself MUST expose inline actions for `workerArrived` (`Mulai Pemeriksaan`), `waitingCustomerConsent` (`Persetujuan di Lokasi`), `priceApproved` (`Lanjutkan Pengerjaan`), `executing` (`Selesai Pengerjaan`), and `waitingWorkerCloseVisit` / `workFinished && isExecutionPaid` (`Akhiri Kunjungan`).
3. **Interactive 7-Tab Sparepart Station & Proof-to-Order Sync:** All 7 tabs (`Overview`, `Provider Prepared D2`, `Partner Search D4–D5`, `Recommendation + Handoff + Affiliate D6–D8`, `Shipment D9–D10`, `Usage Record`, `Fallback D11`) MUST execute real interactive flows; saving `WorkerProofReadingsScreen` MUST sync test readings, photos & signature directly into `ServiceOrderModel.proof` on the job controller.
4. **Diagnosis Edit Pre-Fill & 05B Lifecycle Parity:** Re-opening `WorkerDiagnosisSheet` on an existing diagnosis (`v2+`) MUST pre-populate `findings`, `rootCause`, `recommendedActions`, `workItems` (incl. `description` & `qty`), and `spareparts` (incl. `specification` & `qty`); `WorkerInPersonConsentSheet` MUST show `customerName` & `customerPhone`; future-dated `workerAccepted` orders MUST still allow starting trip (`Mulai Perjalanan (Hari-H)`).
5. **Worker Chat Templates, GPS States & Guide Content Completeness:** `ChatRoomScreen` in `isWorkerMode` MUST show worker-perspective quick templates (never customer phrases like `'Apakah sudah dekat?'`), 4-step delivery ticks, and role/provider dual badges; `WorkerGpsTelemetryCard` MUST simulate all 4 permission/error states + privacy disclaimer; `WorkerGuideScreen` MUST include the 4-step Price Adjustment Flowchart, 2 Presence Mode cards, Service Blocking Rule, and Steps 1 & 5 6-field `exampleContext` cards.

---

### Task 1 (Audit Point 1A): Worker Models, Transitions, Queue Dates & Jobs List Shell (`/worker/jobs`)

**Files:**
- Modify: `lib/features/service_orders/models/service_order_models.dart`
- Modify: `lib/features/service_orders/models/service_cycle_doc_models.dart`
- Modify: `lib/data/mock/mock_service_orders.dart`
- Modify: `lib/features/worker_portal/models/worker_portal_enums.dart`
- Modify: `lib/features/worker_portal/models/worker_portal_models.dart`
- Modify: `lib/features/worker_portal/controllers/worker_order_transitions.dart`
- Modify: `lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Modify: `lib/features/worker_portal/screens/worker_jobs_screen.dart`
- Modify: `lib/app.dart`
- Test: `test/features/worker_portal/worker_jobs_models_transitions_test.dart`

**Interfaces:**
- Produces optional fields on `ServiceOrderModel` (`customerName`, `customerPhone`, `categoryName`, `subcategoryName`, `serviceMode`, `serviceThumbnailLabel`, `scheduleIsoDate`, `assignedAtLabel`, `responseDeadlineLabel`, `assignmentStatus`, `cancelledByName`, `cancelledAtLabel`, `refundAmountIdr`, `symptoms`, `followUpDraft`, `feeWorker`, `usedSpareparts`), `ServiceOrderWorkItem` (`quantity`), `ServiceOrderSparepartItem` (`specification`), `ServiceOrderDiagnosis` (`workerName`, `recommendedActions`), and `ServiceOrderProof` (`usedSpareparts`, `customerSignedName`, `benchmarkTable`).
- Produces `WorkerPortalController.refreshJobs()`, `WorkerPortalController.checkIn()` & `triggerEmergencySos()` state, and `WorkerOrderTransitions.parseScheduleDate(...)` (`Asia/Jakarta` `YYYY-MM-DD`).

- [ ] **Step 1:** Extend `ServiceOrderModel`, sub-models, and `MockServiceOrders` with all backward-compatible nullable/defaulted Web fields (`customerName`, `customerPhone`, `categoryName`, `subcategoryName`, `serviceMode`, `serviceThumbnailLabel`, `scheduleIsoDate`, `assignedAtLabel`, `responseDeadlineLabel`, `assignmentStatus`, `refundAmountIdr`, `cancelledByName`, `cancelledAtLabel`, `symptoms`, `followUpDraft`, `recommendedActions`, `workItem.quantity`, `sparepartItem.specification`).
- [ ] **Step 2:** Fix `WorkerOrderTransitions`:
  - Replace hardcoded string matching (`'hari ini'`, `'des 2026'`) with ISO `YYYY-MM-DD` date comparison (`isTodaySchedule`, `isOverdueSchedule`, `isFutureSchedule`).
  - Fix `rejectAssignment` so Worker rejection marks `assignmentStatus = 'REJECTED'` (recording in Worker's `Batal & Ditolak` view without cancelling the underlying customer `mainStatus`).
  - Allow `startTrip` from `workerAccepted` even when `isFutureSchedule` is true (`Mulai Perjalanan (Hari-H)`).
  - Update `WorkerPortalController.jobsForTab` so `history` (`Batal & Ditolak`) includes `cancelled` OR `assignmentStatus` in `{'REJECTED', 'EXPIRED', 'SUPERSEDED'}`.
- [ ] **Step 3:** Upgrade `WorkerJobsScreen` & `app.dart` `?tab=` wiring:
  - Parse `?tab=TUGAS_MASUK|HARI_INI|TERJADWAL|BERLANGSUNG|SELESAI|RIWAYAT` in `app.dart` into `WorkerJobsScreen(initialTab: ...)`.
  - Add `"Tugas Kerja Teknisi"` + `LIVE` badge header with manual `Sinkron` refresh button + `RefreshIndicator` + `Profil Teknisi` shortcut.
  - Rename Tab 6 to `'Batal & Ditolak'`, highlight `Tugas Masuk` / `Hari Ini` pills amber when count > 0, add `accepted` reworks to `Siap Jadwal` metric, expand search across `id`, `customerName`, `addressStreet`, `sourceOrderId`, `complaintText`, add `"Reset Pencarian"` in `EmptyStateView`, and auto-switch tabs after card Accept / Start Trip / Reject.
- [ ] **Step 4:** Write & run `test/features/worker_portal/worker_jobs_models_transitions_test.dart`, verify `flutter analyze` & existing `test/features/worker_portal/`, commit.

---

### Task 2 (Audit Point 1B): `05B` Order Card Parity (Right Financial Column, Badges, 5 Inline CTAs & `RejectAssignmentSheet`)

**Files:**
- Modify: `lib/features/worker_portal/widgets/worker_service_order_card.dart`
- Modify: `lib/features/worker_portal/widgets/reject_assignment_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_card_financial_snapshot.dart`
- Test: `test/features/worker_portal/worker_order_card_reject_parity_test.dart`

**Interfaces:**
- Produces `WorkerServiceOrderCard` callbacks (`onStartDiagnosis`, `onOpenInPersonConsent`, `onStartExecution`, `onOpenFinishWork`, `onCloseVisit`) wired directly from `WorkerJobsScreen`.

- [ ] **Step 1:** Upgrade `WorkerServiceOrderCard` left column & status semantics:
  - Render 6-variant semantic `subStatus` badge (`primary`, `success`, `warning`, `danger`, `info`, `neutral`) matching Web `getSubStatusBadgeInfo` + footer `subStatus.nextStepHint` description.
  - Display conditional `'Hari Ini'` blue highlight + left accent border, `'Jadwal Terlewat'` amber badge when accepted overdue, green `GARANSI #CLM-...` cross-reference badge, `category/subcategory` pill + `Kunjungan ke Rumah` / `Bengkel` mode label, visual `ServioPhotoPreviewArt` service thumbnail, explicit `customerName`, and clickable `ServioPhotoPreviewArt` complaint thumbnails with `+N` overflow + lightbox dialog.
- [ ] **Step 2:** Create `WorkerCardFinancialSnapshot` right/bottom summary block inside `WorkerServiceOrderCard`:
  - Render `Biaya Diagnosis` (`Gratis (Rp 0)` or nominal), `Tagihan Diagnosis` (`DIAGNOSIS_PENDING`), `Tagihan Pengerjaan` / `Pelunasan Terlambat` (`EXECUTION_PENDING` / `PAYMENT_OVERDUE`), `Total Rincian Biaya` (`grandTotal`), `Teknisi Bertugas` box (`ACCEPTED`), and rose `Ditolak Mitra Toko` / `Pesanan Dibatalkan` box (`cancelReason` + `Refund 100% S-Pay (Rp ...)`).
- [ ] **Step 3:** Add the 5 missing inline card CTA buttons + callbacks (`WORKER_ARRIVED` -> `'Mulai Pemeriksaan'`, `WAITING_CUSTOMER_CONSENT` -> `'Persetujuan di Lokasi'`, `PRICE_APPROVED` -> `'Lanjutkan Pengerjaan'`, `EXECUTING` -> `'Selesai Pengerjaan'`, `WAITING_WORKER_CLOSE_VISIT` / `workFinished && isExecutionPaid` -> `'Akhiri Kunjungan'`) and connect them in `WorkerJobsScreen` to open the corresponding sheet / detail flow.
- [ ] **Step 4:** Upgrade `RejectAssignmentSheet`:
  - Match Web full copy for all 5 radio presets (`WorkerFormPresets.rejectReasons`), add `serviceTitle` subtitle, amber warning box (`Perhatian Teknisi: Penolakan tugas akan mengembalikan pesanan ke antrean Provider...`), `responseDeadline` SLA deadline pill, `'Kembali'` cancel button, and loading/disabled state during confirm.
- [ ] **Step 5:** Write & run `test/features/worker_portal/worker_order_card_reject_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze` & existing worker tests, commit.

---

### Task 3 (Audit Point 2): Warranty Rework Card, Claim Detail Sheet & Complete Rework Form Parity

**Files:**
- Modify: `lib/features/worker_portal/models/worker_portal_models.dart`
- Modify: `lib/data/mock/mock_worker_portal.dart`
- Modify: `lib/features/worker_portal/widgets/worker_warranty_rework_card.dart`
- Modify: `lib/features/worker_portal/widgets/warranty_claim_detail_sheet.dart`
- Modify: `lib/features/worker_portal/widgets/complete_warranty_rework_sheet.dart`
- Test: `test/features/worker_portal/worker_warranty_rework_parity_test.dart`

**Interfaces:**
- Extends `WorkerWarrantyReworkModel` with optional `issueReason`, `requestedSolution` (`'REPAIR'` / `'REWORK'`), `claimMainStatus`, `workerName`, and `slaDeadlineAtLabel`.

- [ ] **Step 1:** Extend `WorkerWarrantyReworkModel` & `MockWorkerPortal` with `issueReason`, `requestedSolution`, `claimMainStatus`, `workerName`, and `slaDeadlineAtLabel`.
- [ ] **Step 2:** Upgrade `WorkerWarrantyReworkCard`:
  - Render `submittedDateLabel` (`"Diajukan"`), `scheduleDateLabel` & `scheduleTimeLabel` (`"Jadwal"`), full `addressStreet` + `cityLabel`, `"Biaya Konsumen: Rp0 (Garansi Resmi)"`, bold `issueReason`, `requestedSolution` pill, pulsing/active indicator on `otw`/`inProgress`, SLA deadline chip, footer `"Status Klaim: ..."`, `"Garansi Tuntas Selesai"` badge when `done`, and clickable `ServioPhotoPreviewArt` evidence thumbnails + lightbox.
  - When `status == done` & `completionPhoto`/`completionNote` exist, render the `"Laporan & Bukti Pengerjaan Selesai oleh Teknisi"` card (`TERCATAT DI SISTEM`, zoomable `ServioPhotoPreviewArt` thumbnail, `Catatan Pengerjaan di Lokasi`).
- [ ] **Step 3:** Upgrade `WarrantyClaimDetailSheet`:
  - Add `"Formulir Pengajuan Garansi Pelanggan"` badge, `"Waktu Pengajuan"`, `"Status Klaim"`, `"Solusi Diminta"`, `"Gejala / Masalah Utama"` (`issueReason`), `"Teknisi Ditugaskan"`, `"Jadwal Kunjungan"`, empty-evidence state message, visual `ServioPhotoPreviewArt` thumbnails & lightbox, formatted completion proof card, and `"Tutup Formulir"` button.
- [ ] **Step 4:** Upgrade `CompleteWarrantyReworkSheet`:
  - Show `itemTitle` subtitle, `"Konfirmasi Penyelesaian Bebas Biaya (Rp0)"` info banner, interactive simulated photo upload selector with `ServioPhotoPreviewArt` preview + `"Lihat Penuh"` (zoom dialog) + `"Hapus Foto"` controls, and `"Batal"` button alongside submit.
- [ ] **Step 5:** Write & run `test/features/worker_portal/worker_warranty_rework_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze`, commit.

---

### Task 4 (Audit Point 3): Job Detail `05B`, Timeline, 3 Summary/History/FollowUp Modals & Legacy Workspace (`SRV-*`)

**Files:**
- Modify: `lib/features/service_orders/widgets/service_stage_banner.dart`
- Modify: `lib/features/worker_portal/widgets/worker_status_hero_panel.dart`
- Modify: `lib/features/worker_portal/screens/worker_job_detail_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_order_summary_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_activity_history_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_follow_up_draft_sheet.dart`
- Create: `lib/features/worker_portal/widgets/worker_legacy_workspace_section.dart`
- Test: `test/features/worker_portal/worker_job_detail_legacy_parity_test.dart`

**Interfaces:**
- Adds `ServiceStageBanner(order: order, isWorkerMode: true)` optional parameter (preserving all Customer call sites).
- Adds `onOpenSummaryModal`, `onOpenActivityHistoryModal`, and `onOpenFollowUpDraft` on `WorkerStatusHeroPanel`.

- [ ] **Step 1:** Add `isWorkerMode` support on `ServiceStageBanner` (showing role-specific 14-stage Worker copy, cancellation S-Pay 100% refund & warranty-day pills) and wire `ServiceStatusTimeline` (8-step vertical timeline + collapsible chronological audit log) inside `WorkerJobDetailScreen`.
- [ ] **Step 2:** Create & wire the 3 missing modals:
  - `WorkerActivityHistorySheet`: verified chronological events + `"Rencana Alur Berikutnya (Tahapan Masa Depan)"` derived from `subStatus`.
  - `WorkerOrderSummarySheet`: 8-tab (`A`–`H/I`) complete order summary sheet with copy order number action.
  - `WorkerFollowUpDraftSheet`: triggered from `"Tersedia Opsi Lanjutkan Perbaikan"` card when `order.followUpDraft != null` (re-diagnosa Rp 0 banner, required spareparts, reschedule slot picker, 2 consent checkboxes).
- [ ] **Step 3:** Upgrade `WorkerJobDetailScreen` detail cards:
  - Dedicated **Cancelled / Rejected + S-Pay 100% Refund card**, **Assigned Worker Profile card**, **Customer Contact & Maps preview sheet card** (`customerName`, `customerPhone`, simulated Call & Maps route preview), **Service & Warranty Info card**, and complaint `symptoms` chips + `ServioPhotoPreviewArt` grid.
  - Upgrade **Diagnosis card** (show `workerName`, `rootCause`, `recommendedActions`, `damagePhotos` visual grid, itemized `workItems` & `spareparts`, and `"Buka Rincian Penuh"` modal), **Proof card** (visual `beforePhotos`/`afterPhotos` grids with lightbox + `testResults`), and **Financial Summary card** (`Lunas` / `Menunggu Penyelesaian` badge + Escrow notice).
  - Wire header `"Laporkan Kendala"` button so field issues can be reported at any stage, not only `executionPending`/`paymentOverdue`.
- [ ] **Step 4:** Create `WorkerLegacyWorkspaceSection` (rendered cleanly when `orderNumber` starts with `SRV-`, `SC-`, `WRK-` or toggled from legacy seed):
  - 10-stage Master Stepper, `Konfirmasi Kesiapan Kerja & APD` (`markJobReady`), interactive `SOP Steps` checklist (`Wajib Foto`), AI Preparation Context card, `WorkerDiagnosisDecisionSheet` (`PRESENT`/`ABSENT` toggle, scope + additional cost with **`> Rp 100.000` Provider Authorization Gate** `AJUKAN OTORISASI KE PROVIDER`, 5-choice sparepart criticality `Optional vs Mandatory`, One Receipt Combined View), Checkpoint `"Info Keterlambatan"` delay modal (`+15 / +30 / +45 menit`), and Worker Incentive (`feeWorker`) card.
- [ ] **Step 5:** Write & run `test/features/worker_portal/worker_job_detail_legacy_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze`, commit.

---

### Task 5 (Audit Point 4): Diagnosis/Consent/Finish Sheets, 7-Tab Sparepart Station (`/materials`) & Proof Sync (`/proof`)

**Files:**
- Modify: `lib/features/worker_portal/models/worker_portal_models.dart`
- Modify: `lib/features/worker_portal/controllers/worker_portal_controller.dart`
- Modify: `lib/features/worker_portal/widgets/worker_diagnosis_sheet.dart`
- Modify: `lib/features/worker_portal/widgets/worker_in_person_consent_sheet.dart`
- Modify: `lib/features/worker_portal/widgets/worker_finish_work_sheet.dart`
- Modify: `lib/features/worker_portal/screens/worker_materials_screen.dart`
- Create: `lib/features/worker_portal/widgets/worker_sparepart_station_tabs.dart`
- Modify: `lib/features/worker_portal/screens/worker_proof_readings_screen.dart`
- Test: `test/features/worker_portal/worker_forms_materials_proof_parity_test.dart`

**Interfaces:**
- Produces interactive Sparepart Station models & controller methods (`addProviderMaterial`, `submitPartRecommendation`, `confirmCustomerHandoff`, `markShipmentInstalled`, `addInstalledUsageRecord`, `submitSparepartFallback`, plus `saveProofWithOrderSync` updating `ServiceOrderModel.proof` & `ServiceOrderProof`).

- [ ] **Step 1:** Upgrade `WorkerDiagnosisSheet`, `WorkerOrderTransitions.submitDiagnosis`, `WorkerPortalController.submitDiagnosis`, `WorkerInPersonConsentSheet`, & `WorkerFinishWorkSheet`:
  - `WorkerDiagnosisSheet` & controller/transition submission: read-only header (service title, order number, complaint & `ServioPhotoPreviewArt` thumbnails), **`recommendedActions` input**, `workItems` **`description` & `qty` inputs**, `spareparts` **`specification` & `qty` inputs**, persist all new fields into `ServiceOrderDiagnosis`, **pre-populate `existingDiagnosis` for `v2+` edits**, visual `ServioPhotoPreviewArt` add/remove/preview for `damagePhotos`, and alignment of default `inPersonAgreed = true` + empty-items Rp 100.000 fallback.
  - `WorkerInPersonConsentSheet`: show `order.customerName` & `order.customerPhone` inside summary card and declaration copy.
  - `WorkerFinishWorkSheet`: interactive `ServioPhotoPreviewArt` add/remove/lightbox for `beforePhotos` & `afterPhotos`, and propagate `usedSpareparts` into `ServiceOrderProof`.
- [ ] **Step 2:** Upgrade `WorkerMaterialsScreen` (`/worker/jobs/:jobId/materials`) with `WorkerSparepartStationTabs` implementing all **7 interactive tabs (`D1–D11`)**:
  - Tab 1 `Overview`: 3 clickable sourcing pathway cards + active provider/recommendation summaries.
  - Tab 2 `Provider Prepared (D2)`: warehouse catalog (`CAP-35UF-450V-DKN`), rule disclaimer, `"Tambahkan ke Order"` modal (`name`, `qty`, `unitPrice`, `reason`, live total), submitted list.
  - Tab 3 `Partner Search (D4–D5)`: store count badge, search (`title`/`sku`/`category`/`compatibilityTags`), category dropdown (`ALL`, `AC`, `Refrigerant`, `Piping`, `Electrical`), product cards with compatibility & stock badges, **Recommendation Preview Modal (`D6`)**.
  - Tab 4 `Recommendation (D6–D8)`: list (`SUBMITTED`/`APPROVED`/`DECLINED`), simulation controls, **Customer On-Site Handoff Confirmation Modal** (part price + ongkir Rp 15.000 + app fee Rp 5.000 = total, consent, Reject/Approve), Assisted Product Order badge, **Affiliate Points & Attribution Card**.
  - Tab 5 `Shipment (D9)`: tracking card (`courier`, `serviceType`, `awbNumber`, ETA, recipient, checkpoint stepper) + **`Tandai Diterima & Pasang (D10)`**.
  - Tab 6 `Usage Record (D10)`: canonical usage log (`PROVIDER_OWNED`, `PARTNER_MERCHANT`, `CUSTOMER_SELF_PURCHASE`) + technical test notes; plus initial status selector (`USED`/`RETURNED_TO_SHOP`), auto-barcode `BC-MANUAL-N`, & pop on save in `_AddMaterialForm`.
  - Tab 7 `Fallback (D11)`: 5 quick option cards + modal with 6 `fallbackType` options (conditional `alternativeProductTitle` input when `ALTERNATIVE_PRODUCT_USED`) & notes.
- [ ] **Step 3:** Upgrade `WorkerProofReadingsScreen` (`/worker/jobs/:jobId/proof`):
  - Interactive `BEFORE` & `AFTER` photo add/remove/preview (`ServioPhotoPreviewArt`), inline unit suffixes (`V`, `A`, `PSI`, `°C`), standard benchmark reference table (`220V ± 10%`, `3.5 - 4.2 A`, `135 - 150 PSI`, `< 18°C`), `customerName` in digital signature card + `"Hapus & Tanda Tangani Ulang"`, **sync directly to `ServiceOrderModel.proof` via `WorkerPortalController.saveProofWithOrderSync`**, and auto-navigate back on save.
- [ ] **Step 4:** Write & run `test/features/worker_portal/worker_forms_materials_proof_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze`, commit.

---

### Task 6 (Audit Point 5A): `/worker/activate`, `STAFF` Invitation, Shell Role Guard & Dashboard/Hero Parity

**Files:**
- Modify: `lib/core/state/app_session_controller.dart`
- Modify: `lib/app.dart`
- Create: `lib/features/auth/screens/worker_quick_activate_screen.dart`
- Modify: `lib/features/auth/models/worker_invitation_preview.dart`
- Modify: `lib/features/auth/screens/worker_invitation_screen.dart`
- Modify: `lib/features/auth/widgets/invitation_preview_card.dart`
- Modify: `lib/shared/widgets/worker_top_header.dart`
- Modify: `lib/features/worker_dashboard/screens/worker_phase1_shell_screen.dart`
- Modify: `lib/features/worker_portal/screens/worker_dashboard_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_kpi_grid.dart`
- Modify: `lib/features/worker_portal/widgets/worker_active_job_hero.dart`
- Modify: `lib/features/worker_portal/widgets/worker_schedule_tab.dart`
- Modify: `lib/features/worker_portal/widgets/worker_k3_checklist_tab.dart`
- Test: `test/features/worker_portal/worker_activation_dashboard_parity_test.dart`

**Interfaces:**
- Produces `/worker/activate` (`RouteNames.workerActivate`) route + `WorkerQuickActivateScreen` (`{ password }` only).
- Produces `WorkerInvitationKind` (`worker` vs `staff`) on `WorkerInvitationPreview`.

- [ ] **Step 1:** Implement & wire `WorkerQuickActivateScreen` (`/worker/activate`), and upgrade `WorkerInvitationScreen` + `InvitationPreviewCard`:
  - Support `STAFF` vs `WORKER` invitation branch (violet `'Staf Internal SERVIO'` UI skipping worker profile/SOP fields when `STAFF`), auto-inspect token on valid length/URL change, display `workerName` on preview card, default `birthDate` `'1998-05-12'`, and show dedicated Success Card before timed/CTA navigation.
- [ ] **Step 2:** Upgrade `WorkerPhase1ShellScreen` & `WorkerTopHeader`:
  - Enforce `WORKER_TECHNICIAN` role guard inside shell (`PermissionDenied` card with switch-role CTA when non-worker).
  - Pass `avatarLabel` (`AppUser.avatarLabel`) & animated online/offline presence dot to `WorkerTopHeader`, persist `servio_worker_readiness` in `SharedPreferences` across restarts, and confirm navigation structure (keeping `Dashboard`, `Pekerjaan`, `Chat`, `Profil` mobile tabs while surfacing a quick `Panduan SOP` shortcut on Dashboard & Profile + optional quick Check-In/SOS banner).
- [ ] **Step 3:** Upgrade `WorkerDashboardScreen` & its 4 widgets:
  - Add icons (`Truck`, `CalendarBlank`, `ShieldCheck`) & count badges (`N Berjalan`, `N`, `N Selesai`) to the 3 tab pills; add icons & pulsing amber dot to `WorkerKpiGrid`.
  - Upgrade `WorkerActiveJobHero`: show customer avatar, **`customerName`**, **`customerPhone`**, complaint snippet, loading/disabled CTA state, and structured in-app Call/WhatsApp confirmation dialog sheet (instead of plain toast stub).
  - Upgrade `WorkerDashboardScreen` Today's Queue (stage badge, `customerName`, `"Buka Lembar Kerja"` button) & `WorkerScheduleTab` (filter counts, ongoing amber highlight, `customerName`, `"Buka Lembar Kerja"` button, real `controller.refreshJobs()` on `"Sinkron Data"`).
  - Align `WorkerK3ChecklistTab` monthly completion rate formula (`completedMonthCount / totalAssigned * 100`) and add `useWorkerOperations` operational Check-In & simulated Emergency SOS trigger panel.
- [ ] **Step 4:** Write & run `test/features/worker_portal/worker_activation_dashboard_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze`, commit.

---

### Task 7 (Audit Point 5B): Worker Chat Templates/States, Profil/GPS/Kompetensi & Panduan SOP 4-Tab Parity

**Files:**
- Modify: `lib/features/chat/models/chat_models.dart`
- Modify: `lib/features/chat/controllers/chat_controller.dart`
- Modify: `lib/features/chat/widgets/chat_context_card.dart`
- Modify: `lib/features/chat/widgets/chat_message_bubble.dart`
- Modify: `lib/features/chat/screens/chat_inbox_screen.dart`
- Modify: `lib/features/chat/screens/chat_room_screen.dart`
- Modify: `lib/features/worker_portal/screens/worker_profile_hub_screen.dart`
- Modify: `lib/features/worker_portal/widgets/worker_competency_tree_card.dart`
- Modify: `lib/features/worker_portal/widgets/worker_gps_telemetry_card.dart`
- Modify: `lib/features/worker_dashboard/widgets/worker_phase1_profile_tab.dart`
- Modify: `lib/data/mock/mock_worker_sop_guide.dart`
- Modify: `lib/features/worker_portal/widgets/sop_step_accordion_card.dart`
- Modify: `lib/features/worker_portal/screens/worker_guide_screen.dart`
- Test: `test/features/worker_portal/worker_chat_profile_guide_parity_test.dart`

**Interfaces:**
- Extends `ChatContextPayload` with optional `summary` and category-specific CTA labels; extends `ChatController` with `openFromDeepLinkParams(...)` and 4-stage simulated delivery progression (`pending -> sent -> delivered -> read`).
- Extends `SopStepItem` with `badge`, `uiStatus`, `contextExamined`, `exampleContext` (structured 6-field map), `specialSopRules`, and `aftermath`.

- [ ] **Step 1:** Upgrade Worker Chat (`ChatInboxScreen`, `ChatRoomScreen`, `ChatContextCard`, `ChatController`):
  - Provide Worker-perspective `_workerQuickTemplates` when `isWorkerMode == true` (`'Saya sedang dalam perjalanan menuju lokasi'`, etc.).
  - Render role-specific pill colors + dual badge (`Teknisi Lapangan` + `Naungan: {providerName}`), room header avatar + `'● Online'`/`'Terakhir dilihat...'` + `'Mitra Provider: ...'`.
  - Support 4 delivery stages visually (`pending` clock -> `sent` 1 check -> `delivered` 2 grey -> `read` 2 emerald), multi-option simulated media picker (`_pickGalleryPhoto`) + `ServioPhotoPreviewArt` lightbox, `ChatContextCard` `summary` callout + domain-specific CTA labels (`Buka Halaman Produk`/`Lihat Detail Pesanan`/etc.) + default intro text when sending context card with blank message, and query-param deep-link parser (`partner_id`, `ctx_*`).
- [ ] **Step 2:** Upgrade `WorkerProfileHubScreen`, `WorkerCompetencyTreeCard`, `WorkerGpsTelemetryCard`, & `WorkerPhase1ProfileTab`:
  - Show worker `email` inside `'Kontak WhatsApp'` card, visual `ServioPhotoPreviewArt` profile photo preview, dynamic workshop schedule read from storage/controller, rating & completed-jobs stats (`workers.ts`), and eliminate legacy placeholder toast in `WorkerPhase1ProfileTab`.
  - Upgrade `WorkerCompetencyTreeCard`: subtitle, empty state when `competencies.isEmpty`, and check-circle chips per service.
  - Upgrade `WorkerGpsTelemetryCard`: simulated permission/error state selector (`GRANTED`, `PENDING_PERMISSION`, `PERMISSION_DENIED`, `LOCATION_UNAVAILABLE`), human-readable `Lokasi Terakhir`, 3-bullet `"Tujuan Berbagi Lokasi"` info box, and privacy control disclaimer.
- [ ] **Step 3:** Upgrade `MockWorkerSopGuide`, `SopStepAccordionCard`, & `WorkerGuideScreen` (`/worker/guide`):
  - Header `"Daftar Pekerjaan"` link + dark gradient hero intro `"Satu Siklus Service Order Terpadu"`.
  - Expand SOP search across `badge`, `canonicalStatus`, `uiStatus`, `contextExamined`, `specialSopRules` + `"Tidak ada SOP..."` empty state.
  - Enrich `SopStepAccordionCard` (`badge`, `uiStatus`, 2-column `contextExamined`, structured **6-field `exampleContext` preview on Steps 1 & 5**, `specialSopRules`, `aftermath`).
  - Enrich Tabs 2–4: `Role Lock` intro card, `Cost & Material` **4-Step Price Adjustment Flowchart** + **2 Presence Mode cards** (`Ada di Tempat` vs `Remote`) + red **`Aturan Penahanan Servis (Service Blocking Rule)`**, `Post-Service` emerald banner, and bottom CTA banner (`Daftar Pekerjaan` & `Buka Dashboard`).
- [ ] **Step 4:** Write & run `test/features/worker_portal/worker_chat_profile_guide_parity_test.dart` (`360px + 1.3x` Dark Mode included), run `flutter analyze` & `test/features/chat/`, commit.

---

### Task 8: Full Worker E2E Regression, Roadmap Sync & Mandatory Web-vs-Mobile Parity Audit Gate

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md`
- Create: `.superpowers/sdd/2026-12-06-phase8-worker-parity-remediation/final-parity-audit.md`

- [ ] **Step 1:** Expand `test/widget_test.dart` with full end-to-end Phase 8 Worker Parity journeys (`/worker/activate`, `STAFF` invitation, Dashboard Hero customer phone/call + Check-In, `/worker/jobs?tab=...` inline 5 sub-status CTAs + non-cancelling Reject -> `Batal & Ditolak`, Warranty Rework card/detail/complete, `/worker/jobs/:id` 8-step timeline + 3 modals + Legacy `SRV-*` Provider Auth `> Rp 100.000`, `/materials` 7-tab Sparepart Station D1–D11, `/proof` Order sync, Worker Chat templates/context, GPS permission states & Guide 4-tab).
- [ ] **Step 2:** Run FULL `flutter analyze`, FULL `flutter test` (`0` failures, `0` skipped), hardcoded UI token scan (`TOK_COUNT=0`), `< 1000` line scan (`BIG_COUNT=0`), verify `0` network/OS plugin imports, and verify `servio_web_13/` & `lib/main.dart` untouched.
- [ ] **Step 3:** Execute final line-by-line Web-vs-Mobile Worker Parity cross-check across all 10 Web Worker routes/components, save `.superpowers/sdd/2026-12-06-phase8-worker-parity-remediation/final-parity-audit.md`, update `docs/superpowers/plans/2026-12-06-00-ROADMAP-SUBSYSTEM-PLANS.md` (adding Phase 8 Complete), and commit cleanly.
