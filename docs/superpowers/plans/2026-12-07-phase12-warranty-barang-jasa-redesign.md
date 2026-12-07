# Phase 12 Implementation Plan — Customer Mobile Warranty Barang & Jasa Redesign

**Goal:** Redesign Customer Mobile Warranty & Claims (`WarrantiesHubScreen`, Warranty Hub Cards, `WarrantyDetailScreen`, `ClaimProgressTimeline`, Warranty Sheets, and Plain-Indonesian Copy) to match Web's split-category domain (`Garansi Barang` vs `Garansi Jasa` with sub-tabs), reduce cognitive load (`<=4` sub-tabs, clean hub cards, conditional action banner, mode-aware detail order, contextual sticky CTA), fix solution-switch synchronization, and eliminate internal/B2B jargon.

## Global Constraints
- **100% Frontend-Only**: ZERO real network calls (`http`, `dio`, `WebSocket`, `HttpClient`); `NET_COUNT=0`.
- **Design Tokens**: Strictly use `context.servioColors`, `context.servioText`, `AppSpacing`, `AppRadius`, `ServioDomainPalette`; zero hardcoded `Color(0x...)` or `Colors.*`.
- **No Left Accent Borders**: `BORDER_LEFT=0` across all edited/created files.
- **File Size Hygiene**: Every `lib/` `.dart` file strictly `< 1000` lines (`BIG_COUNT=0`).
- **Accessibility & Overflow**: Zero `RenderFlex` overflow on `360x800` / `360x780` with `1.3x` `TextScaler` in both Light & Dark themes; all interactive tap targets `>= 48dp`.
- **Scope Boundary**: Customer mobile app (`servio_mobile/lib/features/after_sales/`, `servio_mobile/lib/app.dart`, `servio_mobile/test/`) only; do NOT modify Worker portal or `servio_web_13`.

## Review Focus
- `AfterSalesController.decideSolutionProposal` updates `chosenSolution` when `accept == true` so switching from Rework/Replacement to Refund moves the case to `Refund Dana`.
- `WarrantiesHubScreen` uses clean 2-level navigation: Top Tabs (`Garansi Barang` | `Garansi Jasa`) -> 4 Sub-Tabs (`Garansi Aktif`, `Retur & Tukar`/`Perbaikan Ulang`, `Refund Dana`, `Riwayat`), conditional `Butuh Respon Anda` banner that navigates/filters directly to actionable cases, no broken header CTA, and compact hub cards (`SubmissionCaseCard` & `ActiveWarrantyCard` tappable to `WarrantyDetailScreen`).
- `WarrantyDetailScreen` prioritizes active claim status & contextual sticky footer (`Konfirmasi Selesai` strictly gated to eligible `inResolution` states), merges dynamic controller updates cleanly into `ClaimProgressTimeline`, and hides `_LinkedCasesSwitcher` when `linkedCases.length <= 1`.
- Plain-Indonesian UX copy across all `after_sales` UI (zero raw enum codes, zero `SLA`/`Escrow`/`QC`/`Rework`/`OTW`/`Return Waived`, zero fake sample attachment filename prefilled).

---

### Task 1: Plain-Indonesian Copy Cleanup, Enum Label Alignment & Controller Solution Switch (TDD)
**Files:**
- Modify: `lib/features/after_sales/models/after_sales_enums.dart`
- Modify: `lib/features/after_sales/models/after_sales_models.dart`
- Modify: `lib/features/after_sales/controllers/after_sales_controller.dart`
- Modify: `lib/features/after_sales/widgets/return_inspection_breakdown_cards.dart`
- Modify: `lib/data/mock/mock_after_sales.dart` (only plain-Indonesian customer-facing strings like `slaCountdownLabel` / `contractStatusLabel` / `returnWaivedNote` if containing jargon)
- Tests: `test/features/after_sales/phase5_controllers_test.dart`, `test/features/after_sales/warranty_return_parity_test.dart`

