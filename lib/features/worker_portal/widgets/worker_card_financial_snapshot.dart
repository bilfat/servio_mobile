import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';

/// Financial, cancellation/refund & assigned technician snapshot for Worker 05B cards.
class WorkerCardFinancialSnapshot extends StatelessWidget {
  const WorkerCardFinancialSnapshot({
    super.key,
    required this.order,
  });

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final assignmentUpper = order.assignmentStatus?.trim().toUpperCase();
    final isRejectedByProvider =
        order.providerDecisionStatus.trim().toUpperCase() == 'REJECTED' ||
        order.subStatus == ServiceOrderSubStatus.cancelledProviderRejected;
    final isCancelledOrRejected =
        order.mainStatus == ServiceOrderMainStatus.cancelled ||
        isRejectedByProvider ||
        assignmentUpper == 'REJECTED' ||
        assignmentUpper == 'EXPIRED' ||
        assignmentUpper == 'SUPERSEDED';

    if (isCancelledOrRejected) {
      return _buildCancelledSnapshot(
        context,
        isRejectedByProvider: isRejectedByProvider,
        assignmentUpper: assignmentUpper,
      );
    }

    final financial = _resolveFinancialInfo(context);
    final workerName = order.workerName?.trim();
    final showWorker =
        assignmentUpper == 'ACCEPTED' ||
        (workerName != null && workerName.isNotEmpty);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      financial.label,
                      style: textTheme.microLabel.copyWith(
                        color: financial.labelColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      financial.amountText,
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: financial.amountColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (order.isExecutionPaid ||
                  (order.surveyFee > 0 && order.isSurveyPaid))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.successSubtle,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: colors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    order.isExecutionPaid ? 'Lunas' : 'Survei Lunas',
                    style: textTheme.microLabel.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (showWorker) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                _WorkerInitialsAvatar(
                  name: (workerName != null && workerName.isNotEmpty)
                      ? workerName
                      : 'Teknisi',
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Teknisi Bertugas',
                        style: textTheme.microLabel.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              (workerName != null && workerName.isNotEmpty)
                                  ? workerName
                                  : 'Teknisi Servio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            PhosphorIconsFill.checkCircle,
                            size: 14,
                            color: colors.success,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCancelledSnapshot(
    BuildContext context, {
    required bool isRejectedByProvider,
    required String? assignmentUpper,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final isCancelledOrder =
        order.mainStatus == ServiceOrderMainStatus.cancelled ||
        isRejectedByProvider;

    final String title;
    if (isRejectedByProvider) {
      title = 'Ditolak Mitra Toko';
    } else if (order.mainStatus == ServiceOrderMainStatus.cancelled) {
      title = 'Pesanan Dibatalkan';
    } else if (assignmentUpper == 'REJECTED') {
      title = 'Penugasan Ditolak Teknisi';
    } else if (assignmentUpper == 'EXPIRED') {
      title = 'Penugasan Kedaluwarsa';
    } else if (assignmentUpper == 'SUPERSEDED') {
      title = 'Penugasan Dialihkan';
    } else {
      title = 'Pesanan Dibatalkan';
    }

    final reason = (order.cancelReason?.trim().isNotEmpty ?? false)
        ? order.cancelReason!.trim()
        : 'Pesanan ditolak/dibatalkan';

    final refundAmount = order.refundAmountIdr ?? order.grandTotal;
    final showRefund =
        isCancelledOrder &&
        (order.mainStatus == ServiceOrderMainStatus.cancelled ||
            order.refundAmountIdr != null);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.xCircle,
                size: 15,
                color: colors.error,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.microLabel.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '"$reason"',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontStyle: FontStyle.italic,
            ),
          ),
          if (showRefund && refundAmount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(
              height: 1,
              color: colors.error.withValues(alpha: 0.22),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsFill.shieldCheck,
                  size: 14,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Refund 100% S-Pay: ${CurrencyFormatter.formatIdr(refundAmount)}',
                    style: AppTypography.tabularStyle(
                      textTheme.microLabel.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  ({String label, String amountText, Color labelColor, Color amountColor})
      _resolveFinancialInfo(BuildContext context) {
    final colors = context.servioColors;

    if (order.subStatus == ServiceOrderSubStatus.diagnosisPending) {
      return (
        label: 'Tagihan Diagnosis',
        amountText: CurrencyFormatter.formatIdr(order.surveyFee),
        labelColor: colors.warning,
        amountColor: colors.warning,
      );
    }

    if (order.subStatus == ServiceOrderSubStatus.executionPending ||
        order.subStatus == ServiceOrderSubStatus.paymentOverdue) {
      final isOverdue =
          order.subStatus == ServiceOrderSubStatus.paymentOverdue;
      final payable = order.remainingExecutionPayable > 0
          ? order.remainingExecutionPayable
          : order.executionGrossTotal;
      return (
        label: isOverdue ? 'Pelunasan Terlambat' : 'Tagihan Pengerjaan',
        amountText: CurrencyFormatter.formatIdr(payable),
        labelColor: isOverdue ? colors.error : colors.warning,
        amountColor: isOverdue ? colors.error : colors.primaryBright,
      );
    }

    if (order.diagnosis != null) {
      return (
        label: 'Total Rincian Biaya',
        amountText: CurrencyFormatter.formatIdr(order.grandTotal),
        labelColor: colors.textMuted,
        amountColor: colors.primaryBright,
      );
    }

    return (
      label: 'Biaya Diagnosis',
      amountText: order.surveyFee > 0
          ? CurrencyFormatter.formatIdr(order.surveyFee)
          : 'Gratis (Rp 0)',
      labelColor: colors.textMuted,
      amountColor: colors.textPrimary,
    );
  }
}

class _WorkerInitialsAvatar extends StatelessWidget {
  const _WorkerInitialsAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final initials = _extractInitials(name);

    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.xsAll,
        border: Border.all(color: colors.primaryBright.withValues(alpha: 0.3)),
      ),
      child: Text(
        initials,
        style: textTheme.microLabel.copyWith(
          color: colors.primaryBright,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  static String _extractInitials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return 'TK';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}
