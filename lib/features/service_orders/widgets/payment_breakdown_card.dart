import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Full payment breakdown card showing survey fee, execution labor, spareparts, deductions & status (`CUST-13`).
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
          const SizedBox(height: AppSpacing.md),
          _PaymentRow(
            label: 'Biaya Survei',
            value: order.surveyFee > 0
                ? CurrencyFormatter.formatIdr(order.surveyFee)
                : 'Gratis (Rp 0)',
          ),
          if (order.diagnosis != null) ...[
            _PaymentRow(
              label: 'Biaya Jasa Pengerjaan',
              value: CurrencyFormatter.formatIdr(order.workTotal),
            ),
            _PaymentRow(
              label: 'Sparepart & Material',
              value: CurrencyFormatter.formatIdr(order.sparepartTotal),
            ),
          ],
          if (order.platformFee > 0)
            _PaymentRow(
              label: 'Biaya Layanan Platform',
              value: CurrencyFormatter.formatIdr(order.platformFee),
            ),
          const _PaymentRow(
            label: 'Biaya Admin Kanal Pembayaran',
            value: 'Gratis (Rp 0)',
          ),
          if (order.surveyDeduction > 0)
            _PaymentRow(
              label: 'Potongan Survei Terbayar',
              value: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
              valueColor: colors.success,
            ),
          if (order.discountAmount > 0)
            _PaymentRow(
              label: 'Diskon / Penyesuaian',
              value: '-${CurrencyFormatter.formatIdr(order.discountAmount)}',
              valueColor: colors.success,
            ),
          if (order.paymentMethod != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _PaymentRow(
              label: 'Metode Pembayaran',
              value: order.paymentMethod!.label,
              tabular: false,
            ),
          ],
          Divider(height: AppSpacing.xl, color: colors.border),
          _PaymentRow(
            label: 'Grand Total',
            value: CurrencyFormatter.formatIdr(order.grandTotal),
            isBold: true,
            valueColor: colors.primaryBright,
          ),
          if (order.subStatus == ServiceOrderSubStatus.executionPending ||
              (order.subStatus == ServiceOrderSubStatus.paymentOverdue &&
                  order.diagnosis != null &&
                  !order.isExecutionPaid))
            _PaymentRow(
              label: 'Sisa Tagihan Pelunasan',
              value: CurrencyFormatter.formatIdr(order.remainingExecutionPayable),
              isBold: true,
              valueColor: colors.warning,
            ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.tabular = true,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final bool tabular;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final baseStyle = isBold
        ? textTheme.bodyPrimary.copyWith(
            color: valueColor ?? colors.textPrimary,
            fontWeight: FontWeight.w700,
          )
        : textTheme.bodySecondary.copyWith(
            color: valueColor ?? colors.textPrimary,
            fontWeight: FontWeight.w600,
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                  .copyWith(
                    color: isBold ? colors.textPrimary : colors.textSecondary,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: tabular ? AppTypography.tabularStyle(baseStyle) : baseStyle,
            ),
          ),
        ],
      ),
    );
  }
}
