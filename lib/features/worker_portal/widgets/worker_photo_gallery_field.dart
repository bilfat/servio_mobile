import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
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
/// full-screen lightbox inspection, camera/gallery upload via `image_picker`, delete, and preset chips.
class WorkerPhotoGalleryField extends StatefulWidget {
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
    this.onUploadBytes,
    this.onRemoveAt,
    this.onTogglePreset,
  });

  /// Optional deterministic test hook replacing [ImagePicker.pickImage].
  static Future<({List<int> bytes, String name})?> Function(ImageSource source)?
  debugImagePickerOverride;

  /// Picks image bytes from [source] via override or [ImagePicker], returning `null` if cancelled
  /// or `({bytes: null, name: null, unsupported: true})` when platform plugin is unavailable.
  static Future<({List<int>? bytes, String? name, bool unsupported})>
  pickImageBytes(ImageSource source) async {
    final override = debugImagePickerOverride;
    if (override != null) {
      final res = await override(source);
      if (res == null) {
        return (bytes: null, name: null, unsupported: false);
      }
      return (bytes: res.bytes, name: res.name, unsupported: false);
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) {
        return (bytes: null, name: null, unsupported: false);
      }
      final bytes = await picked.readAsBytes();
      final name = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg';
      return (bytes: bytes, name: name, unsupported: false);
    } on MissingPluginException {
      return (bytes: null, name: null, unsupported: true);
    } on PlatformException {
      return (bytes: null, name: null, unsupported: true);
    } on StateError {
      return (bytes: null, name: null, unsupported: true);
    } on UnimplementedError {
      return (bytes: null, name: null, unsupported: true);
    } on UnsupportedError {
      return (bytes: null, name: null, unsupported: true);
    }
  }

  /// Opens a Kamera / Galeri picker sheet and returns the picked/uploaded reference.
  static Future<String?> promptAndUploadPhoto(
    BuildContext context, {
    required String fallbackName,
    Future<String?> Function(List<int> bytes, String fileName)? onUploadBytes,
    VoidCallback? onUploadStarted,
    VoidCallback? onUploadFinished,
  }) async {
    final source = await ServioBottomSheet.show<ImageSource>(
      context,
      title: 'Pilih Sumber Foto',
      subtitle: 'Maks. 5 MB · JPG, PNG, atau WEBP',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServioButton.primary(
            key: const Key('photo_source_camera_btn'),
            label: 'Ambil Foto Kamera',
            icon: PhosphorIconsRegular.camera,
            onPressed: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            key: const Key('photo_source_gallery_btn'),
            label: 'Pilih dari Galeri',
            icon: PhosphorIconsRegular.images,
            onPressed: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
        ],
      ),
    );
    if (source == null || !context.mounted) return null;

    final picked = await pickImageBytes(source);
    if (picked.unsupported) {
      return fallbackName;
    }
    if (picked.bytes == null || picked.name == null) {
      return null;
    }
    if (onUploadBytes == null) {
      return picked.name;
    }
    onUploadStarted?.call();
    try {
      final uploaded = await onUploadBytes(picked.bytes!, picked.name!);
      if ((uploaded == null || uploaded.trim().isEmpty) && context.mounted) {
        FloatingToast.show(
          context,
          message: 'Gagal mengunggah foto ke server. Silakan coba lagi.',
          type: ToastType.error,
        );
        return null;
      }
      return uploaded?.trim();
    } finally {
      onUploadFinished?.call();
    }
  }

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
  final Future<String?> Function(List<int> bytes, String fileName)?
  onUploadBytes;
  final ValueChanged<int>? onRemoveAt;
  final ValueChanged<String>? onTogglePreset;

  @override
  State<WorkerPhotoGalleryField> createState() =>
      _WorkerPhotoGalleryFieldState();
}

class _WorkerPhotoGalleryFieldState extends State<WorkerPhotoGalleryField> {
  bool _isUploading = false;

  Future<void> _handleAddTap() async {
    if (_isUploading || widget.onAddPhoto == null) return;
    final fallbackName = '${widget.addPrefix}${widget.photos.length + 1}.jpg';
    final result = await WorkerPhotoGalleryField.promptAndUploadPhoto(
      context,
      fallbackName: fallbackName,
      onUploadBytes: widget.onUploadBytes,
      onUploadStarted: () {
        if (mounted) setState(() => _isUploading = true);
      },
      onUploadFinished: () {
        if (mounted) setState(() => _isUploading = false);
      },
    );
    if (!mounted || result == null || result.isEmpty) return;
    widget.onAddPhoto!(result);
  }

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
            Text(widget.title, style: labelStyle),
            if (!widget.readOnly && widget.onAddPhoto != null)
              TextButton.icon(
                key: widget.addButtonKey,
                onPressed: _isUploading ? null : _handleAddTap,
                icon: _isUploading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(PhosphorIconsRegular.cameraPlus, size: 15),
                label: Text(
                  _isUploading ? 'Mengunggah...' : widget.addButtonLabel,
                ),
              ),
          ],
        ),
        if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
          Text(
            widget.subtitle!,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (widget.photos.isEmpty)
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
              for (var index = 0; index < widget.photos.length; index++)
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
                              label: widget.photos[index],
                              kind: widget.kind,
                              badgeText: '#${index + 1}',
                            ),
                            borderRadius: AppRadius.inputAll,
                            child: ServioPhotoPreviewArt(
                              label: widget.photos[index],
                              kind: widget.kind,
                              badgeText: '#${index + 1}',
                              height: 76,
                            ),
                          ),
                          if (!widget.readOnly && widget.onRemoveAt != null)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Tooltip(
                                message: 'Hapus Foto',
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    onTap: () => widget.onRemoveAt!(index),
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
                        widget.photos[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: () => showServioPhotoLightbox(
                            context,
                            label: widget.photos[index],
                            kind: widget.kind,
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
        if (!widget.readOnly &&
            widget.presetOptions.isNotEmpty &&
            widget.onTogglePreset != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in widget.presetOptions)
                FilterChip(
                  label: Text(preset),
                  selected: widget.photos.contains(preset),
                  onSelected: (_) => widget.onTogglePreset!(preset),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
