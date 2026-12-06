import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/service_order_models.dart';

/// Escrow protection & warranty card for [ServiceCompletionScreen].
class CompletionEscrowProtectionCard extends StatelessWidget {
  const CompletionEscrowProtectionCard({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.successSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.shieldCheck,
            size: 22,
            color: colors.success,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perlindungan Escrow & Garansi ${order.warrantyDays} Hari',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Dana Anda ditahan aman oleh Servio hingga Anda mengonfirmasi hasil pengerjaan atau batas auto-release selesai.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Final cost summary card for [ServiceCompletionScreen].
class CompletionCostSummaryCard extends StatelessWidget {
  const CompletionCostSummaryCard({super.key, required this.order});

  final ServiceOrderModel order;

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
            'Ringkasan Biaya Akhir',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(
            label: 'Jasa Pengerjaan',
            value: CurrencyFormatter.formatIdr(order.workTotal),
          ),
          _SummaryRow(
            label: 'Sparepart & Material',
            value: CurrencyFormatter.formatIdr(order.sparepartTotal),
          ),
          if (order.surveyDeduction > 0)
            _SummaryRow(
              label: 'Potongan Survei Terbayar',
              value: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
              valueColor: colors.success,
            ),
          Divider(height: AppSpacing.lg, color: colors.border),
          _SummaryRow(
            label: 'Total Dana Escrow',
            value: CurrencyFormatter.formatIdr(order.grandTotal),
            valueColor: colors.primaryBright,
            isBold: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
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
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.tabularStyle(
              (isBold ? textTheme.h3 : textTheme.bodySecondary).copyWith(
                color: valueColor ?? colors.textPrimary,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Active mediation dispute reference notice (`complaints/disp-901`).
class MediationTicketNotice extends StatelessWidget {
  const MediationTicketNotice({super.key, required this.orderNumber});

  final String orderNumber;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tiket Mediasi Aktif: complaints/disp-901',
            style: textTheme.bodySecondary.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Laporan kendala untuk $orderNumber telah diteruskan ke Pusat Mediasi Servio. Pelepasan dana Escrow ditangguhkan sementara.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Buka Pusat Mediasi',
            icon: PhosphorIconsRegular.scales,
            onPressed: () => Navigator.of(
              context,
            ).pushNamed(RouteNames.complaintDetail('disp-901')),
          ),
        ],
      ),
    );
  }
}

/// Cancelled terminal status banner shown instead of Escrow confirmation card.
class CompletionCancelledNotice extends StatelessWidget {
  const CompletionCancelledNotice({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.xCircle,
            size: 22,
            color: colors.error,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan Dibatalkan · ${order.subStatus.labelId}',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  order.subStatus.nextStepHint,
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
