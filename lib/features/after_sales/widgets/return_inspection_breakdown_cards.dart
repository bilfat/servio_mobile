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

/// Rejection alert banner with reason & optional report CTA.
class ReturnRejectedBannerCard extends StatelessWidget {
  const ReturnRejectedBannerCard({
    super.key,
    required this.title,
    required this.rejectionReason,
    this.onReport,
    this.isReported = false,
  });

  final String title;
  final String rejectionReason;
  final VoidCallback? onReport;
  final bool isReported;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsFill.xCircle, size: 18, color: colors.error),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Alasan Penolakan: $rejectionReason',
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (onReport != null) ...[
            const SizedBox(height: AppSpacing.sm),
            if (isReported)
              StatusBadge(
                label: 'Telah Dilaporkan ke Dukungan Servio',
                tone: StatusBadgeTone.info,
                icon: PhosphorIconsBold.checkCircle,
                compact: true,
              )
            else
              ServioButton.outline(
                label: 'Laporkan Masalah',
                icon: PhosphorIconsBold.warningCircle,
                onPressed: onReport,
              ),
          ],
        ],
      ),
    );
  }
}

/// Overview facts card on `/returns/:id` (`orderId`, `reason`, `description`).
class ReturnOverviewCard extends StatelessWidget {
  const ReturnOverviewCard({super.key, required this.shipment});

  final ReturnShipmentModel shipment;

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
            'Ringkasan Pengajuan Retur',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(label: 'ID Pesanan Asal', value: shipment.orderId),
          _KeyValueRow(
            label: 'Nomor Pesanan',
            value: shipment.orderNumber,
          ),
          if (shipment.reason != null)
            _KeyValueRow(label: 'Alasan Retur', value: shipment.reason!),
          if (shipment.description != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Text(
                shipment.description!,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Banner when merchant waives physical return (`returnWaivedNote`).
class ReturnWaivedBannerCard extends StatelessWidget {
  const ReturnWaivedBannerCard({super.key, this.note});

  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.sky),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsFill.info, size: 18, color: colors.primaryBright),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Tanpa Pengiriman Balik Fisik (Return Waived)',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            note ??
                'Mitra menyetujui penyelesaian langsung tanpa mewajibkan pengembalian barang fisik.',
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Warehouse physical receipt card (`receivedBy`, `quantityReceived`, `packageCondition`).
class WarehouseReceiptCard extends StatelessWidget {
  const WarehouseReceiptCard({super.key, required this.receipt});

  final WarehouseReceiptModel receipt;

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
          Row(
            children: [
              Icon(PhosphorIconsBold.package, size: 18, color: colors.primaryBright),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Penerimaan Gudang QC',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              const StatusBadge(
                label: 'Diterima Gudang',
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(label: 'Diterima Oleh', value: receipt.receivedBy),
          _KeyValueRow(
            label: 'Jumlah Diterima',
            value: '${receipt.quantityReceived} Unit',
          ),
          _KeyValueRow(
            label: 'Kondisi Kemasan',
            value: receipt.packageCondition,
          ),
        ],
      ),
    );
  }
}

/// Structured QC inspection outcome card (`MATCHED|PARTIAL|MISMATCH`).
class QcInspectionCard extends StatelessWidget {
  const QcInspectionCard({super.key, required this.qc});

  final QcInspectionModel qc;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (qc.outcome) {
      'MATCHED' => StatusBadgeTone.success,
      'PARTIAL' => StatusBadgeTone.warning,
      _ => StatusBadgeTone.error,
    };

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  'Hasil Inspeksi QC Merchant',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(label: qc.outcome, tone: tone, compact: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(
            label: 'Unit Disetujui',
            value: '${qc.quantityApproved} / ${qc.quantityInspected} Unit',
          ),
          _KeyValueRow(
            label: 'Kesesuaian SKU & Segel',
            value: qc.isSkuMatched ? 'Cocok & Terverifikasi' : 'Tidak Cocok',
          ),
          _KeyValueRow(
            label: 'Disposisi Inventori',
            value: qc.inventoryDisposition,
          ),
          _KeyValueRow(label: 'Temuan Kondisi', value: qc.conditionFound),
          if (qc.inspectionNote != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Catatan QC: ${qc.inspectionNote}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// 3-component shipping breakdown card.
class ShippingExpensesBreakdownCard extends StatelessWidget {
  const ShippingExpensesBreakdownCard({super.key, required this.expenses});

  final ShippingExpensesModel expenses;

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
            'Rincian Biaya Pengiriman (3 Komponen)',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(
            label: '1. Ongkir Pengiriman Awal',
            value: CurrencyFormatter.formatIdr(expenses.initialShippingIdr),
          ),
          _KeyValueRow(
            label: '2. Ongkir Retur Balik',
            value: CurrencyFormatter.formatIdr(expenses.returnShippingIdr),
          ),
          _KeyValueRow(
            label: '3. Ongkir Unit Pengganti',
            value: expenses.replacementShippingIdr == 0
                ? 'Gratis (Rp 0)'
                : CurrencyFormatter.formatIdr(expenses.replacementShippingIdr),
          ),
          const SizedBox(height: AppSpacing.xs),
          StatusBadge(
            label: 'Status Ongkir Retur: ${expenses.returnShippingStatus}',
            tone: StatusBadgeTone.primary,
            compact: true,
          ),
        ],
      ),
    );
  }
}