**Requirements:**
1. Add `ClaimSolutionType? chosenSolution` parameter to `WarrantyClaimCaseModel.copyWith`.
2. In `AfterSalesController.decideSolutionProposal`: when `accept == true`, pass `chosenSolution: proposal.proposedSolution` to `copyWith`, and update the appended timeline step copy in plain Indonesian.
3. Update `ClaimSolutionType.rework.labelId` to `'Perbaikan Ulang Teknisi'` and clean `ReturnShipmentStatus` labels (`'Diterima Toko / Mitra'`, `'Pemeriksaan Barang'`, `'Retur Ditolak'`).
4. In `return_inspection_breakdown_cards.dart`: translate `qc.outcome`, `qc.inventoryDisposition`, `expenses.returnShippingStatus`, `ReturnWaivedBannerCard`, and `WarehouseReceiptCard` labels into plain customer-friendly Indonesian (no raw enum badges or `'Gudang QC'` / `'Return Waived'`).

---

### Task 2: `WarrantiesHubScreen` 2-Level Category + Sub-Tab Navigation & Compact Hub Cards (TDD)
**Files:**
- Modify: `lib/features/after_sales/screens/warranties_hub_screen.dart`
- Modify: `lib/features/after_sales/widgets/warranty_hub_cards.dart`
- Modify: `lib/app.dart` (update `RouteNames.warranties` query `'history' => 3`)
- Tests: `test/features/after_sales/warranties_screens_test.dart`, `test/features/after_sales/warranty_return_parity_test.dart`, `test/features/after_sales/customer_after_sales_sync_test.dart`, `test/features/service_orders/phase9_visual_polish_test.dart`

**Requirements:**
1. Top Level 1 Tabs: `Garansi Barang` (`ValueKey('warranty_top_tab_product')`) and `Garansi Jasa` (`ValueKey('warranty_top_tab_service')`) with count indicators matching Orders Hub style.
2. Sub-Tabs per category (4 max):
   - Index 0: `Garansi Aktif` (`ValueKey('warranty_subtab_active')`)
   - Index 1: `Retur & Tukar` (for Barang) / `Perbaikan Ulang` (for Jasa) (`ValueKey('warranty_subtab_solution')`)
   - Index 2: `Refund Dana` (`ValueKey('warranty_subtab_refund')`)
   - Index 3: `Riwayat` (`ValueKey('warranty_subtab_history')`)
3. Header: clean title `'Garansi & Pengembalian'`, subtle `'Cek Kelayakan Retur'` button, NO broken header claim CTA, NO 4-KPI wrap row, NO `_WarrantyProtectionAnchorStrip`.
4. Conditional `'Butuh Respon Anda'` alert banner rendered ONLY when the selected category has `needsActionCount > 0`; tapping navigates directly to the first actionable sub-tab (or `WarrantyDetailScreen` if already on that sub-tab).
5. `PendingActivationWarrantyCard`: replace `'PERLU_DIAKTIFKAN'` with `'Menunggu Konfirmasi'`; make card tappable to `WarrantyDetailScreen`.
6. `ActiveWarrantyCard`: add remaining-days visual progress bar (`LinearProgressIndicator`), single-line coverage summary (`warranty.termsSummary`), make card body tappable (`onOpenDetail`) to navigate to `WarrantyDetailScreen`, keep action buttons uncluttered (`Ajukan Klaim Garansi` / `Sertifikat` / `Chat Mitra` cleanly structured).
7. `SubmissionCaseCard`: replace 5-pill horizontal milestone bar (`_InlineMilestoneStrip`) with a crisp single-row current stage indicator pill/line (`Tahap saat ini: ...`), keep at most 1 primary contextual CTA + `'Detail Klaim'` (plus `'Detail Pengembalian'` when linked return exists), and make card header/body tappable (`onOpenDetail`).
8. Preserve `initialTab` compatibility cleanly (`0=Aktif`, `1=Retur/Perbaikan`, `2=Refund`, `3=Riwayat`; optional `initialCategory` parameter so deep links or tests can open Barang or Jasa directly).

---

