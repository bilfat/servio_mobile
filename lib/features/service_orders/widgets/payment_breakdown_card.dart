import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Full payment breakdown card split into Survey History & Execution Billing with flush-right prices (`05B`).
class PaymentBreakdownCard extends StatelessWidget {
  const PaymentBreakdownCard({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isCancelled = order.mainStatus == ServiceOrderMainStatus.cancelled;
    final isFullyPaid =
        !isCancelled &&
        (order.isExecutionPaid ||
            (order.diagnosis == null && order.isSurveyPaid));
    final badgeLabel = isCancelled
        ? 'Dibatalkan'
        : isFullyPaid
        ? 'Lunas'
        : order.isSurveyPaid
        ? 'Survei Lunas'
        : 'Belum Lunas';
    final badgeTone = isCancelled
        ? StatusBadgeTone.error
        : isFullyPaid
        ? StatusBadgeTone.success
        : order.isSurveyPaid
        ? StatusBadgeTone.info
        : StatusBadgeTone.warning;

    final showRemainingExecution =
        order.subStatus == ServiceOrderSubStatus.executionPending ||
        (order.subStatus == ServiceOrderSubStatus.paymentOverdue &&
            order.diagnosis != null &&
            !order.isExecutionPaid);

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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.receipt,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Rincian Pembayaran',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                StatusBadge(label: badgeLabel, tone: badgeTone, compact: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Sub-block 1: Riwayat Biaya Survei / Diagnosis
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      'Riwayat Biaya Survei / Diagnosis',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    StatusBadge(
                      label: isCancelled
                          ? (order.isSurveyPaid ? 'Survei Terbayar' : 'Dibatalkan')
                          : (order.isSurveyPaid ? 'Lunas' : 'Belum Bayar'),
                      tone: isCancelled
                          ? StatusBadgeTone.neutral
                          : (order.isSurveyPaid
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.warning),
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ShopeePriceRow(
                  label: 'Biaya Survei',
                  value: order.surveyFee > 0
                      ? CurrencyFormatter.formatIdr(order.surveyFee)
                      : 'Gratis (Rp 0)',
                  bottomPadding: 0,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Sub-block 2: Rincian Tagihan Pengerjaan
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Rincian Tagihan Pengerjaan',
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (order.diagnosis != null)
                StatusBadge(
                  label: isCancelled
                      ? 'Dibatalkan'
                      : order.isExecutionPaid
                      ? 'Lunas'
                      : 'Menunggu Pelunasan',
                  tone: isCancelled
                      ? StatusBadgeTone.error
                      : order.isExecutionPaid
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.warning,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (order.diagnosis != null) ...[
            ShopeePriceRow(
              label: 'Biaya Jasa Pengerjaan',
              value: CurrencyFormatter.formatIdr(order.workTotal),
            ),
            ShopeePriceRow(
              label: 'Sparepart & Material',
              value: CurrencyFormatter.formatIdr(order.sparepartTotal),
            ),
          ] else if (!isCancelled) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                'Tagihan jasa & sparepart diterbitkan setelah teknisi menyelesaikan diagnosa.',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
          if (order.platformFee > 0)
            ShopeePriceRow(
              label: 'Biaya Layanan Platform',
              value: CurrencyFormatter.formatIdr(order.platformFee),
            ),
          const ShopeePriceRow(
            label: 'Biaya Admin Kanal Pembayaran',
            value: 'Gratis (Rp 0)',
          ),
          if (order.surveyDeduction > 0)
            ShopeePriceRow(
              label: 'Potongan Survei Terbayar',
              value: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
              valueColor: colors.success,
            ),
          if (order.discountAmount > 0)
            ShopeePriceRow(
              label: 'Diskon / Penyesuaian',
              value: '-${CurrencyFormatter.formatIdr(order.discountAmount)}',
              valueColor: colors.success,
            ),
          if (order.paymentMethod != null)
            ShopeePriceRow(
              label: 'Metode Pembayaran',
              value: order.paymentMethod!.label,
              isTabular: false,
            ),
          ShopeePriceRow(
            label: 'No. Pesanan',
            value: order.orderNumber,
            bottomPadding: 0,
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          ShopeePriceRow(
            label: 'Grand Total',
            value: CurrencyFormatter.formatIdr(order.grandTotal),
            isBold: true,
            valueColor: colors.primaryBright,
            bottomPadding: showRemainingExecution ? AppSpacing.xs : 0,
          ),
          if (showRemainingExecution)
            ShopeePriceRow(
              label: 'Sisa Tagihan Pelunasan',
              value: CurrencyFormatter.formatIdr(
                order.remainingExecutionPayable,
              ),
              isBold: true,
              valueColor: colors.warning,
              bottomPadding: 0,
            ),
        ],
      ),
    );
  }
}
