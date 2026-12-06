import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/spay_models.dart';

/// Bottom sheet displaying Finance-06 refund breakdown, timestamps, and 4 navigation CTAs (`CUST-21`).
class RefundDetailSheet extends StatelessWidget {
  const RefundDetailSheet({
    super.key,
    required this.refund,
    this.onOpenOrder,
    this.onOpenWarranty,
    this.onOpenMovements,
    this.onOpenWithdraw,
    this.canWithdraw = true,
  });

  final SPayRefundItem refund;
  final ValueChanged<String>? onOpenOrder;
  final ValueChanged<String>? onOpenWarranty;
  final VoidCallback? onOpenMovements;
  final VoidCallback? onOpenWithdraw;
  final bool canWithdraw;

  static Future<void> show(
    BuildContext context, {
    required SPayRefundItem refund,
    ValueChanged<String>? onOpenOrder,
    ValueChanged<String>? onOpenWarranty,
    VoidCallback? onOpenMovements,
    VoidCallback? onOpenWithdraw,
    bool canWithdraw = true,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Detail Pengembalian Dana',
      subtitle: refund.referenceNumber,
      child: RefundDetailSheet(
        refund: refund,
        onOpenOrder: onOpenOrder,
        onOpenWarranty: onOpenWarranty,
        onOpenMovements: onOpenMovements,
        onOpenWithdraw: onOpenWithdraw,
        canWithdraw: canWithdraw,
      ),
    );
  }

  static StatusBadgeTone resolveStatusTone(SPayRefundStatus status) {
    return switch (status) {
      SPayRefundStatus.succeeded => StatusBadgeTone.success,
      SPayRefundStatus.processing => StatusBadgeTone.info,
      SPayRefundStatus.pending => StatusBadgeTone.warning,
      SPayRefundStatus.failed || SPayRefundStatus.reversed => StatusBadgeTone.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = resolveStatusTone(refund.status);
    final hasBreakdown =
        refund.productSubtotalIdr != null ||
        refund.shippingCustomerIdr != null ||
        refund.appFeeAllocatedIdr != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    label: refund.status.labelId,
                    tone: tone,
                    compact: true,
                  ),
                  StatusBadge(
                    label: refund.source.labelId,
                    tone: StatusBadgeTone.info,
                    compact: true,
                  ),
                  if (refund.caseId != null)
                    StatusBadge(
                      label: 'Kasus #${refund.caseId}',
                      tone: StatusBadgeTone.neutral,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                refund.title,
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '+${CurrencyFormatter.formatIdr(refund.amount)}',
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(
                    color: refund.isReversed ? colors.error : colors.success,
                    decoration: refund.isReversed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
              ),
              if (refund.isReversed) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Dana refund dibalikkan / reversal (disesuaikan)',
                  style: textTheme.caption.copyWith(color: colors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _MetaLine(label: 'Referensi', value: refund.referenceNumber),
              if (refund.orderId != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(label: 'ID Order', value: refund.orderId!),
              ],
              if (refund.warrantyClaimId != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(label: 'ID Klaim', value: refund.warrantyClaimId!),
              ],
              if (hasBreakdown) ...[
                Divider(height: AppSpacing.lg, color: colors.border),
                _MetaLine(
                  label: 'Subtotal Item',
                  value: CurrencyFormatter.formatIdr(
                    refund.productSubtotalIdr ?? 0,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(
                  label: 'Alokasi Ongkir',
                  value: CurrencyFormatter.formatIdr(
                    refund.shippingCustomerIdr ?? 0,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(
                  label: 'Biaya Aplikasi',
                  value: CurrencyFormatter.formatIdr(
                    refund.appFeeAllocatedIdr ?? 0,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Linimasa Proses Finance 06',
                style: textTheme.caption.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _MetaLine(
                label: '1. Pengajuan',
                value: refund.createdAtLabel,
              ),
              const SizedBox(height: AppSpacing.xs),
              _MetaLine(
                label: '2. Pendanaan',
                value: refund.fundedAtLabel ?? 'Menunggu alokasi Finance',
              ),
              const SizedBox(height: AppSpacing.xs),
              _MetaLine(
                label: '3. Dikreditkan',
                value: refund.creditedAtLabel ??
                    (refund.status == SPayRefundStatus.succeeded
                        ? refund.createdAtLabel
                        : 'Menunggu penyelesaian Finance'),
              ),
            ],
          ),
        ),
        if (refund.timelineNotes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Catatan Audit Refund',
            style: textTheme.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final note in refund.timelineNotes) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Expanded(
                  child: Text(
                    note,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.outline(
          label: 'Lihat Klaim',
          icon: PhosphorIconsRegular.shieldCheck,
          onPressed: onOpenWarranty == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  onOpenWarranty!(refund.warrantyClaimId ?? '');
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Lihat Order Asal',
          icon: PhosphorIconsRegular.receipt,
          onPressed: onOpenOrder == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  onOpenOrder!(refund.orderId ?? '');
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.secondary(
          label: 'Lihat Mutasi',
          icon: PhosphorIconsRegular.listBullets,
          onPressed: onOpenMovements == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  onOpenMovements!();
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.primary(
          label: 'Tarik Dana',
          icon: PhosphorIconsBold.bank,
          onPressed: (!canWithdraw || onOpenWithdraw == null)
              ? null
              : () {
                  Navigator.of(context).pop();
                  onOpenWithdraw!();
                },
        ),
      ],
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
