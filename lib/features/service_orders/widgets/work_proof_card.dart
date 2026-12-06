import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Card displaying Before–After proof thumbnails, summary, and tested parameter verification (`CUST-13`).
class WorkProofCard extends StatelessWidget {
  const WorkProofCard({super.key, required this.proof, this.onViewProofScreen});

  final ServiceOrderProof proof;
  final VoidCallback? onViewProofScreen;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final badgeTone = switch (proof.status) {
      ProofReviewStatus.verified => StatusBadgeTone.success,
      ProofReviewStatus.revisionRequested => StatusBadgeTone.warning,
      ProofReviewStatus.pendingReview => StatusBadgeTone.info,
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.camera,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Bukti Pekerjaan & Pengujian',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  label: proof.status.labelId,
                  tone: badgeTone,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            proof.summary,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (proof.beforeLabels.isNotEmpty || proof.afterLabels.isNotEmpty) ...[
            Text(
              'Foto Before – After (Ketuk untuk Perbesar)',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final label in proof.beforeLabels)
                    _ProofThumbnailChip(
                      stageTag: 'BEFORE',
                      fileName: label,
                      tone: StatusBadgeTone.warning,
                      onTap: () => showProofPhotoPreviewSheet(
                        context,
                        stageTag: 'BEFORE',
                        fileName: label,
                      ),
                    ),
                  for (final label in proof.afterLabels)
                    _ProofThumbnailChip(
                      stageTag: 'AFTER',
                      fileName: label,
                      tone: StatusBadgeTone.success,
                      onTap: () => showProofPhotoPreviewSheet(
                        context,
                        stageTag: 'AFTER',
                        fileName: label,
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (proof.testedParameters.isNotEmpty) ...[
            Divider(height: AppSpacing.xl, color: colors.border),
            Text(
              'Parameter Pengujian Kualitas',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final param in proof.testedParameters)
              _TestedParameterRow(param: param),
          ],
          if (proof.sopChecked.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${proof.sopChecked.length} Checklist SOP K3 & Kualitas Terpenuhi',
              style: textTheme.caption.copyWith(
                color: colors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (onViewProofScreen != null) ...[
            const SizedBox(height: AppSpacing.md),
            ServioButton.outline(
              label: 'Tinjau Bukti Lengkap',
              icon: PhosphorIconsRegular.images,
              onPressed: onViewProofScreen,
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens a quick preview modal bottom sheet for a Before/After proof photo label.
Future<void> showProofPhotoPreviewSheet(
  BuildContext context, {
  required String stageTag,
  required String fileName,
}) {
  final colors = context.servioColors;
  final textTheme = context.servioText;

  return ServioBottomSheet.show<void>(
    context,
    title: 'Pratinjau Foto Bukti',
    subtitle: '$stageTag · $fileName',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          height: 200,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                PhosphorIconsFill.image,
                size: 48,
                color: colors.primaryBright,
              ),
              const SizedBox(height: AppSpacing.sm),
              StatusBadge(
                label: stageTag,
                tone: stageTag == 'AFTER'
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: AppSpacing.screenHorizontal,
                child: Text(
                  fileName,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProofThumbnailChip extends StatelessWidget {
  const _ProofThumbnailChip({
    required this.stageTag,
    required this.fileName,
    required this.tone,
    required this.onTap,
  });

  final String stageTag;
  final String fileName;
  final StatusBadgeTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, tone);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 136),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: () {
              AppMotion.lightHaptic();
              onTap();
            },
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: palette.background,
                      borderRadius: AppRadius.xsAll,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsFill.image,
                      size: 16,
                      color: palette.foreground,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          stageTag,
                          style: textTheme.microLabel.copyWith(
                            color: palette.foreground,
                          ),
                        ),
                        Text(
                          fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TestedParameterRow extends StatelessWidget {
  const _TestedParameterRow({required this.param});

  final ProofTestedParameter param;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            param.passed
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsFill.warningCircle,
            size: 18,
            color: param.passed ? colors.success : colors.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  param.parameter,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Standar: ${param.standard}',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            param.value,
            style: textTheme.caption.copyWith(
              color: colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