/// Replacement unit logistics card (`GoSend` / `Kurir Toko`) + confirm CTA.
class ReplacementShipmentCard extends StatelessWidget {
  const ReplacementShipmentCard({
    super.key,
    required this.shipment,
    this.canConfirmReceived = false,
    this.onConfirmReceived,
  });

  final ReplacementShipmentModel shipment;
  final bool canConfirmReceived;
  final VoidCallback? onConfirmReceived;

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
                  'Pengiriman Unit Pengganti',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: shipment.shippingStatus == 'DELIVERED'
                      ? 'Unit Diterima'
                      : shipment.shippingStatus == 'SHIPPED'
                      ? 'Dalam Pengiriman'
                      : 'Disiapkan',
                  tone: shipment.shippingStatus == 'DELIVERED'
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.primary,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(label: 'Metode / Kurir', value: shipment.courierName),
          if (shipment.trackingNumber != null)
            _KeyValueRow(label: 'Resi / Kode', value: shipment.trackingNumber!),
          if (shipment.driverName != null)
            _KeyValueRow(label: 'Driver / Kurir', value: shipment.driverName!),
          if (shipment.driverPhone != null)
            _KeyValueRow(label: 'Kontak Driver', value: shipment.driverPhone!),
          if (shipment.dispatchedAtLabel != null)
            _KeyValueRow(
              label: 'Waktu Kirim',
              value: shipment.dispatchedAtLabel!,
            ),
          if (shipment.isGoSend) ...[
            const SizedBox(height: AppSpacing.xs),
            const StatusBadge(
              label: 'Live GoSend Instant · Ongkir Rp 0',
              tone: StatusBadgeTone.success,
              icon: PhosphorIconsBold.mapPin,
              compact: true,
            ),
          ],
          if (shipment.notes != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              shipment.notes!,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (canConfirmReceived && onConfirmReceived != null) ...[
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              label: 'Konfirmasi Unit Diterima',
              icon: PhosphorIconsBold.checkCircle,
              onPressed: onConfirmReceived,
            ),
          ],
        ],
      ),
    );
  }
}

/// 3-step Finance refund stepper & breakdown card -> `/spay`.
class RefundBreakdownCard extends StatelessWidget {
  const RefundBreakdownCard({
    super.key,
    required this.refund,
    required this.onOpenSpay,
  });

  final RefundBreakdownModel refund;
  final VoidCallback onOpenSpay;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    const stepLabels = ['1. Disetujui', '2. Diproses', '3. Berhasil'];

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
                  'Pengembalian Dana (Finance S-Pay)',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: refund.refundReference,
                  tone: StatusBadgeTone.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (var i = 0; i < stepLabels.length; i++) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: i <= refund.stepIndex
                          ? colors.successSubtle
                          : colors.surfaceSoft,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(
                        color: i <= refund.stepIndex
                            ? colors.success.withValues(alpha: 0.4)
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      stepLabels[i],
                      textAlign: TextAlign.center,
                      style: textTheme.microLabel.copyWith(
                        color: i <= refund.stepIndex
                            ? colors.success
                            : colors.textMuted,
                      ),
                    ),
                  ),
                ),
                if (i < stepLabels.length - 1) const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _KeyValueRow(
            label: 'Nilai Barang / Jasa',
            value: CurrencyFormatter.formatIdr(refund.productAmountIdr),
          ),
          _KeyValueRow(
            label: 'Ongkir Disetujui',
            value: CurrencyFormatter.formatIdr(refund.approvedShippingAmountIdr),
          ),
          if (refund.feeAdjustmentIdr != 0)
            _KeyValueRow(
              label: 'Penyesuaian Biaya',
              value: CurrencyFormatter.formatIdr(refund.feeAdjustmentIdr),
            ),
          Divider(color: colors.border),
          _KeyValueRow(
            label: 'Total Refund S-Pay',
            value: CurrencyFormatter.formatIdr(refund.totalRefundIdr),
            emphasize: true,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            refund.statusNote,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.outline(
            label: 'Buka Dompet S-Pay',
            icon: PhosphorIconsRegular.wallet,
            onPressed: onOpenSpay,
          ),
        ],
      ),
    );
  }
}

/// Final resolution & Finance S-Pay card on `ReturnDetailScreen` (`/returns/:id`).
class ReturnResolutionFinanceCard extends StatelessWidget {
  const ReturnResolutionFinanceCard({
    super.key,
    required this.shipment,
    required this.onOpenSpay,
  });

  final ReturnShipmentModel shipment;
  final VoidCallback onOpenSpay;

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
          Text(
            'Resolusi Final & Eksekusi Finance',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _KeyValueRow(
            label: 'Jenis Resolusi',
            value: shipment.resolutionType ?? 'FULL_REFUND',
          ),
          _KeyValueRow(
            label: 'Nominal Refund',
            value: CurrencyFormatter.formatIdr(shipment.refundAmount),
            emphasize: true,
          ),
          _KeyValueRow(
            label: 'Tujuan Dana',
            value: shipment.refundDestination ?? 'Saldo S-Pay Pelanggan',
          ),
          _KeyValueRow(
            label: 'Status Finance',
            value: shipment.financeStatusLabel,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Buka Saldo S-Pay',
            icon: PhosphorIconsBold.wallet,
            onPressed: onOpenSpay,
          ),
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: emphasize ? colors.primaryBright : colors.textPrimary,
                  fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
