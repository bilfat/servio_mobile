import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_portal_models.dart';
import 'warranty_claim_detail_sheet.dart';

/// Warranty Rework (Rp 0) task card rendered above regular 05B cards in `/worker/jobs` (`WORK-02`).
class WorkerWarrantyReworkCard extends StatelessWidget {
  const WorkerWarrantyReworkCard({
    super.key,
    required this.rework,
    required this.onAdvanceStatus,
    required this.onOpenCompleteModal,
  });

  final WorkerWarrantyReworkModel rework;
  final VoidCallback onAdvanceStatus;
  final VoidCallback onOpenCompleteModal;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const StatusBadge(
                  label: 'GARANSI RESMI Rp 0 · REWORK',
                  icon: PhosphorIconsFill.shieldCheck,
                  tone: StatusBadgeTone.warning,
                  compact: true,
                ),
                StatusBadge(
                  label: rework.status.labelId,
                  tone: rework.status == WorkerReworkStatus.done
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.primary,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            rework.serviceTitle,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            '${rework.caseNumber} (Sumber ${rework.orderNumber}) · ${rework.customerName}',
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            rework.complaintText,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (rework.evidencePhotos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final photo in rework.evidencePhotos)
                  ActionChip(
                    avatar: Icon(
                      PhosphorIconsRegular.image,
                      size: 14,
                      color: colors.primaryBright,
                    ),
                    label: Text(photo),
                    onPressed: () =>
                        WarrantyClaimDetailSheet.showPhotoLightbox(
                          context,
                          photo,
                        ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Instruksi Provider: ${rework.providerInstructions}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ServioButton.outline(
                label: 'Detail Klaim',
                icon: PhosphorIconsRegular.fileText,
                isExpanded: false,
                onPressed: () => WarrantyClaimDetailSheet.show(
                  context,
                  rework: rework,
                ),
              ),
              if (rework.status != WorkerReworkStatus.done)
                ServioButton.workerHighContrast(
                  label: _actionLabel(rework.status),
                  icon: rework.status == WorkerReworkStatus.inProgress
                      ? PhosphorIconsBold.uploadSimple
                      : PhosphorIconsBold.arrowRight,
                  isExpanded: false,
                  workerTone: rework.status == WorkerReworkStatus.inProgress
                      ? WorkerButtonTone.success
                      : WorkerButtonTone.primary,
                  onPressed: rework.status == WorkerReworkStatus.inProgress
                      ? onOpenCompleteModal
                      : onAdvanceStatus,
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _actionLabel(WorkerReworkStatus status) {
    return switch (status) {
      WorkerReworkStatus.assigned => 'Terima Tugas Garansi',
      WorkerReworkStatus.accepted => 'Berangkat (OTW)',
      WorkerReworkStatus.otw => 'Mulai Kerja di Lokasi',
      WorkerReworkStatus.inProgress => 'Selesaikan & Upload Bukti',
      WorkerReworkStatus.done => 'Selesai',
    };
  }
}

