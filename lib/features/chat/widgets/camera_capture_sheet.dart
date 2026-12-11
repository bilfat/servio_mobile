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
import '../../../shared/widgets/status_badge.dart';

/// Camera & gallery capture modal with `image_picker` upload and offline simulation fallback (`CUST-23`).
class CameraCaptureSheet extends StatefulWidget {
  const CameraCaptureSheet({super.key, this.onUploadBytes});

  final Future<String?> Function(List<int> bytes, String fileName)?
  onUploadBytes;

  /// Optional deterministic test hook replacing [ImagePicker.pickImage] for chat media.
  static Future<({List<int> bytes, String name})?> Function(ImageSource source)?
  debugImagePickerOverride;

  static Future<({List<int>? bytes, String? name, bool unsupported})>
  pickImageBytes(ImageSource source) async {
    try {
      final override = debugImagePickerOverride;
      if (override != null) {
        final picked = await override(source);
        if (picked == null) {
          return (bytes: null, name: null, unsupported: false);
        }
        return (bytes: picked.bytes, name: picked.name, unsupported: false);
      }
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null) {
        return (bytes: null, name: null, unsupported: false);
      }
      final bytes = await file.readAsBytes();
      final name = file.name.trim().isNotEmpty
          ? file.name.trim()
          : 'chat_${DateTime.now().millisecondsSinceEpoch}.jpg';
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

  static Future<String?> show(
    BuildContext context, {
    Future<String?> Function(List<int> bytes, String fileName)? onUploadBytes,
  }) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Kamera & Foto Chat',
      subtitle: 'Ambil foto unit, kode kerusakan, atau dokumen pendukung',
      child: CameraCaptureSheet(onUploadBytes: onUploadBytes),
    );
  }

  @override
  State<CameraCaptureSheet> createState() => _CameraCaptureSheetState();
}

class _CameraCaptureSheetState extends State<CameraCaptureSheet> {
  bool _isFrontCamera = false;
  bool _isUploading = false;
  String? _capturedLabel;
  List<int>? _capturedBytes;

  Future<void> _capture(ImageSource source) async {
    if (_isUploading) return;
    final picked = await CameraCaptureSheet.pickImageBytes(source);
    if (!mounted) return;
    if (picked.unsupported) {
      final lens = _isFrontCamera ? 'depan' : 'belakang';
      final ts = DateTime.now().millisecondsSinceEpoch % 10000;
      setState(() {
        _capturedLabel = 'kamera_${lens}_$ts.jpg';
        _capturedBytes = null;
      });
      return;
    }
    if (picked.bytes == null || picked.name == null) return;
    setState(() {
      _capturedLabel = picked.name;
      _capturedBytes = picked.bytes;
    });
  }

  Future<void> _confirmUsePhoto() async {
    final label = _capturedLabel;
    if (label == null || _isUploading) return;
    final bytes = _capturedBytes;
    if (bytes != null && widget.onUploadBytes != null) {
      setState(() => _isUploading = true);
      try {
        final uploaded = await widget.onUploadBytes!(bytes, label);
        if (!mounted) return;
        if (uploaded == null || uploaded.trim().isEmpty) {
          setState(() => _isUploading = false);
          FloatingToast.show(
            context,
            message: 'Gagal mengunggah foto chat. Silakan coba lagi.',
            type: ToastType.error,
          );
          return;
        }
        Navigator.of(context).pop(uploaded.trim());
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() => _isUploading = false);
        FloatingToast.show(
          context,
          message: 'Gagal mengunggah foto chat. Silakan coba lagi.',
          type: ToastType.error,
        );
        return;
      }
    }
    Navigator.of(context).pop(label);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final lensLabel = _isFrontCamera ? 'Kamera Depan' : 'Kamera Belakang';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 148,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(
                    label: lensLabel,
                    tone: StatusBadgeTone.info,
                    compact: true,
                  ),
                  IconButton(
                    onPressed: _isUploading
                        ? null
                        : () => setState(() {
                            _isFrontCamera = !_isFrontCamera;
                            _capturedLabel = null;
                            _capturedBytes = null;
                          }),
                    tooltip: 'Ganti Kamera',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      PhosphorIconsRegular.cameraRotate,
                      size: 22,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
              Icon(
                _capturedLabel != null
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.aperture,
                size: 44,
                color: _capturedLabel != null
                    ? colors.success
                    : colors.primaryBright,
              ),
              Text(
                _capturedLabel ?? 'Siap mengambil foto ($lensLabel)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_capturedLabel == null) ...[
          ServioButton.primary(
            key: const Key('chat_camera_capture_btn'),
            label: 'Ambil Foto',
            icon: PhosphorIconsBold.camera,
            onPressed: () => _capture(ImageSource.camera),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            key: const Key('chat_camera_gallery_btn'),
            label: 'Pilih dari Galeri',
            icon: PhosphorIconsRegular.images,
            onPressed: () => _capture(ImageSource.gallery),
          ),
        ] else ...[
          ServioButton.primary(
            key: const Key('chat_camera_use_btn'),
            label: _isUploading ? 'Mengunggah...' : 'Gunakan Foto',
            icon: PhosphorIconsBold.paperPlaneRight,
            onPressed: _isUploading ? null : _confirmUsePhoto,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Foto Ulang',
            icon: PhosphorIconsRegular.arrowCounterClockwise,
            onPressed: _isUploading
                ? null
                : () => setState(() {
                    _capturedLabel = null;
                    _capturedBytes = null;
                  }),
          ),
        ],
      ],
    );
  }
}