### Task 3: `WarrantyDetailScreen`, Dynamic Vertical Timeline & Sheets Polish (TDD)
**Files:**
- Modify: `lib/features/after_sales/screens/warranty_detail_screen.dart`
- Modify: `lib/features/after_sales/widgets/claim_progress_timeline.dart`
- Modify: `lib/features/after_sales/widgets/warranty_detail_sections.dart`
- Modify: `lib/features/after_sales/widgets/warranty_decision_sheets.dart`
- Modify: `lib/features/after_sales/widgets/warranty_claim_sheet.dart`
- Tests: `test/features/after_sales/warranties_screens_test.dart`, `test/features/after_sales/warranty_return_parity_test.dart`

**Requirements:**
1. **Mode-aware ordering in `WarrantyDetailScreen`**:
   - When `claimCase != null`: show active rejection/decision banner & `_ClaimOverviewCard` FIRST, then `ClaimProgressTimeline`, then solution/return trackers & evidence gallery, then collapsible/compact `WarrantyOriginFactsCard` (`Detail Pesanan & Sertifikat Asal`) BELOW active claim details!
   - When `claimCase == null`: show `WarrantyOriginFactsCard` + remaining-days indicator first, followed by `WarrantySlaGuaranteesCard` (with plain-Indonesian copy).
   - Hide `_LinkedCasesSwitcher` whenever `linkedCases.length <= 1`.
2. **Contextual Sticky Bottom Action Bar** in `WarrantyDetailScreen`:
   - Remove the unconditional `'Konfirmasi Selesai'` bug!
   - Compute primary CTA strictly from `claimCase.status` & sub-states:
     - `awaitingCustomerConsent` (pending proposal): `Terima Solusi` & `Tolak`
     - `awaitingReturn`: `Isi Data & Resi Retur Fisik`
     - `inResolution` + replacement `SHIPPED`: `Konfirmasi Unit Diterima`
     - `inResolution` (other eligible completion states): `Konfirmasi Selesai`
     - `rejected` (not escalated): `Laporkan Masalah ke Dukungan`
     - Certificate mode (`claimCase == null`, active, unclaimed, not needing activation): `Ajukan Klaim Sekarang`
3. **`ClaimProgressTimeline` Vertical Timeline**:
   - Render a clean vertical stepper list showing all chronological stages (`ClaimTimelineStep`).
   - Merge any dynamic runtime events appended to `claimCase.timelineSteps` (such as `'Bukti Tambahan Pelanggan'`, `'Keputusan Solusi Pelanggan'`, `'Barang Retur Dikirim'`, `'Eskalasi ke Dukungan Servio'`, `'Biaya Tambahan Disetujui'`, `'Selesai Dikonfirmasi'`) so nothing from the controller is silently dropped.
   - Show the current stage inline cleanly, and allow tapping any step row to open the step-detail sheet (`'Tutup Detail Tahap'`), eliminating the redundant always-duplicated inline blue summary card below a horizontal pill bar.
4. **Sheets & Jargon Cleanup**:
   - `WarrantyClaimSheet`: initialize `_evidencePhotos` as empty `<String>[]` (no `'foto_sampel_kendala.jpg'`).
   - `WarrantyDecisionSheets.showSolutionDecision`: display `proposal.proposedAmountIdr` formatted with `CurrencyFormatter.formatIdr` when `> 0`.
   - Clean copy in `WarrantyDetailSections`, `WarrantyCertificateSheet` (no `'SLA'` / `'Escrow'` jargon), and `WarrantyDecisionSheets`.

---

### Task 4: Whole-Suite Verification & Final `pro` Review
- Run `flutter analyze` and full `flutter test`.
- Run invariant scans (`BIG_COUNT=0`, `NET_COUNT=0`, `BORDER_LEFT=0`, stale jargon scan).
- Dispatch ONE fresh `pro` reviewer subagent against full Phase 12 git diff (`288772e..HEAD`).
- Resolve any Critical/Important findings, re-verify, clean up `.superpowers/sdd/phase12`, and deliver concise Indonesian summary.
