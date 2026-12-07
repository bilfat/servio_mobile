import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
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
    this.onOpenDetail,
  });

  final WorkerWarrantyReworkModel rework;
  final VoidCallback onAdvanceStatus;
  final VoidCallback onOpenCompleteModal;
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isDone = rework.status == WorkerReworkStatus.done;
    final hasCompletion =
        isDone &&
        (rework.completionPhoto != null || rework.completionNote != null);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: AppRadius.cardAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 540;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const StatusBadge(
                    label: 'PERBAIKAN GARANSI · RP 0',
                    icon: PhosphorIconsFill.shieldCheck,
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
                  _buildOperationalStatusBadge(context),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                rework.serviceTitle,
                maxLines: isWide ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${rework.caseNumber} (Sumber ${rework.orderNumber}) · ${rework.customerName}',
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(color: colors.textSecondary),
                    ),
                  ),
                  Text(
                    'Diajukan: ${rework.submittedDateLabel}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildComplaintSection(context, isWide: true),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _buildInstructionScheduleBox(
                        context,
                        isWide: true,
                      ),
                    ),
                  ],
                )
              else ...[
                _buildComplaintSection(context, isWide: false),
                const SizedBox(height: AppSpacing.xs),
                _buildInstructionScheduleBox(context, isWide: false),
              ],
              if (hasCompletion) ...[
                const SizedBox(height: AppSpacing.xs),
                _buildCompletionReportSection(context),
              ],
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.clock,
                        size: 14,
                        color: colors.primaryBright,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Status Klaim: ${rework.claimMainStatus}',
                          style: AppTypography.tabularStyle(
                            textTheme.microLabel.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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
                      if (!isDone)
                        ServioButton.workerHighContrast(
                          label: _actionLabel(rework.status),
                          icon: rework.status == WorkerReworkStatus.inProgress
                              ? PhosphorIconsBold.uploadSimple
                              : PhosphorIconsBold.arrowRight,
                          isExpanded: false,
                          workerTone:
                              rework.status == WorkerReworkStatus.inProgress
                              ? WorkerButtonTone.success
                              : WorkerButtonTone.primary,
                          onPressed:
                              rework.status == WorkerReworkStatus.inProgress
                              ? onOpenCompleteModal
                              : onAdvanceStatus,
                        ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
        ),
      ),
    );
  }

  Widget _buildOperationalStatusBadge(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (rework.status == WorkerReworkStatus.done) {
      return const StatusBadge(
        label: 'Garansi Tuntas Selesai',
        icon: PhosphorIconsFill.checkCircle,
        tone: StatusBadgeTone.success,
        compact: true,
      );
    }

    if (rework.status == WorkerReworkStatus.otw ||
        rework.status == WorkerReworkStatus.inProgress) {
      final tone = rework.status == WorkerReworkStatus.otw
          ? StatusBadgeTone.info
          : StatusBadgeTone.primary;
      final palette = StatusBadge.resolveToneColors(colors, tone);
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: palette.foreground.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const Key('rework_active_status_dot'),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: palette.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                rework.status.labelId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(color: palette.foreground),
              ),
            ),
          ],
        ),
      );
    }

    return StatusBadge(
      label: rework.status.labelId,
      tone: rework.status == WorkerReworkStatus.assigned
          ? StatusBadgeTone.warning
          : StatusBadgeTone.primary,
      compact: true,
    );
  }

  Widget _buildComplaintSection(
    BuildContext context, {
    required bool isWide,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'KELUHAN PELANGGAN',
                style: textTheme.microLabel.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              StatusBadge(
                label: '${rework.requestedSolution} · Garansi Rp 0',
                tone: StatusBadgeTone.error,
                compact: true,
              ),
            ],
          ),
          if (rework.issueReason != null &&
              rework.issueReason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              rework.issueReason!,
              maxLines: isWide ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 2),
          Text(
            rework.complaintText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (rework.evidencePhotos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${rework.evidencePhotos.length} Foto:',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final photo in rework.evidencePhotos)
                        InkWell(
                          onTap: () => WarrantyClaimDetailSheet.showPhotoLightbox(
                            context,
                            photo,
                            kind: ServioPhotoArtKind.damage,
                            title: 'Pratinjau Foto Bukti Klaim',
                          ),
                          borderRadius: AppRadius.inputAll,
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: ServioPhotoPreviewArt(
                              label: photo,
                              kind: ServioPhotoArtKind.damage,
                              height: 56,
                            ),
                          ),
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

  Widget _buildInstructionScheduleBox(
    BuildContext context, {
    required bool isWide,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.successSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.shieldCheck,
                size: 14,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Biaya Konsumen: Rp0 (Garansi Resmi)',
                  style: textTheme.caption.copyWith(
                    color: colors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsRegular.calendarCheck,
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Jadwal: ${rework.scheduleDateLabel} · ${rework.scheduleTimeLabel}',
                  maxLines: isWide ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsRegular.mapPin,
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${rework.addressStreet}, ${rework.cityLabel}',
                  maxLines: isWide ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Instruksi Provider: ${rework.providerInstructions}',
            maxLines: isWide ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (rework.slaDeadlineAtLabel != null &&
              rework.slaDeadlineAtLabel!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                label: rework.slaDeadlineAtLabel!,
                icon: PhosphorIconsRegular.timer,
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompletionReportSection(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final photo = rework.completionPhoto;
    final note =
        rework.completionNote ??
        'Pekerjaan garansi selesai dikerjakan dan telah diuji bersama pelanggan di lokasi.';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.successSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.success.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.checkCircle,
                    size: 15,
                    color: colors.success,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Laporan & Bukti Pengerjaan Selesai oleh Teknisi',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const StatusBadge(
                label: 'TERCATAT DI SISTEM',
                tone: StatusBadgeTone.success,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (photo != null && photo.isNotEmpty) ...[
                InkWell(
                  onTap: () => WarrantyClaimDetailSheet.showPhotoLightbox(
                    context,
                    photo,
                    kind: ServioPhotoArtKind.after,
                    title: 'Bukti Pengerjaan Selesai',
                  ),
                  borderRadius: AppRadius.inputAll,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: ServioPhotoPreviewArt(
                          label: photo,
                          kind: ServioPhotoArtKind.after,
                          height: 64,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Klik zoom',
                        style: textTheme.microLabel.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceCard,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'Catatan Pengerjaan di Lokasi: $note',
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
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
      WorkerReworkStatus.accepted => 'Berangkat ke Lokasi',
      WorkerReworkStatus.otw => 'Mulai Kerja di Lokasi',
      WorkerReworkStatus.inProgress => 'Selesaikan & Upload Bukti',
      WorkerReworkStatus.done => 'Selesai',
    };
  }
}
