import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';

/// Opens a full-screen lightbox dialog displaying [ServioPhotoPreviewArt] for [label].
Future<void> showServioPhotoLightbox(
  BuildContext context, {
  required String label,
  required ServioPhotoArtKind kind,
  String? badgeText,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final colors = dialogContext.servioColors;
      final textTheme = dialogContext.servioText;
      return Dialog(
        backgroundColor: colors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: textTheme.bodySecondary.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup Pratinjau',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(PhosphorIconsRegular.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ServioPhotoPreviewArt(
                label: label,
                kind: kind,
                badgeText: badgeText,
                height: 220,
                showFooterLabel: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Interactive visual photo gallery strip supporting [ServioPhotoPreviewArt],
/// full-screen lightbox inspection, camera add, delete, and preset chips.
class WorkerPhotoGalleryField extends StatelessWidget {
  const WorkerPhotoGalleryField({
    super.key,
    required this.title,
    required this.photos,
    required this.kind,
    this.subtitle,
    this.readOnly = false,
    this.presetOptions = const <String>[],
    this.addPrefix = 'foto_lapangan_',
    this.addButtonKey,
    this.addButtonLabel = 'Tambah Foto',
    this.onAddPhoto,
    this.onRemoveAt,
    this.onTogglePreset,
  });

  final String title;
  final String? subtitle;
  final List<String> photos;
  final ServioPhotoArtKind kind;
  final bool readOnly;
  final List<String> presetOptions;
  final String addPrefix;
  final Key? addButtonKey;
  final String addButtonLabel;
  final ValueChanged<String>? onAddPhoto;
  final ValueChanged<int>? onRemoveAt;
  final ValueChanged<String>? onTogglePreset;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final labelStyle = textTheme.bodySecondary.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Text(title, style: labelStyle),
            if (!readOnly && onAddPhoto != null)
              TextButton.icon(
                key: addButtonKey,
                onPressed: () =>
                    onAddPhoto!('$addPrefix${photos.length + 1}.jpg'),
                icon: const Icon(PhosphorIconsRegular.cameraPlus, size: 15),
                label: Text(addButtonLabel),
              ),
          ],
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          Text(
            subtitle!,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (photos.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Belum ada foto terpilih. Tambahkan minimal 1 foto dokumentasi.',
              style: textTheme.caption.copyWith(color: colors.textMuted),
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var index = 0; index < photos.length; index++)
                SizedBox(
                  width: 132,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        children: [
                          InkWell(
                            onTap: () => showServioPhotoLightbox(
                              context,
                              label: photos[index],
                              kind: kind,
                              badgeText: '#${index + 1}',
                            ),
                            borderRadius: AppRadius.inputAll,
                            child: ServioPhotoPreviewArt(
                              label: photos[index],
                              kind: kind,
                              badgeText: '#${index + 1}',
                              height: 76,
                            ),
                          ),
                          if (!readOnly && onRemoveAt != null)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Tooltip(
                                message: 'Hapus Foto',
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    onTap: () => onRemoveAt!(index),
                                    borderRadius: AppRadius.pillAll,
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Align(
                                        alignment: Alignment.topRight,
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            AppSpacing.xs,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(
                                              AppSpacing.xs,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.surfaceCard,
                                              borderRadius: AppRadius.pillAll,
                                              border: Border.all(
                                                color: colors.border,
                                              ),
                                            ),
                                            child: Icon(
                                              PhosphorIconsRegular.trash,
                                              size: 13,
                                              color: colors.error,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        photos[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: () => showServioPhotoLightbox(
                            context,
                            label: photos[index],
                            kind: kind,
                            badgeText: '#${index + 1}',
                          ),
                          borderRadius: AppRadius.inputAll,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: 1,
                              child: Text(
                                'Lihat Penuh',
                                style: textTheme.microLabel.copyWith(
                                  color: colors.primaryBright,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (!readOnly && presetOptions.isNotEmpty && onTogglePreset != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in presetOptions)
                FilterChip(
                  label: Text(preset),
                  selected: photos.contains(preset),
                  onSelected: (_) => onTogglePreset!(preset),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
