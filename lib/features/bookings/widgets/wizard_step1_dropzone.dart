import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../models/booking_wizard_state.dart';

/// Simulated UploadDropzone for Step 1 enforcing 5-file and 10 MB limits (`CUST-11`).
class SimulatedUploadDropzone extends StatelessWidget {
  const SimulatedUploadDropzone({
    super.key,
    required this.attachments,
    required this.attachmentError,
    required this.onAddQuickPhoto,
    required this.onAddQuickVideo,
    required this.onOpenPickerSheet,
    required this.onRemoveAttachment,
  });

  final List<BookingAttachment> attachments;
  final String? attachmentError;
  final VoidCallback onAddQuickPhoto;
  final VoidCallback onAddQuickVideo;
  final VoidCallback onOpenPickerSheet;
  final ValueChanged<String> onRemoveAttachment;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isFull = attachments.length >= BookingWizardState.maxAttachments;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: attachmentError != null ? colors.error : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Upload Lampiran Foto / Video',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isFull ? colors.warningSubtle : colors.surfaceSoft,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: isFull ? colors.warning : colors.border,
                  ),
                ),
                child: Text(
                  '${attachments.length} / ${BookingWizardState.maxAttachments}',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: isFull ? colors.warning : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Lampirkan foto atau video kondisi unit untuk mempercepat diagnosa teknisi.',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _DropzoneActionChip(
                buttonKey: const ValueKey('wizard_add_photo_btn'),
                icon: PhosphorIconsRegular.camera,
                label: '+ Foto (JPG/PNG)',
                onTap: onAddQuickPhoto,
              ),
              _DropzoneActionChip(
                buttonKey: const ValueKey('wizard_add_video_btn'),
                icon: PhosphorIconsRegular.videoCamera,
                label: '+ Video (MP4)',
                onTap: onAddQuickVideo,
              ),
              _DropzoneActionChip(
                buttonKey: const ValueKey('wizard_open_media_picker_btn'),
                icon: PhosphorIconsRegular.folderOpen,
                label: 'Pilih File',
                onTap: onOpenPickerSheet,
              ),
            ],
          ),
          if (attachmentError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.xsAll,
                border: Border.all(color: colors.error),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.warningCircle,
                    size: 16,
                    color: colors.error,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      attachmentError!,
                      style: textTheme.caption.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (attachments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final file in attachments)
              _AttachmentRowTile(
                file: file,
                onRemove: () => onRemoveAttachment(file.id),
              ),
          ],
        ],
      ),
    );
  }
}

class _DropzoneActionChip extends StatelessWidget {
  const _DropzoneActionChip({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: colors.surfaceCard,
        borderRadius: AppRadius.inputAll,
        child: InkWell(
          key: buttonKey,
          onTap: onTap,
          borderRadius: AppRadius.inputAll,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: colors.primaryBright),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentRowTile extends StatelessWidget {
  const _AttachmentRowTile({required this.file, required this.onRemove});

  final BookingAttachment file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: ServioPhotoPreviewArt(
              label: file.fileName,
              kind: file.isVideo
                  ? ServioPhotoArtKind.damage
                  : ServioPhotoArtKind.before,
              height: 44,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${file.extensionBadge} • ${file.formattedSize}',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(color: colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: 'Hapus lampiran',
            icon: Icon(
              PhosphorIconsRegular.trash,
              size: 18,
              color: colors.error,
            ),
          ),
        ],
      ),
    );
  }
}
