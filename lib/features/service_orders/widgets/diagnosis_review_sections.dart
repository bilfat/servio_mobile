import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Read-only findings, root cause, recommendations, and cost breakdown sections for [DiagnosisReviewSheet].
class DiagnosisFindingsCard extends StatelessWidget {
  const DiagnosisFindingsCard({super.key, required this.diagnosis});

  final ServiceOrderDiagnosis diagnosis;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return _SectionBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LabelValue(label: 'Temuan Teknisi', value: diagnosis.findings),
          const SizedBox(height: AppSpacing.sm),
          _LabelValue(label: 'Akar Masalah', value: diagnosis.rootCause),
          if (diagnosis.recommendedActions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Rekomendasi Tindakan',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final action in diagnosis.recommendedActions)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      PhosphorIconsRegular.check,
                      size: 14,
                      color: colors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        action,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (diagnosis.damagePhotoLabels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final photo in diagnosis.damagePhotoLabels)
                  StatusBadge(
                    label: photo,
                    icon: PhosphorIconsRegular.camera,
                    compact: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Itemized labor & sparepart totals card inside [DiagnosisReviewSheet].
class DiagnosisCostCard extends StatelessWidget {
  const DiagnosisCostCard({
    super.key,
    required this.order,
    required this.diagnosis,
  });

  final ServiceOrderModel order;
  final ServiceOrderDiagnosis diagnosis;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return _SectionBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rincian Jasa & Sparepart',
            style: textTheme.caption.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final work in diagnosis.workItems)
            _LineAmountRow(
              title: work.title,
              subtitle: '${work.estimatedMinutes} menit',
              amount: CurrencyFormatter.formatIdr(work.price),
            ),
          for (final part in diagnosis.spareparts)
            _LineAmountRow(
              title: '${part.name} (x${part.quantity})',
              subtitle: part.source.label,
              amount: part.source == SparepartSource.customerOwn
                  ? 'Rp 0'
                  : CurrencyFormatter.formatIdr(part.lineTotal),
              amountColor: part.source == SparepartSource.customerOwn
                  ? colors.success
                  : null,
            ),
          Divider(height: AppSpacing.lg, color: colors.border),
          _LineAmountRow(
            title: 'Total Estimasi Diagnosa',
            amount: CurrencyFormatter.formatIdr(diagnosis.totalAmount),
            isBold: true,
            amountColor: colors.primaryBright,
          ),
          if (order.surveyDeduction > 0)
            _LineAmountRow(
              title: 'Potongan Biaya Survei Terbayar',
              amount: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
              amountColor: colors.success,
            ),
          _LineAmountRow(
            title: 'Sisa Tagihan Pengerjaan',
            amount: CurrencyFormatter.formatIdr(order.remainingExecutionPayable),
            isBold: true,
            amountColor: colors.warning,
          ),
        ],
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  const _SectionBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

class _LabelValue extends StatelessWidget {
  const _LabelValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
        ),
      ],
    );
  }
}

class _LineAmountRow extends StatelessWidget {
  const _LineAmountRow({
    required this.title,
    this.subtitle,
    required this.amount,
    this.isBold = false,
    this.amountColor,
  });

  final String title;
  final String? subtitle;
  final String amount;
  final bool isBold;
  final Color? amountColor;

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                          .copyWith(
                            color: colors.textPrimary,
                            fontWeight: isBold
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            amount,
            style: AppTypography.tabularStyle(
              (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                  .copyWith(
                    color: amountColor ?? colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