/// Multi-photo documentation & device gallery upload sheet (`CUST-23`).
class ChatGalleryPickerSheet extends StatefulWidget {
  const ChatGalleryPickerSheet({
    super.key,
    required this.samples,
    required this.onUploadBytes,
    this.uploadErrorLabel,
  });

  final List<String> samples;
  final Future<String?> Function(List<int> bytes, String fileName) onUploadBytes;
  final String? Function()? uploadErrorLabel;

  static Future<List<String>?> show(
    BuildContext context, {
    required List<String> samples,
    required Future<String?> Function(List<int> bytes, String fileName)
    onUploadBytes,
    String? Function()? uploadErrorLabel,
  }) {
    return ServioBottomSheet.show<List<String>>(
      context,
      title: 'Pilih Foto Galeri (Multi-Foto)',
      subtitle: 'Pilih 1–3 dokumentasi untuk dikirim sekaligus',
      child: ChatGalleryPickerSheet(
        samples: samples,
        onUploadBytes: onUploadBytes,
        uploadErrorLabel: uploadErrorLabel,
      ),
    );
  }

  @override
  State<ChatGalleryPickerSheet> createState() => _ChatGalleryPickerSheetState();
}

class _ChatGalleryPickerSheetState extends State<ChatGalleryPickerSheet> {
  late final Set<String> _selected = <String>{
    if (widget.samples.isNotEmpty) widget.samples.first,
  };
  bool _isUploadingDevicePhoto = false;

  Future<void> _pickFromDeviceGallery() async {
    if (_isUploadingDevicePhoto) return;
    setState(() => _isUploadingDevicePhoto = true);
    try {
      final picked = await CameraCaptureSheet.pickImageBytes(
        ImageSource.gallery,
      );
      if (!mounted) return;
      if (picked.unsupported) {
        setState(() => _isUploadingDevicePhoto = false);
        FloatingToast.show(
          context,
          message:
              'Galeri perangkat tidak tersedia di lingkungan ini. Pilih dokumentasi di atas.',
          type: ToastType.warning,
        );
        return;
      }
      if (picked.bytes == null || picked.name == null) {
        setState(() => _isUploadingDevicePhoto = false);
        return;
      }
      final uploaded = await widget.onUploadBytes(picked.bytes!, picked.name!);
      if (!mounted) return;
      setState(() => _isUploadingDevicePhoto = false);
      if (uploaded == null || uploaded.trim().isEmpty) {
        FloatingToast.show(
          context,
          message:
              widget.uploadErrorLabel?.call() ??
              'Gagal mengunggah foto galeri. Silakan coba lagi.',
          type: ToastType.error,
        );
        return;
      }
      Navigator.of(context).pop(<String>[uploaded.trim()]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingDevicePhoto = false);
      FloatingToast.show(
        context,
        message: 'Gagal memproses foto galeri. Silakan coba lagi.',
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final sample in widget.samples)
          CheckboxListTile(
            value: _selected.contains(sample),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(sample),
            secondary: SizedBox(
              width: 44,
              height: 44,
              child: ServioPhotoPreviewArt(
                label: sample,
                kind: ServioPhotoArtKind.after,
                height: 44,
              ),
            ),
            onChanged: _isUploadingDevicePhoto
                ? null
                : (checked) {
                    setState(() {
                      if (checked == true) {
                        _selected.add(sample);
                      } else {
                        _selected.remove(sample);
                      }
                    });
                  },
          ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.primary(
          key: const Key('chat_send_multi_photos_btn'),
          label: 'Kirim ${_selected.length} Foto Terpilih',
          icon: PhosphorIconsRegular.images,
          onPressed: (_selected.isEmpty || _isUploadingDevicePhoto)
              ? null
              : () => Navigator.of(context).pop(_selected.toList()),
        ),
        const SizedBox(height: AppSpacing.xs),
        ServioButton.outline(
          key: const Key('chat_pick_device_gallery_btn'),
          label: _isUploadingDevicePhoto
              ? 'Mengunggah Foto...'
              : 'Pilih dari Galeri Perangkat',
          icon: PhosphorIconsRegular.image,
          isLoading: _isUploadingDevicePhoto,
          onPressed: _isUploadingDevicePhoto ? null : _pickFromDeviceGallery,
        ),
      ],
    );
  }
}
