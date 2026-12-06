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

/// Bottom sheet displaying detailed source, status, and timeline for an S-Pay refund (`CUST-21`).
class RefundDetailSheet extends StatelessWidget {
  const RefundDetailSheet({
    super.key,
    required this.refund,
    this.onOpenOrder,
    this.onOpenWarranty,
  });

  final SPayRefundItem refund;
  final ValueChanged<String>? onOpenOrder;
  final ValueChanged<String>? onOpenWarranty;

  static Future<void> show(
    BuildContext context, {
    required SPayRefundItem refund,
    ValueChanged<String>? onOpenOrder,
    ValueChanged<String>? onOpenWarranty,
  }) {
    final hasOrder = refund.orderId != null && onOpenOrder != null;
    final hasWarranty =
        refund.warrantyClaimId != null && onOpenWarranty != null;

    Widget? footer;
    if (hasOrder) {
      footer = ServioButton.outline(
        label: 'Lihat Detail Order',
        icon: PhosphorIconsRegular.receipt,
        onPressed: () {
          Navigator.of(context).pop();
          onOpenOrder(refund.orderId!);
        },
      );
    } else if (hasWarranty) {
      footer = ServioButton.outline(
        label: 'Lihat Klaim Garansi',
        icon: PhosphorIconsRegular.shieldCheck,
        onPressed: () {
          Navigator.of(context).pop();
          onOpenWarranty(refund.warrantyClaimId!);
        },
      );
    }

    return ServioBottomSheet.show<void>(
      context,
      title: 'Detail Pengembalian Dana',
      subtitle: refund.referenceNumber,
      stickyFooter: footer,
      child: RefundDetailSheet(
        refund: refund,
        onOpenOrder: onOpenOrder,
        onOpenWarranty: onOpenWarranty,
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      refund.title,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(
                    label: refund.status.labelId,
                    tone: tone,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                CurrencyFormatter.formatIdr(refund.amount),
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(color: colors.success),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _MetaLine(label: 'Sumber', value: refund.source.labelId),
              const SizedBox(height: AppSpacing.xs),
              _MetaLine(label: 'Waktu', value: refund.createdAtLabel),
              if (refund.orderId != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(label: 'ID Order', value: refund.orderId!),
              ],
              if (refund.warrantyClaimId != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _MetaLine(label: 'ID Klaim', value: refund.warrantyClaimId!),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Linimasa Proses Refund',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < refund.timelineNotes.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: i == refund.timelineNotes.length - 1
                      ? colors.success
                      : colors.primaryBright,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  refund.timelineNotes[i],
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (i < refund.timelineNotes.length - 1)
            const SizedBox(height: AppSpacing.sm),
        ],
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
          width: 88,
          child: Text(
            label,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
