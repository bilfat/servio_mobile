import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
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
import '../widgets/return_shipping_form_sheet.dart';
import '../widgets/warranty_decision_sheets.dart';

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

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final resolved = _controller.resolveWarrantyOrCase(widget.warrantyId);
        final claimCase = resolved.claimCase;
        final warranty = resolved.warranty;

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

        return FocusedPageScaffold(
          title: claimCase?.caseNumber ?? warranty!.orderNumber,
          subtitle: claimCase?.itemTitle ?? warranty!.title,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              if (warranty != null) ...[
                _OriginFactsCard(warranty: warranty),
                const SizedBox(height: AppSpacing.md),
              ],
              if (claimCase != null) ...[
                GlassContainer(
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
                              style: textTheme.h3.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            StatusBadge(
                              label: claimCase.status.labelId,
                              tone: claimCase.isSlaOverdue
                                  ? StatusBadgeTone.error
                                  : StatusBadgeTone.info,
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
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textSecondary,
                        ),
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
                      if (claimCase.isSlaOverdue &&
                          !claimCase.escalatedToSupport) ...[
                        const SizedBox(height: AppSpacing.md),
                        ServioButton.secondary(
                          label: 'Laporkan ke Dukungan',
                          icon: PhosphorIconsBold.warningCircle,
                          onPressed: () {
                            _controller.escalateOverdueClaim(claimCase.id);
                            FloatingToast.show(
                              context,
                              message:
                                  'Kasus ${claimCase.caseNumber} dieskalasikan ke CS.',
                              type: ToastType.warning,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Timeline Progres Klaim',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                ClaimProgressTimeline(steps: claimCase.timelineSteps),
                const SizedBox(height: AppSpacing.md),
                if (claimCase.evidencePhotos.isNotEmpty) ...[
                  Text(
                    'Galeri Bukti Lampiran',
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final p in claimCase.evidencePhotos)
                        Chip(
                          avatar: const Icon(PhosphorIconsRegular.image, size: 16),
                          label: Text(p),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (claimCase.returnTrackingNumber != null) ...[
                  GlassContainer(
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
                      ],
                    ),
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
                  if (claimCase.proposal != null &&
                      claimCase.proposal!.customerDecision == null) ...[
                    ServioButton.primary(
                      label: 'Setujui / Tolak Solusi Alternatif',
                      onPressed: () =>
                          WarrantyDecisionSheets.showSolutionDecision(
                            context,
                            controller: _controller,
                            claimCase: claimCase,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (claimCase.status == AfterSalesMainStatus.awaitingReturn) ...[
                    ServioButton.primary(
                      label: 'Isi Data & Resi Retur Fisik',
                      icon: PhosphorIconsBold.truck,
                      onPressed: () => ReturnShippingFormSheet.show(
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
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  ServioButton.primary(
                    label: 'Konfirmasi Selesai',
                    icon: PhosphorIconsBold.checkCircle,
                    onPressed: () {
                      final done = _controller.confirmCaseCompletion(claimCase.id);
                      if (done == null) return;
                      FloatingToast.show(
                        context,
                        message: done.chosenSolution == ClaimSolutionType.refund
                            ? 'Selesai! Refund diteruskan ke S-Pay Refund.'
                            : 'Kasus garansi ${done.caseNumber} ditandai selesai.',
                        type: ToastType.success,
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _OriginFactsCard extends StatelessWidget {
  const _OriginFactsCard({required this.warranty});

  final WarrantyCardModel warranty;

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
            'Sertifikat & Fakta Order Asal',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${warranty.orderNumber} · ${warranty.partnerName}',
            style: textTheme.caption.copyWith(color: colors.primaryBright),
          ),
          if (warranty.technicianName != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Teknisi: ${warranty.technicianName}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            warranty.termsSummary,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
