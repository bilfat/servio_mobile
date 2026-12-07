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

/// Card for delivered product orders awaiting customer warranty activation.
class PendingActivationWarrantyCard extends StatelessWidget {
  const PendingActivationWarrantyCard({
    super.key,
    required this.warranty,
    required this.onActivate,
    required this.onCertificate,
    this.onOpenDetail,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onActivate;
  final VoidCallback onCertificate;
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: AppRadius.cardAll,
        child: Padding(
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
                      '${warranty.orderNumber} · ${warranty.partnerName}',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    const StatusBadge(
                      label: 'Menunggu Konfirmasi',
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
                warranty.termsSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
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
        ),
      ),
    );
  }
}

/// Active or naturally expired warranty certificate card.
class ActiveWarrantyCard extends StatelessWidget {
  const ActiveWarrantyCard({
    super.key,
    required this.warranty,
    required this.onChat,
    required this.onCertificate,
    this.onOpenDetail,
    this.onClaim,
    this.onOpenCase,
    this.isHistory = false,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onChat;
  final VoidCallback onCertificate;
  final VoidCallback? onOpenDetail;
  final VoidCallback? onClaim;
  final VoidCallback? onOpenCase;
  final bool isHistory;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final progressRatio = isHistory
        ? 0.0
        : (warranty.remainingDays.clamp(0, 90) / 90.0);
    final progressColor = warranty.remainingDays <= 14
        ? colors.warning
        : colors.success;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpenDetail ?? onOpenCase ?? onCertificate,
        borderRadius: AppRadius.cardAll,
        child: Padding(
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
                      '${warranty.orderNumber} · ${warranty.partnerName}',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textMuted,
                      ),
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
                warranty.termsSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              if (!isHistory && warranty.remainingDays > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: AppRadius.pillAll,
                        child: LinearProgressIndicator(
                          value: progressRatio,
                          minHeight: 6,
                          backgroundColor: colors.surfaceSoft,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progressColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Sisa ${warranty.remainingDays} hari',
                      style: AppTypography.tabularStyle(
                        textTheme.microLabel.copyWith(
                          color: progressColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (warranty.unitPriceIdr > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Nilai Perlindungan: ${CurrencyFormatter.formatIdr(warranty.unitPriceIdr * warranty.quantity)}${warranty.quantity > 1 ? ' (${warranty.quantity} unit)' : ''}',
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
        ),
      ),
    );
  }
}

/// Scannable submission / resolved case card with current-stage strip and focused CTAs.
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
      AfterSalesMainStatus.awaitingCustomerConsent ||
      AfterSalesMainStatus.awaitingCustomerInfo ||
      AfterSalesMainStatus.awaitingReturn => StatusBadgeTone.warning,
      _ => claimCase.isSlaOverdue
          ? StatusBadgeTone.error
          : StatusBadgeTone.info,
    };
    final rep = claimCase.replacementShipment;
    final hasShippedReplacement =
        !claimCase.status.isTerminal &&
        rep != null &&
        rep.shippingStatus == 'SHIPPED';
    final hasPendingProposal =
        claimCase.status == AfterSalesMainStatus.awaitingCustomerConsent &&
        claimCase.proposal != null &&
        claimCase.proposal!.customerDecision == null;
    final canReport =
        (claimCase.isSlaOverdue ||
            claimCase.status == AfterSalesMainStatus.rejected) &&
        !claimCase.escalatedToSupport;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: AppRadius.cardAll,
        child: Padding(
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
                '${claimCase.partnerName} · ${claimCase.chosenSolution.labelId}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              _CurrentStageStrip(claimCase: claimCase),
              if (claimCase.rejectionReason != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Alasan Ditolak: ${claimCase.rejectionReason}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(color: colors.error),
                ),
              ],
              if (hasShippedReplacement) ...[
                const SizedBox(height: AppSpacing.sm),
                _InlineReplacementPreview(
                  shipment: rep,
                  canConfirm: true,
                  onConfirm: onConfirmReplacement,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (hasPendingProposal) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ServioButton.primary(
                        label: 'Terima Solusi',
                        icon: PhosphorIconsBold.check,
                        onPressed: onAcceptProposal,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: ServioButton.outline(
                        label: 'Tolak',
                        icon: PhosphorIconsBold.x,
                        onPressed: onRejectProposal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ] else if (claimCase.status == AfterSalesMainStatus.awaitingReturn) ...[
                ServioButton.primary(
                  label: 'Isi Data & Resi Retur Fisik',
                  icon: PhosphorIconsBold.truck,
                  onPressed: onFillShipping,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (canReport) ...[
                ServioButton.secondary(
                  label: claimCase.isSlaOverdue
                      ? 'Laporkan Keterlambatan'
                      : 'Laporkan Masalah',
                  icon: PhosphorIconsBold.warningCircle,
                  onPressed: onEscalate,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  ServioButton.outline(
                    label: 'Detail Klaim',
                    icon: PhosphorIconsRegular.listChecks,
                    isExpanded: onOpenReturnDetail == null,
                    onPressed: onOpenDetail,
                  ),
                  if (onOpenReturnDetail != null)
                    ServioButton.outline(
                      label: 'Detail Pengembalian',
                      icon: PhosphorIconsRegular.package,
                      isExpanded: false,
                      onPressed: onOpenReturnDetail,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentStageStrip extends StatelessWidget {
  const _CurrentStageStrip({required this.claimCase});

  final WarrantyClaimCaseModel claimCase;

  String _stageText() {
    if (claimCase.status == AfterSalesMainStatus.completed) {
      return claimCase.chosenSolution == ClaimSolutionType.refund
          ? 'Selesai · Dana sudah masuk ke S-Pay'
          : 'Selesai · Penanganan garansi tuntas';
    }
    if (claimCase.status == AfterSalesMainStatus.rejected) {
      return claimCase.escalatedToSupport
          ? 'Ditolak Mitra · Sudah dilaporkan ke Dukungan Servio'
          : 'Ditolak Mitra · Dapat dilaporkan bila tidak sesuai';
    }
    if (claimCase.status == AfterSalesMainStatus.awaitingCustomerConsent) {
      return 'Mitra menawarkan solusi · Menunggu persetujuan Anda';
    }
    if (claimCase.status == AfterSalesMainStatus.awaitingReturn) {
      return claimCase.isSlaOverdue
          ? 'Menunggu pengiriman barang retur · Respon mitra terlambat (>3 hari)'
          : 'Kirim barang retur ke alamat toko agar klaim diproses';
    }
    if (claimCase.replacementShipment?.shippingStatus == 'SHIPPED') {
      return 'Unit pengganti dalam pengiriman (${claimCase.replacementShipment!.courierName})';
    }
    if (claimCase.reworkJobInfo != null) {
      final opLabel = switch (claimCase.reworkJobInfo!.status) {
        'ACCEPTED' => 'Teknisi menerima jadwal (${claimCase.reworkJobInfo!.schedule})',
        'OTW' => 'Teknisi sedang menuju lokasi Anda',
        'IN_PROGRESS' => 'Teknisi sedang mengerjakan perbaikan ulang',
        'DONE' => 'Perbaikan selesai · Menunggu konfirmasi Anda',
        _ => 'Teknisi dijadwalkan untuk kunjungan ulang',
      };
      return opLabel;
    }
    if (claimCase.chosenSolution == ClaimSolutionType.refund &&
        claimCase.status == AfterSalesMainStatus.inResolution) {
      return 'Pemeriksaan selesai · Pencairan dana ke S-Pay sedang diproses';
    }
    return claimCase.slaCountdownLabel;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isAlert =
        claimCase.isSlaOverdue ||
        claimCase.status == AfterSalesMainStatus.rejected;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isAlert ? colors.errorSubtle : colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(
          color: isAlert
              ? colors.error.withValues(alpha: 0.3)
              : colors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isAlert
                ? PhosphorIconsBold.warningCircle
                : PhosphorIconsBold.clockCountdown,
            size: 16,
            color: isAlert ? colors.error : colors.primaryBright,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              _stageText(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.caption.copyWith(
                color: isAlert ? colors.error : colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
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
