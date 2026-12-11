import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';
import '../../service_orders/widgets/diagnosis_review_sections.dart';
import '../../service_orders/widgets/work_proof_card.dart';

/// Full Worker Diagnosis Card + `"Buka Rincian Penuh"` modal.
class WorkerDiagnosisDetailCard extends StatelessWidget {
  const WorkerDiagnosisDetailCard({
    super.key,
    required this.order,
    required this.diagnosis,
  });

  final ServiceOrderModel order;
  final ServiceOrderDiagnosis diagnosis;

  Future<void> _openFullModal(BuildContext context) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Rincian Penuh Diagnosa (v${diagnosis.version})',
      subtitle: '${order.orderNumber} · ${order.serviceTitle}',
      stickyFooter: ServioButton.primary(
        label: 'Tutup Rincian',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DiagnosisFindingsCard(diagnosis: diagnosis),
          const SizedBox(height: AppSpacing.md),
          DiagnosisCostCard(order: order, diagnosis: diagnosis),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final techName = diagnosis.workerName?.trim().isNotEmpty == true
        ? diagnosis.workerName!.trim()
        : (order.workerName ?? 'Teknisi Servio');

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hasil Pemeriksaan & Rincian Biaya',
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                  Text(
                    'Oleh $techName · Versi #${diagnosis.version}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              ServioButton.outline(
                label: 'Buka Rincian Penuh',
                icon: PhosphorIconsRegular.clipboardText,
                isExpanded: false,
                onPressed: () => _openFullModal(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Temuan: ${diagnosis.findings}',
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (diagnosis.rootCause.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Akar Masalah: ${diagnosis.rootCause}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (diagnosis.recommendedActions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Rekomendasi Tindakan:',
              style: textTheme.microLabel.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final action in diagnosis.recommendedActions)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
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
                        style: textTheme.caption.copyWith(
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
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final label in diagnosis.damagePhotoLabels)
                  SizedBox(
                    width: 120,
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
                        height: 74,
                        showFooterLabel: true,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          Divider(height: AppSpacing.lg, color: colors.border),
          for (final item in diagnosis.workItems)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.title} (x${item.quantity})',
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.description.trim().isNotEmpty)
                          Text(
                            item.description,
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    CurrencyFormatter.formatIdr(item.lineTotal),
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          for (final sp in diagnosis.spareparts)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sp.name} (x${sp.quantity})',
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'SKU: ${sp.sku}${sp.specification != null ? ' · ${sp.specification}' : ''} · ${sp.source.shortLabel}',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    sp.source == SparepartSource.customerOwn
                        ? 'Rp 0'
                        : CurrencyFormatter.formatIdr(sp.lineTotal),
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: sp.source == SparepartSource.customerOwn
                            ? colors.success
                            : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Divider(height: AppSpacing.md, color: colors.border),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Total Biaya Pengerjaan:',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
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
          ),
        ],
      ),
    );
  }
}

/// Execution Proof Card with clickable Before–After `ServioPhotoPreviewArt` & test readings.
class WorkerExecutionProofCard extends StatelessWidget {
  const WorkerExecutionProofCard({super.key, required this.proof});

  final ServiceOrderProof proof;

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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Bukti Hasil Pekerjaan & Pengujian',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              StatusBadge(
                label: proof.status.labelId,
                tone: proof.status == ProofReviewStatus.verified
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            proof.summary,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (proof.beforeLabels.isNotEmpty ||
              proof.afterLabels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final label in proof.beforeLabels)
                  SizedBox(
                    width: 120,
                    child: InkWell(
                      onTap: () => showProofPhotoPreviewSheet(
                        context,
                        stageTag: 'BEFORE',
                        fileName: label,
                      ),
                      borderRadius: AppRadius.inputAll,
                      child: ServioPhotoPreviewArt(
                        label: label,
                        kind: ServioPhotoArtKind.before,
                        badgeText: 'BEFORE',
                        height: 74,
                        showFooterLabel: true,
                      ),
                    ),
                  ),
                for (final label in proof.afterLabels)
                  SizedBox(
                    width: 120,
                    child: InkWell(
                      onTap: () => showProofPhotoPreviewSheet(
                        context,
                        stageTag: 'AFTER',
                        fileName: label,
                      ),
                      borderRadius: AppRadius.inputAll,
                      child: ServioPhotoPreviewArt(
                        label: label,
                        kind: ServioPhotoArtKind.after,
                        badgeText: 'AFTER',
                        height: 74,
                        showFooterLabel: true,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (proof.testedParameters.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final param in proof.testedParameters)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      '${param.parameter} (${param.standard})',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      param.value,
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (proof.usedSpareparts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Suku Cadang Terpasang:',
              style: textTheme.microLabel.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final sp in proof.usedSpareparts)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '• ${sp.name} (${sp.quantity}x · ${sp.source.shortLabel})',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Worker-only Financial Summary Card (excludes platform-fee deductions).
class WorkerFinancialSummaryCard extends StatelessWidget {
  const WorkerFinancialSummaryCard({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isPaid =
        order.mainStatus == ServiceOrderMainStatus.completed ||
        order.isExecutionPaid;
    final hasDiagnosis = order.diagnosis != null;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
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
                'Ringkasan Pekerjaan Teknisi',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              StatusBadge(
                label: isPaid ? 'Lunas' : 'Menunggu Penyelesaian',
                tone: isPaid ? StatusBadgeTone.success : StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (hasDiagnosis) ...[
            _MoneyRow(
              label: 'Nilai Jasa Disetujui',
              value: CurrencyFormatter.formatIdr(order.workTotal),
            ),
            _MoneyRow(
              label: 'Nilai Bahan & Sparepart',
              value: CurrencyFormatter.formatIdr(order.sparepartTotal),
            ),
            _MoneyRow(
              label: 'Nilai Jasa & Bahan Disetujui',
              value: CurrencyFormatter.formatIdr(order.executionGrossTotal),
            ),
            Divider(height: AppSpacing.md, color: colors.border),
          ],
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Total Nilai Pengerjaan',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  hasDiagnosis
                      ? CurrencyFormatter.formatIdr(order.executionGrossTotal)
                      : 'Menunggu Pemeriksaan Fisik',
                  style: AppTypography.tabularStyle(
                    textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Pekerjaan resmi ditugaskan oleh Mitra Jasa. Seluruh pencairan hak dan administrasi ditangani terpusat oleh sistem.',
              style: textTheme.microLabel.copyWith(color: colors.primaryBright),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
