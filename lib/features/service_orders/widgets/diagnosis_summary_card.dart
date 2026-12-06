import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'work_proof_card.dart';

/// Card displaying technician diagnosis findings, work items, spareparts, and cost summary (`CUST-13`).
class DiagnosisSummaryCard extends StatelessWidget {
  const DiagnosisSummaryCard({
    super.key,
    required this.diagnosis,
    this.onReviewDiagnosis,
    this.onChangeSparepartSource,
    this.showReviewActions = true,
  });

  final ServiceOrderDiagnosis diagnosis;
  final VoidCallback? onReviewDiagnosis;
  final VoidCallback? onChangeSparepartSource;
  final bool showReviewActions;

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
                      PhosphorIconsFill.stethoscope,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Hasil Diagnosa & Biaya',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  label: 'Versi v${diagnosis.version}',
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _DiagnosisField(label: 'Temuan Teknisi', value: diagnosis.findings),
          const SizedBox(height: AppSpacing.sm),
          _DiagnosisField(label: 'Akar Masalah', value: diagnosis.rootCause),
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
            Text(
              'Foto Kerusakan Diagnosa',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final label in diagnosis.damagePhotoLabels)
                    SizedBox(
                      width: 132,
                      child: Material(
                        type: MaterialType.transparency,
                        borderRadius: AppRadius.inputAll,
                        child: InkWell(
                          onTap: () => showProofPhotoPreviewSheet(
                            context,
                            stageTag: 'DIAGNOSA',
                            fileName: label,
                          ),
                          borderRadius: AppRadius.inputAll,
                          child: ServioPhotoPreviewArt(
                            label: label,
                            kind: ServioPhotoArtKind.damage,
                            badgeText: 'DIAGNOSA',
                            height: 82,
                            showFooterLabel: true,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          Divider(height: AppSpacing.xl, color: colors.border),
          Text(
            'Rincian Jasa Kerja',
            style: textTheme.caption.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final item in diagnosis.workItems)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _PriceLineRow(
                title: item.title,
                subtitle: '${item.description} (${item.estimatedMinutes} mnt)',
                amountText: CurrencyFormatter.formatIdr(item.price),
              ),
            ),
          if (diagnosis.spareparts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sparepart & Material',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final part in diagnosis.spareparts)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PriceLineRow(
                      title: '${part.name} (x${part.quantity})',
                      subtitle: 'SKU: ${part.sku}',
                      amountText: part.source == SparepartSource.customerOwn
                          ? 'Rp 0'
                          : CurrencyFormatter.formatIdr(part.lineTotal),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StatusBadge(
                      label: part.source.label,
                      tone: part.source == SparepartSource.customerOwn
                          ? StatusBadgeTone.success
                          : part.source == SparepartSource.merchant05a
                          ? StatusBadgeTone.info
                          : StatusBadgeTone.primary,
                      compact: true,
                    ),
                  ],
                ),
              ),
          ],
          Divider(height: AppSpacing.xl, color: colors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Estimasi Diagnosa',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatIdr(diagnosis.totalAmount),
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
            ],
          ),
          if (showReviewActions &&
              (onReviewDiagnosis != null ||
                  onChangeSparepartSource != null)) ...[
            const SizedBox(height: AppSpacing.md),
            if (onReviewDiagnosis != null)
              ServioButton.primary(
                label: 'Tinjau Diagnosa & Biaya',
                icon: PhosphorIconsRegular.clipboardText,
                onPressed: onReviewDiagnosis,
              ),
            if (onChangeSparepartSource != null) ...[
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Ubah Sumber Sparepart',
                icon: PhosphorIconsRegular.package,
                onPressed: onChangeSparepartSource,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _DiagnosisField extends StatelessWidget {
  const _DiagnosisField({required this.label, required this.value});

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

class _PriceLineRow extends StatelessWidget {
  const _PriceLineRow({
    required this.title,
    required this.subtitle,
    required this.amountText,
  });

  final String title;
  final String subtitle;
  final String amountText;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          amountText,
          style: AppTypography.tabularStyle(
            textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
