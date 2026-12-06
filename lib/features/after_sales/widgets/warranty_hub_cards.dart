import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// 4 clickable summary KPI chips at the top of `WarrantiesHubScreen`.
class WarrantyKpiSection extends StatelessWidget {
  const WarrantyKpiSection({
    super.key,
    required this.activeCount,
    required this.submissionsCount,
    required this.needsActionCount,
    required this.historyCount,
    required this.onTapKpi,
  });

  final int activeCount;
  final int submissionsCount;
  final int needsActionCount;
  final int historyCount;
  final ValueChanged<int> onTapKpi;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _KpiChip(
          label: 'Garansi Aktif',
          count: activeCount,
          onTap: () => onTapKpi(0),
        ),
        _KpiChip(
          label: 'Pengajuan Berjalan',
          count: submissionsCount,
          onTap: () => onTapKpi(1),
        ),
        _KpiChip(
          label: 'Butuh Respon Anda',
          count: needsActionCount,
          onTap: () => onTapKpi(1),
        ),
        _KpiChip(
          label: 'Riwayat Garansi',
          count: historyCount,
          onTap: () => onTapKpi(2),
        ),
      ],
    );
  }
}

class _KpiChip extends StatelessWidget {
  const _KpiChip({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceCard,
          borderRadius: AppRadius.inputAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: AppTypography.tabularStyle(
                textTheme.h3.copyWith(color: colors.primaryBright),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.microLabel.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card for delivered product orders awaiting customer warranty activation (`PERLU_DIAKTIFKAN`).
class PendingActivationWarrantyCard extends StatelessWidget {
  const PendingActivationWarrantyCard({
    super.key,
    required this.warranty,
    required this.onActivate,
    required this.onCertificate,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onActivate;
  final VoidCallback onCertificate;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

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
                  '${warranty.orderNumber} · ${warranty.category.labelId}',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
                const StatusBadge(
                  label: 'PERLU_DIAKTIFKAN',
                  tone: StatusBadgeTone.warning,
                  icon: PhosphorIconsBold.clockCountdown,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            warranty.title,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${warranty.partnerName} · ${warranty.termsSummary}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Aktifkan Garansi Produk',
            icon: PhosphorIconsBold.shieldCheck,
            onPressed: onActivate,
          ),
          const SizedBox(height: AppSpacing.xs),
          ServioButton.outline(
            label: 'Lihat Sertifikat',
            icon: PhosphorIconsRegular.certificate,
            onPressed: onCertificate,
          ),
        ],
      ),
    );
  }
}

/// Active or naturally expired warranty certificate card (`Tab 1` & `Tab 3`).
class ActiveWarrantyCard extends StatelessWidget {
  const ActiveWarrantyCard({
    super.key,
    required this.warranty,
    required this.onChat,
    required this.onCertificate,
    this.onClaim,
    this.onOpenCase,
    this.isHistory = false,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onChat;
  final VoidCallback onCertificate;
  final VoidCallback? onClaim;
  final VoidCallback? onOpenCase;
  final bool isHistory;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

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
                  '${warranty.orderNumber} · ${warranty.category.labelId}',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
                StatusBadge(
                  label: isHistory
                      ? (warranty.hasClaimHistory
                            ? 'Sudah Diklaim'
                            : 'Kedaluwarsa Alami')
                      : warranty.validUntilLabel,
                  tone: isHistory
                      ? StatusBadgeTone.neutral
                      : StatusBadgeTone.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            warranty.title,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${warranty.partnerName}${warranty.quantity > 1 ? ' · Qty ${warranty.quantity}' : ''}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (warranty.unitPriceIdr > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Nilai Perlindungan: ${CurrencyFormatter.formatIdr(warranty.unitPriceIdr * warranty.quantity)}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ServioButton.outline(
                label: 'Chat Mitra',
                icon: PhosphorIconsRegular.chatCircle,
                isExpanded: false,
                onPressed: onChat,
              ),
              ServioButton.outline(
                label: 'Lihat Sertifikat',
                icon: PhosphorIconsRegular.certificate,
                isExpanded: false,
                onPressed: onCertificate,
              ),
            ],
          ),
          if (onClaim != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.primary(
              label: 'Ajukan Klaim Garansi',
              icon: PhosphorIconsBold.shieldPlus,
              onPressed: onClaim,
            ),
          ],
          if (onOpenCase != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.secondary(
              label: 'Lihat Detail Klaim',
              onPressed: onOpenCase,
            ),
          ],
        ],
      ),
    );
  }
}

