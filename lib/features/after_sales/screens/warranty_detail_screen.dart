import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/claim_progress_timeline.dart';
import '../widgets/return_inspection_breakdown_cards.dart';
import '../widgets/return_shipping_form_sheet.dart';
import '../widgets/warranty_claim_sheet.dart';
import '../widgets/warranty_decision_sheets.dart';
import '../widgets/warranty_detail_sections.dart';

/// Warranty certificate & after-sales case detail (`/warranties/:warrantyId`, `CUST-24`).
class WarrantyDetailScreen extends StatefulWidget {
  const WarrantyDetailScreen({
    super.key,
    required this.warrantyId,
    this.controller,
  });

  final String warrantyId;
  final AfterSalesController? controller;

  @override
  State<WarrantyDetailScreen> createState() => _WarrantyDetailScreenState();
}

class _WarrantyDetailScreenState extends State<WarrantyDetailScreen> {
  AfterSalesController? _ownedController;
  String? _selectedCaseId;
  bool _showOriginFacts = false;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _openOriginOrder(WarrantyCardModel? warranty, WarrantyClaimCaseModel? c) {
    final linked = c?.linkedOrderRoute;
    if (linked != null && linked.isNotEmpty) {
      Navigator.of(context).pushNamed(linked);
      return;
    }
    final orderId = warranty?.orderId ?? c?.orderId;
    final category = warranty?.category ?? c?.category;
    if (orderId == null || category == null) return;
    final route = category == AfterSalesCategory.product
        ? RouteNames.productOrderDetail(orderId)
        : RouteNames.orderDetail(orderId);
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final resolved = _controller.resolveWarrantyOrCase(widget.warrantyId);
        final warranty = resolved.warranty;
        final linkedCases = _controller.casesForWarrantyOrOrder(
          warranty: warranty,
          claimCase: resolved.claimCase,
        );
        final claimCase = _resolveSelectedCase(
          linkedCases: linkedCases,
          fallback: resolved.claimCase,
        );

        if (claimCase == null && warranty == null) {
          return FocusedPageScaffold(
            title: 'Detail Garansi',
            body: Center(
              child: EmptyStateView(
                title: 'Data Garansi Tidak Ditemukan',
                message: 'Nomor klaim atau sertifikat garansi tidak tersedia.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final textTheme = context.servioText;
        final linkedReturn = claimCase != null
            ? _controller.findReturnForCase(claimCase)
            : null;
        final linkedDispute = claimCase != null
            ? _controller.findDisputeByOrderId(claimCase.orderId)
            : null;
        final showMediationCta =
            claimCase != null &&
            (claimCase.isSlaOverdue ||
                claimCase.escalatedToSupport ||
                linkedDispute != null);

        final footerWidget = _buildStickyFooter(
          warranty: warranty,
          claimCase: claimCase,
        );

        return FocusedPageScaffold(
          title: claimCase?.caseNumber ?? warranty!.orderNumber,
          subtitle: claimCase?.itemTitle ?? warranty!.title,
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  children: [
                    if (linkedCases.length > 1) ...[
                      _LinkedCasesSwitcher(
                        linkedCases: linkedCases,
                        selectedCaseId: claimCase?.id,
                        onSelect: (id) => setState(() => _selectedCaseId = id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (claimCase == null && warranty != null) ...[
                      WarrantyOriginFactsCard(
                        warranty: warranty,
                        onOpenOriginOrder: () =>
                            _openOriginOrder(warranty, null),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WarrantySlaGuaranteesCard(
                        warranty: warranty,
                        onCreateClaim: null,
                      ),
                    ],
                    if (claimCase != null) ...[
                      if (claimCase.status == AfterSalesMainStatus.rejected) ...[
                        ReturnRejectedBannerCard(
                          title: 'Pengajuan Klaim Ditolak Mitra',
                          rejectionReason:
                              claimCase.rejectionReason ??
                              'Klaim dinilai di luar cakupan garansi resmi.',
                          isReported: claimCase.escalatedToSupport,
                          onReport: claimCase.escalatedToSupport
                              ? () {}
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _ClaimOverviewCard(
                        claimCase: claimCase,
                        onReportOverdue: () =>
                            WarrantyDecisionSheets.showReportIssue(
                              context,
                              controller: _controller,
                              claimCase: claimCase,
                            ),
                        onOpenOriginOrder: () =>
                            _openOriginOrder(warranty, claimCase),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Timeline Progres Klaim',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClaimProgressTimeline(
                        key: ValueKey('timeline-${claimCase.id}'),
                        steps: claimCase.timelineSteps,
                        claimCase: claimCase,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (claimCase.reworkJobInfo != null) ...[
                        ReworkJobTrackerCard(job: claimCase.reworkJobInfo!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (claimCase.paidWorkQuote != null) ...[
                        PaidWorkQuoteCard(
                          quote: claimCase.paidWorkQuote!,
                          onApprove: () {
                            final updated = _controller.approvePaidWorkQuote(
                              claimCase.id,
                            );
                            if (updated == null) return;
                            FloatingToast.show(
                              context,
                              message:
                                  'Estimasi pekerjaan tambahan ${claimCase.caseNumber} disetujui.',
                              type: ToastType.success,
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (claimCase.refundBreakdown != null) ...[
                        RefundBreakdownCard(
                          refund: claimCase.refundBreakdown!,
                          onOpenSpay: () =>
                              Navigator.of(context).pushNamed(RouteNames.spay),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (claimCase.replacementShipment != null) ...[
                        ReplacementShipmentCard(
                          shipment: claimCase.replacementShipment!,
                          canConfirmReceived: false,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (claimCase.physicalReturnInfo != null) ...[
                        if (!claimCase.physicalReturnInfo!
                            .requiresPhysicalReturn) ...[
                          ReturnWaivedBannerCard(
                            note: claimCase.physicalReturnInfo!.returnWaivedNote,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (claimCase.physicalReturnInfo!.warehouseReceipt !=
                            null) ...[
                          WarehouseReceiptCard(
                            receipt:
                                claimCase.physicalReturnInfo!.warehouseReceipt!,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (claimCase.physicalReturnInfo!.qcInspection !=
                            null) ...[
                          QcInspectionCard(
                            qc: claimCase.physicalReturnInfo!.qcInspection!,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (claimCase.physicalReturnInfo!.shippingExpenses !=
                            null) ...[
                          ShippingExpensesBreakdownCard(
                            expenses: claimCase
                                .physicalReturnInfo!
                                .shippingExpenses!,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                      if (claimCase.returnTrackingNumber != null) ...[
                        _ReturnShippingSummaryCard(claimCase: claimCase),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (claimCase.evidencePhotos.isNotEmpty) ...[
                        Text(
                          'Galeri Bukti Lampiran (Ketuk untuk Pratinjau)',
                          style: textTheme.h3.copyWith(color: colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (
                              var i = 0;
                              i < claimCase.evidencePhotos.length;
                              i++
                            )
                              ActionChip(
                                avatar: const Icon(
                                  PhosphorIconsRegular.image,
                                  size: 16,
                                ),
                                label: Text(claimCase.evidencePhotos[i]),
                                onPressed: () =>
                                    WarrantyDecisionSheets.showEvidenceLightbox(
                                      context,
                                      photoLabels: claimCase.evidencePhotos,
                                      initialIndex: i,
                                    ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (!claimCase.status.isTerminal) ...[
                        ServioButton.outline(
                          label: 'Kirim Bukti Tambahan',
                          icon: PhosphorIconsRegular.uploadSimple,
                          onPressed: () =>
                              WarrantyDecisionSheets.showAdditionalEvidence(
                                context,
                                controller: _controller,
                                claimCase: claimCase,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (linkedReturn != null) ...[
                        ServioButton.outline(
                          label: 'Pantau Retur',
                          icon: PhosphorIconsRegular.package,
                          onPressed: () => Navigator.of(
                            context,
                          ).pushNamed(RouteNames.returnDetail(linkedReturn.id)),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (showMediationCta) ...[
                        ServioButton.outline(
                          label: 'Pusat Mediasi & Sengketa',
                          icon: PhosphorIconsRegular.scales,
                          onPressed: () {
                            final disputeId = linkedDispute?.id ?? 'disp-901';
                            Navigator.of(
                              context,
                            ).pushNamed(RouteNames.complaintDetail(disputeId));
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (warranty != null)
                        _CollapsibleOriginFacts(
                          warranty: warranty,
                          isExpanded: _showOriginFacts,
                          onToggle: () => setState(
                            () => _showOriginFacts = !_showOriginFacts,
                          ),
                          onOpenOriginOrder: () =>
                              _openOriginOrder(warranty, claimCase),
                        ),
                    ],
                  ],
                ),
              ),
              if (footerWidget != null) footerWidget,
            ],
          ),
        );
      },
    );
  }

  Widget? _buildStickyFooter({
    required WarrantyCardModel? warranty,
    required WarrantyClaimCaseModel? claimCase,
  }) {
    final colors = context.servioColors;
    Widget? actionContent;

    if (claimCase == null && warranty != null) {
      if (warranty.needsActivation) {
        actionContent = ServioButton.primary(
          label: 'Aktifkan Garansi Produk',
          icon: PhosphorIconsBold.shieldCheck,
          onPressed: () {
            final activated = _controller.activateProductWarranty(warranty.id);
            if (activated == null) return;
            FloatingToast.show(
              context,
              message: 'Garansi ${activated.title} berhasil diaktifkan.',
              type: ToastType.success,
            );
          },
        );
      } else if (warranty.isActive && !warranty.hasClaimHistory) {
        actionContent = ServioButton.primary(
          label: 'Ajukan Klaim Sekarang',
          icon: PhosphorIconsBold.shieldPlus,
          onPressed: () => WarrantyClaimSheet.show(
            context,
            controller: _controller,
            warranty: warranty,
          ),
        );
      }
    } else if (claimCase != null) {
      if (claimCase.status == AfterSalesMainStatus.awaitingCustomerInfo) {
        actionContent = ServioButton.primary(
          label: 'Kirim Bukti Tambahan',
          icon: PhosphorIconsBold.uploadSimple,
          onPressed: () => WarrantyDecisionSheets.showAdditionalEvidence(
            context,
            controller: _controller,
            claimCase: claimCase,
          ),
        );
      } else if (claimCase.status == AfterSalesMainStatus.awaitingCustomerConsent &&
          claimCase.proposal != null &&
          claimCase.proposal!.customerDecision == null) {
        actionContent = ServioButton.primary(
          label: 'Tanggapi Solusi Alternatif',
          icon: PhosphorIconsBold.handshake,
          onPressed: () => WarrantyDecisionSheets.showSolutionDecision(
            context,
            controller: _controller,
            claimCase: claimCase,
          ),
        );
      } else if (claimCase.status == AfterSalesMainStatus.awaitingReturn) {
        actionContent = ServioButton.primary(
          label: 'Isi Data & Resi Retur Fisik',
          icon: PhosphorIconsBold.truck,
          onPressed: () => ReturnShippingFormSheet.show(
            context,
            controller: _controller,
            claimCase: claimCase,
          ),
        );
      } else if (claimCase.status == AfterSalesMainStatus.inResolution &&
          claimCase.replacementShipment?.shippingStatus == 'SHIPPED') {
        actionContent = ServioButton.primary(
          label: 'Konfirmasi Unit Diterima',
          icon: PhosphorIconsBold.checkCircle,
          onPressed: () async {
            final done = _controller.hasRemoteSupport
                ? await _controller.confirmCaseCompletionRemote(claimCase.id)
                : _controller.confirmReplacementReceived(claimCase.id);
            if (!mounted || done == null) return;
            FloatingToast.show(
              context,
              message: 'Unit pengganti ${done.caseNumber} dikonfirmasi diterima.',
              type: ToastType.success,
            );
          },
        );
      } else if (claimCase.status == AfterSalesMainStatus.inResolution) {
        actionContent = ServioButton.primary(
          label: 'Konfirmasi Selesai',
          icon: PhosphorIconsBold.checkCircle,
          onPressed: () async {
            final done = _controller.hasRemoteSupport
                ? await _controller.confirmCaseCompletionRemote(claimCase.id)
                : _controller.confirmCaseCompletion(claimCase.id);
            if (!mounted || done == null) return;
            FloatingToast.show(
              context,
              message: done.chosenSolution == ClaimSolutionType.refund
                  ? 'Selesai! Refund diteruskan ke S-Pay Refund.'
                  : 'Kasus garansi ${done.caseNumber} ditandai selesai.',
              type: ToastType.success,
            );
          },
        );
      } else if (claimCase.status == AfterSalesMainStatus.rejected &&
          !claimCase.escalatedToSupport) {
        actionContent = ServioButton.secondary(
          label: 'Laporkan Masalah',
          icon: PhosphorIconsBold.warningCircle,
          onPressed: () => WarrantyDecisionSheets.showReportIssue(
            context,
            controller: _controller,
            claimCase: claimCase,
          ),
        );
      }
    }

    if (actionContent == null) return null;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: actionContent,
    );
  }

  WarrantyClaimCaseModel? _resolveSelectedCase({
    required List<WarrantyClaimCaseModel> linkedCases,
    required WarrantyClaimCaseModel? fallback,
  }) {
    if (_selectedCaseId != null) {
      for (final c in linkedCases) {
        if (c.id == _selectedCaseId) return c;
      }
    }
    return fallback ?? (linkedCases.isNotEmpty ? linkedCases.first : null);
  }
}

class _CollapsibleOriginFacts extends StatelessWidget {
  const _CollapsibleOriginFacts({
    required this.warranty,
    required this.isExpanded,
    required this.onToggle,
    required this.onOpenOriginOrder,
  });

  final WarrantyCardModel warranty;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onOpenOriginOrder;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: onToggle,
            borderRadius: AppRadius.cardAll,
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.certificate,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sertifikat & Detail Pesanan Asal',
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${warranty.orderNumber} · ${warranty.validUntilLabel}',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? PhosphorIconsBold.caretUp
                        : PhosphorIconsBold.caretDown,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isExpanded) ...[
          const SizedBox(height: AppSpacing.sm),
          WarrantyOriginFactsCard(
            warranty: warranty,
            onOpenOriginOrder: onOpenOriginOrder,
          ),
        ],
      ],
    );
  }
}

class _LinkedCasesSwitcher extends StatelessWidget {
  const _LinkedCasesSwitcher({
    required this.linkedCases,
    required this.selectedCaseId,
    required this.onSelect,
  });

  final List<WarrantyClaimCaseModel> linkedCases;
  final String? selectedCaseId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat Klaim Terkait (${linkedCases.length})',
            style: textTheme.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in linkedCases) ...[
                  InkWell(
                    onTap: () => onSelect(c.id),
                    borderRadius: AppRadius.pillAll,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.id == selectedCaseId
                            ? colors.primary
                            : colors.surfaceSoft,
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(
                          color: c.id == selectedCaseId
                              ? colors.primary
                              : colors.border,
                        ),
                      ),
                      child: Text(
                        '${c.caseNumber} · ${c.status.labelId}',
                        style: textTheme.microLabel.copyWith(
                          color: c.id == selectedCaseId
                              ? ServioColorTokens.onPrimary
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimOverviewCard extends StatelessWidget {
  const _ClaimOverviewCard({
    required this.claimCase,
    required this.onReportOverdue,
    required this.onOpenOriginOrder,
  });

  final WarrantyClaimCaseModel claimCase;
  final VoidCallback onReportOverdue;
  final VoidCallback onOpenOriginOrder;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final badgeTone = switch (claimCase.status) {
      AfterSalesMainStatus.completed => StatusBadgeTone.success,
      AfterSalesMainStatus.rejected => StatusBadgeTone.error,
      AfterSalesMainStatus.awaitingCustomerConsent ||
      AfterSalesMainStatus.awaitingReturn ||
      AfterSalesMainStatus.awaitingCustomerInfo => StatusBadgeTone.warning,
      _ => claimCase.isSlaOverdue
          ? StatusBadgeTone.error
          : StatusBadgeTone.info,
    };

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  claimCase.chosenSolution.labelId,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: claimCase.status.labelId,
                  tone: badgeTone,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            claimCase.slaCountdownLabel,
            style: textTheme.caption.copyWith(
              color: claimCase.isSlaOverdue
                  ? colors.error
                  : colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            claimCase.description,
            style: textTheme.bodyPrimary.copyWith(color: colors.textSecondary),
          ),
          if (claimCase.claimAmountIdr > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Nilai Perlindungan: ${CurrencyFormatter.formatIdr(claimCase.claimAmountIdr)}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioButton.outline(
            label: 'Buka Pesanan Asal',
            icon: PhosphorIconsRegular.arrowSquareOut,
            onPressed: onOpenOriginOrder,
          ),
          if (claimCase.isSlaOverdue && !claimCase.escalatedToSupport) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.secondary(
              label: 'Laporkan ke Dukungan',
              icon: PhosphorIconsBold.warningCircle,
              onPressed: onReportOverdue,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReturnShippingSummaryCard extends StatelessWidget {
  const _ReturnShippingSummaryCard({required this.claimCase});

  final WarrantyClaimCaseModel claimCase;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resi Pengiriman Retur',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${claimCase.returnCourierName} · ${claimCase.returnTrackingNumber}',
            style: textTheme.bodyPrimary.copyWith(
              color: colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (claimCase.returnClaimedFee > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Klaim Ongkir: ${CurrencyFormatter.formatIdr(claimCase.returnClaimedFee)}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (claimCase.returnShippingReceiptRef != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ref Resi: ${claimCase.returnShippingReceiptRef}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (claimCase.returnCustomerNotes != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Catatan: ${claimCase.returnCustomerNotes}',
              style: textTheme.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
