import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_portal_models.dart';

/// Read-only Warranty Rework Claim Details & Evidence Lightbox (`WORK-02`).
class WarrantyClaimDetailSheet {
  const WarrantyClaimDetailSheet._();

  static Future<void> show(
    BuildContext context, {
    required WorkerWarrantyReworkModel rework,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Detail Klaim ${rework.caseNumber}',
      subtitle: 'Sumber Order ${rework.orderNumber} · Garansi Rp 0',
      child: _ClaimDetailBody(rework: rework),
    );
  }

  static void showPhotoLightbox(
    BuildContext context,
    String photoLabel, {
    ServioPhotoArtKind kind = ServioPhotoArtKind.damage,
    String title = 'Pratinjau Foto Bukti Klaim',
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
        title: Text(
          title,
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: AppRadius.cardAll,
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 3.0,
                    child: ServioPhotoPreviewArt(
                      label: photoLabel,
                      kind: kind,
                      badgeText: kind == ServioPhotoArtKind.after
                          ? 'Bukti Selesai'
                          : 'Foto Bukti',
                      height: 200,
                      showFooterLabel: true,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Cubit atau geser untuk zoom · $photoLabel',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _ClaimDetailBody extends StatelessWidget {
  const _ClaimDetailBody({required this.rework});

  final WorkerWarrantyReworkModel rework;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final hasCompletion =
        rework.status == WorkerReworkStatus.done ||
        rework.completionNote != null ||
        rework.completionPhoto != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            const StatusBadge(
              label: 'Formulir Pengajuan Garansi Pelanggan',
              icon: PhosphorIconsBold.fileText,
              tone: StatusBadgeTone.primary,
              compact: true,
            ),
            StatusBadge(
              label: rework.status.labelId,
              tone: rework.status == WorkerReworkStatus.done
                  ? StatusBadgeTone.success
                  : StatusBadgeTone.warning,
              compact: true,
            ),
            const StatusBadge(
              label: 'GARANSI RESMI Rp 0',
              tone: StatusBadgeTone.success,
              compact: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          rework.serviceTitle,
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        _DetailSectionCard(
          backgroundColor: colors.surfaceSoft,
          borderColor: colors.border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MetadataRow(label: 'Nomor Kasus', value: rework.caseNumber),
              _MetadataRow(label: 'Order Terkait', value: rework.orderNumber),
              _MetadataRow(
                label: 'Pelanggan',
                value: '${rework.customerName} (${rework.customerPhone})',
              ),
              _MetadataRow(
                label: 'Alamat',
                value: '${rework.addressStreet}, ${rework.cityLabel}',
              ),
              _MetadataRow(
                label: 'Waktu Pengajuan',
                value: rework.submittedDateLabel,
              ),
              _MetadataRow(label: 'Status Klaim', value: rework.claimMainStatus),
              _MetadataRow(
                label: 'Solusi Diminta',
                value: rework.requestedSolution,
                valueColor: colors.info,
              ),
              _MetadataRow(
                label: 'Biaya Pelanggan',
                value: 'Rp0 (Garansi Resmi)',
                valueColor: colors.success,
                isLast: rework.slaDeadlineAtLabel == null,
              ),
              if (rework.slaDeadlineAtLabel != null)
                _MetadataRow(
                  label: 'Batas SLA',
                  value: rework.slaDeadlineAtLabel!,
                  isLast: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DetailSectionCard(
          backgroundColor: colors.warningSubtle,
          borderColor: colors.warning.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'KELUHAN & KRONOLOGI PELANGGAN',
                style: textTheme.microLabel.copyWith(
                  color: colors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _MetadataRow(
                label: 'Gejala / Masalah Utama',
                value: rework.issueReason ?? '-',
              ),
              Text(
                'Kronologi & Penjelasan',
                style: textTheme.microLabel.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  rework.complaintText,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Foto Bukti Kerusakan Pelanggan (${rework.evidencePhotos.length} file)',
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (rework.evidencePhotos.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceCard,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'Pelanggan tidak melampirkan foto kerusakan pada pengajuan klaim ini.',
                    textAlign: TextAlign.center,
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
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
                          width: 96,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ServioPhotoPreviewArt(
                                label: photo,
                                kind: ServioPhotoArtKind.damage,
                                badgeText: 'Bukti',
                                height: 68,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                photo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.microLabel.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DetailSectionCard(
          backgroundColor: colors.skyLight,
          borderColor: colors.border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ARAHAN PENUGASAN PROVIDER (${rework.providerName})',
                style: textTheme.microLabel.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _MetadataRow(label: 'Teknisi Ditugaskan', value: rework.workerName),
              _MetadataRow(
                label: 'Jadwal Kunjungan',
                value: '${rework.scheduleDateLabel} · ${rework.scheduleTimeLabel}',
              ),
              Text(
                'Catatan Instruksi Mitra',
                style: textTheme.microLabel.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  rework.providerInstructions,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasCompletion) ...[
          const SizedBox(height: AppSpacing.md),
          _DetailSectionCard(
            backgroundColor: colors.successSubtle,
            borderColor: colors.success.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.checkCircle,
                      size: 16,
                      color: colors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Bukti Penyelesaian Garansi',
                        style: textTheme.caption.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (rework.completionPhoto != null &&
                    rework.completionPhoto!.isNotEmpty) ...[
                  InkWell(
                    onTap: () => WarrantyClaimDetailSheet.showPhotoLightbox(
                      context,
                      rework.completionPhoto!,
                      kind: ServioPhotoArtKind.after,
                      title: 'Pratinjau Bukti Penyelesaian Garansi',
                    ),
                    borderRadius: AppRadius.inputAll,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ServioPhotoPreviewArt(
                          label: rework.completionPhoto!,
                          kind: ServioPhotoArtKind.after,
                          badgeText: 'Bukti Selesai',
                          height: 112,
                          showFooterLabel: true,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Ketuk untuk perbesar (${rework.completionPhoto!})',
                          style: textTheme.microLabel.copyWith(
                            color: colors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceCard,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan Hasil Servis',
                        style: textTheme.microLabel.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rework.completionNote ??
                            'Pekerjaan garansi selesai dan berfungsi normal.',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Tutup Formulir',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.backgroundColor,
    required this.borderColor,
    required this.child,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isLast = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: valueColor ?? colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
