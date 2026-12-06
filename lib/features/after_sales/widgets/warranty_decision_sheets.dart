import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';

/// Read-only certificate & action sheets (`WarrantyCertificateSheet`, `AdditionalEvidenceSheet`, `SolutionDecisionSheet`).
class WarrantyDecisionSheets {
  const WarrantyDecisionSheets._();

  static Future<void> showCertificate(
    BuildContext context, {
    required WarrantyCardModel warranty,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ServioBottomSheet.show<void>(
      context,
      title: 'Sertifikat Garansi Resmi',
      subtitle: '${warranty.orderNumber} · ${warranty.partnerName}',
      stickyFooter: ServioButton.primary(
        label: 'Tutup',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.sky.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  warranty.title,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  warranty.validUntilLabel,
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (warranty.technicianName != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Teknisi: ${warranty.technicianName}',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                if (warranty.diagnosisSummary != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Tindakan asal: ${warranty.diagnosisSummary}',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Ketentuan Perlindungan',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            warranty.termsSummary,
            style: textTheme.bodyPrimary.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  static Future<void> showAdditionalEvidence(
    BuildContext context, {
    required AfterSalesController controller,
    required WarrantyClaimCaseModel claimCase,
  }) {
    final textController = TextEditingController();
    return ServioBottomSheet.show<void>(
      context,
      title: 'Kirim Bukti Tambahan',
      subtitle: claimCase.caseNumber,
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          var includePhoto = false;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ServioTextField(
                controller: textController,
                label: 'Keterangan Tambahan',
                hint: 'Tuliskan detail tambahan untuk tim peninjau...',
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                value: includePhoto,
                contentPadding: EdgeInsets.zero,
                title: const Text('Lampirkan foto bukti tambahan'),
                onChanged: (val) =>
                    setSheetState(() => includePhoto = val ?? false),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.primary(
                label: 'Kirim Bukti',
                icon: PhosphorIconsBold.paperPlaneRight,
                onPressed: () {
                  final res = controller.addAdditionalEvidence(
                    claimCase.id,
                    note: textController.text,
                    photoLabel: includePhoto ? 'bukti_tambahan.jpg' : null,
                  );
                  if (res == null) return;
                  FloatingToast.show(
                    sheetCtx,
                    message: 'Bukti tambahan berhasil dikirim.',
                    type: ToastType.success,
                  );
                  Navigator.of(sheetCtx).pop();
                },
              ),
            ],
          );
        },
      ),
    ).whenComplete(textController.dispose);
  }

  static Future<void> showSolutionDecision(
    BuildContext context, {
    required AfterSalesController controller,
    required WarrantyClaimCaseModel claimCase,
  }) {
    final proposal = claimCase.proposal;
    if (proposal == null) return Future.value();
    final reasonController = TextEditingController();
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ServioBottomSheet.show<void>(
      context,
      title: 'Tawaran Solusi Mitra',
      subtitle: claimCase.caseNumber,
      child: Column(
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
                Text(
                  proposal.proposedSolution.labelId,
                  style: textTheme.h3.copyWith(color: colors.primaryBright),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  proposal.partnerNote,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: reasonController,
            label: 'Catatan Keputusan (Opsional)',
            hint: 'Tuliskan catatan jika menyetujui atau menolak...',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Setujui Tawaran Solusi',
            icon: PhosphorIconsBold.checkCircle,
            onPressed: () {
              controller.decideSolutionProposal(
                claimCase.id,
                accept: true,
                reason: reasonController.text,
              );
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Tolak Tawaran',
            onPressed: () {
              controller.decideSolutionProposal(
                claimCase.id,
                accept: false,
                reason: reasonController.text,
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    ).whenComplete(reasonController.dispose);
  }
}