/// Submission or resolved case card with inline adaptive milestone strip & CTAs.
class SubmissionCaseCard extends StatelessWidget {
  const SubmissionCaseCard({
    super.key,
    required this.claimCase,
    required this.onOpenDetail,
    required this.onEscalate,
    required this.onAcceptProposal,
    required this.onRejectProposal,
    required this.onFillShipping,
    this.onConfirmReplacement,
    this.onOpenReturnDetail,
  });

  final WarrantyClaimCaseModel claimCase;
  final VoidCallback onOpenDetail;
  final VoidCallback onEscalate;
  final VoidCallback onAcceptProposal;
  final VoidCallback onRejectProposal;
  final VoidCallback onFillShipping;
  final VoidCallback? onConfirmReplacement;
  final VoidCallback? onOpenReturnDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final statusTone = switch (claimCase.status) {
      AfterSalesMainStatus.completed => StatusBadgeTone.success,
      AfterSalesMainStatus.rejected ||
      AfterSalesMainStatus.cancelled => StatusBadgeTone.error,
      _ => claimCase.isSlaOverdue
          ? StatusBadgeTone.error
          : StatusBadgeTone.info,
    };
    final rep = claimCase.replacementShipment;
    final canReport =
        (claimCase.isSlaOverdue ||
            claimCase.status == AfterSalesMainStatus.rejected) &&
        !claimCase.escalatedToSupport;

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
                  '${claimCase.caseNumber} · ${claimCase.orderNumber}',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusBadge(
                  label: claimCase.status.labelId,
                  tone: statusTone,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            claimCase.itemTitle,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${claimCase.chosenSolution.labelId} · ${claimCase.slaCountdownLabel}',
            style: textTheme.caption.copyWith(
              color: claimCase.isSlaOverdue
                  ? colors.error
                  : colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (claimCase.rejectionReason != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Alasan Ditolak: ${claimCase.rejectionReason}',
              style: textTheme.caption.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          _InlineMilestoneStrip(claimCase: claimCase),
          if (rep != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _InlineReplacementPreview(
              shipment: rep,
              canConfirm:
                  !claimCase.status.isTerminal &&
                  rep.shippingStatus == 'SHIPPED',
              onConfirm: onConfirmReplacement,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (canReport) ...[
            ServioButton.secondary(
              label: claimCase.isSlaOverdue
                  ? 'Eskalasi SLA 72j'
                  : 'Laporkan Masalah',
              icon: PhosphorIconsBold.warningCircle,
              onPressed: onEscalate,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (claimCase.status == AfterSalesMainStatus.awaitingCustomerConsent &&
              claimCase.proposal != null &&
              claimCase.proposal!.customerDecision == null) ...[
            Row(
              children: [
                Expanded(
                  child: ServioButton.primary(
                    label: 'Terima Solusi',
                    icon: PhosphorIconsBold.check,
                    onPressed: onAcceptProposal,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ServioButton.outline(
                    label: 'Tolak',
                    icon: PhosphorIconsBold.x,
                    onPressed: onRejectProposal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (claimCase.status == AfterSalesMainStatus.awaitingReturn) ...[
            ServioButton.primary(
              label: 'Isi Data & Resi Retur Fisik',
              onPressed: onFillShipping,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (onOpenReturnDetail != null) ...[
            ServioButton.outline(
              label: 'Detail Pengembalian',
              icon: PhosphorIconsRegular.package,
              onPressed: onOpenReturnDetail,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          ServioButton.outline(
            label: 'Detail Klaim',
            icon: PhosphorIconsRegular.listChecks,
            onPressed: onOpenDetail,
          ),
        ],
      ),
    );
  }
}

class _InlineMilestoneStrip extends StatelessWidget {
  const _InlineMilestoneStrip({required this.claimCase});

  final WarrantyClaimCaseModel claimCase;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final steps = _buildInlineSteps(claimCase);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: steps[i].done
                          ? colors.success
                          : (steps[i].active
                                ? colors.primaryBright
                                : colors.border),
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    steps[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.microLabel.copyWith(
                      color: steps[i].done || steps[i].active
                          ? colors.textPrimary
                          : colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (i < steps.length - 1) const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }

  List<({String label, bool done, bool active})> _buildInlineSteps(
    WarrantyClaimCaseModel c,
  ) {
    final isDone = c.status == AfterSalesMainStatus.completed;
    final isRejected = c.status == AfterSalesMainStatus.rejected;
    if (isRejected) {
      return const [
        (label: '1. Ajukan', done: true, active: false),
        (label: '2. Tinjau', done: true, active: false),
        (label: '3. Ditolak', done: false, active: true),
      ];
    }
    if (c.chosenSolution == ClaimSolutionType.refund) {
      final step = c.refundBreakdown?.stepIndex ?? 0;
      return [
        const (label: '1. Ajukan', done: true, active: false),
        (
          label: '2. Tinjau',
          done: c.status != AfterSalesMainStatus.submitted,
          active: c.status == AfterSalesMainStatus.submitted,
        ),
        (
          label: '3. Cairkan',
          done: isDone || step >= 1,
          active: c.status == AfterSalesMainStatus.inResolution && step < 2,
        ),
        (label: '4. S-Pay', done: isDone, active: false),
      ];
    }
    if (c.chosenSolution == ClaimSolutionType.rework) {
      final op = c.reworkJobInfo?.status ?? 'ASSIGNED';
      return [
        const (label: '1. Ajukan', done: true, active: false),
        (
          label: '2. Tugas',
          done: c.status != AfterSalesMainStatus.submitted,
          active: c.status == AfterSalesMainStatus.submitted,
        ),
        (
          label: '3. OTW',
          done: isDone || op == 'IN_PROGRESS' || op == 'DONE',
          active: op == 'ACCEPTED' || op == 'OTW',
        ),
        (
          label: '4. Kerja',
          done: isDone || op == 'DONE',
          active: op == 'IN_PROGRESS',
        ),
        (label: '5. Selesai', done: isDone, active: false),
      ];
    }
    final hasReturn = c.physicalReturnInfo?.requiresPhysicalReturn ?? true;
    if (!hasReturn) {
      return [
        const (label: '1. Ajukan', done: true, active: false),
        (
          label: '2. Setuju',
          done: c.status != AfterSalesMainStatus.submitted,
          active: c.status == AfterSalesMainStatus.submitted,
        ),
        (
          label: '3. Kirim',
          done: isDone || c.replacementShipment?.shippingStatus == 'DELIVERED',
          active: c.replacementShipment?.shippingStatus == 'SHIPPED',
        ),
        (label: '4. Selesai', done: isDone, active: false),
      ];
    }
    return [
      const (label: '1. Ajukan', done: true, active: false),
      (
        label: '2. Retur',
        done: c.returnTrackingNumber != null || isDone,
        active: c.status == AfterSalesMainStatus.awaitingReturn,
      ),
      (
        label: '3. QC',
        done: c.physicalReturnInfo?.qcInspection != null || isDone,
        active:
            c.returnTrackingNumber != null &&
            c.physicalReturnInfo?.qcInspection == null,
      ),
      (
        label: '4. Kirim',
        done: isDone || c.replacementShipment?.shippingStatus == 'DELIVERED',
        active: c.replacementShipment?.shippingStatus == 'SHIPPED',
      ),
      (label: '5. Selesai', done: isDone, active: false),
    ];
  }
}

class _InlineReplacementPreview extends StatelessWidget {
  const _InlineReplacementPreview({
    required this.shipment,
    required this.canConfirm,
    this.onConfirm,
  });

  final ReplacementShipmentModel shipment;
  final bool canConfirm;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.sky),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Unit Baru · ${shipment.courierName}',
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const StatusBadge(
                label: 'Ongkir Rp 0',
                tone: StatusBadgeTone.success,
                compact: true,
              ),
            ],
          ),
          if (shipment.driverName != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pengirim: ${shipment.driverName}${shipment.driverPhone != null ? ' · ${shipment.driverPhone}' : ''}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (canConfirm && onConfirm != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.primary(
              label: 'Konfirmasi Unit Diterima',
              icon: PhosphorIconsBold.checkCircle,
              onPressed: onConfirm,
            ),
          ],
        ],
      ),
    );
  }
}
