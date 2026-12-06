import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/status_badge.dart';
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

  static void showPhotoLightbox(BuildContext context, String photoLabel) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        title: const Text('Pratinjau Foto Bukti Klaim'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.cardAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PhosphorIconsFill.camera,
                    size: 40,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    photoLabel,
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            StatusBadge(
              label: rework.status.labelId,
              tone: StatusBadgeTone.warning,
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
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Pelanggan: ${rework.customerName} (${rework.customerPhone})',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
        Text(
          'Alamat: ${rework.addressStreet}, ${rework.cityLabel}',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Keluhan Pelanggan',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          rework.complaintText,
          style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Instruksi Bengkel Induk (${rework.providerName})',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          rework.providerInstructions,
          style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
        ),
        if (rework.evidencePhotos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Foto Bukti Pelanggan (Ketuk untuk Zoom)',
            style: textTheme.caption.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final photo in rework.evidencePhotos)
                ActionChip(
                  avatar: Icon(
                    PhosphorIconsRegular.magnifyingGlassPlus,
                    size: 16,
                    color: colors.primaryBright,
                  ),
                  label: Text(photo),
                  onPressed: () =>
                      WarrantyClaimDetailSheet.showPhotoLightbox(context, photo),
                ),
            ],
          ),
        ],
        if (rework.completionNote != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Bukti Penyelesaian Teknisi',
            style: textTheme.caption.copyWith(
              color: colors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${rework.completionPhoto ?? '-'} · ${rework.completionNote}',
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ],
      ],
    );
  }
}
