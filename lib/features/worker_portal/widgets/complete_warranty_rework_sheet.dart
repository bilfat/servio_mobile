import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/worker_portal_models.dart';
import 'warranty_claim_detail_sheet.dart';
import 'worker_photo_gallery_field.dart';

typedef ReworkCompletionPayload = ({String? photo, String note});

/// Warranty rework completion report bottom sheet (`WORK-02`).
class CompleteWarrantyReworkSheet {
  const CompleteWarrantyReworkSheet._();

  static Future<ReworkCompletionPayload?> show(
    BuildContext context, {
    required String caseNumber,
    String? serviceTitle,
    String? customerName,
    Future<String?> Function(List<int> bytes, String fileName, String purpose)?
    onUploadPhoto,
  }) {
    final titlePart = serviceTitle?.trim().isNotEmpty == true
        ? serviceTitle!.trim()
        : 'Perbaikan Garansi';
    final customerPart = customerName?.trim().isNotEmpty == true
        ? ' · ${customerName!.trim()}'
        : '';

    return ServioBottomSheet.show<ReworkCompletionPayload>(
      context,
      title: 'Laporan Selesai Garansi $caseNumber',
      subtitle: '$caseNumber · $titlePart$customerPart',
      child: _CompleteWarrantyReworkForm(onUploadPhoto: onUploadPhoto),
    );
  }
}

class _CompleteWarrantyReworkForm extends StatefulWidget {
  const _CompleteWarrantyReworkForm({this.onUploadPhoto});

  final Future<String?> Function(
    List<int> bytes,
    String fileName,
    String purpose,
  )?
  onUploadPhoto;

  @override
  State<_CompleteWarrantyReworkForm> createState() =>
      _CompleteWarrantyReworkFormState();
}

class _CompleteWarrantyReworkFormState
    extends State<_CompleteWarrantyReworkForm> {
  final TextEditingController _noteController = TextEditingController(
    text:
        'Pekerjaan garansi telah selesai dilakukan dan diuji coba bersama pelanggan di lokasi.',
  );
  String? _selectedPhoto = WorkerFormPresets.reworkPhotoPresets.first;
  String? _photoError;
  String? _noteError;
  bool _isUploadingPhoto = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickRealPhoto() async {
    if (_isUploadingPhoto) return;
    final uploaded = await WorkerPhotoGalleryField.promptAndUploadPhoto(
      context,
      fallbackName: WorkerFormPresets.reworkPhotoPresets.first,
      onUploadBytes: widget.onUploadPhoto == null
          ? null
          : (bytes, name) => widget.onUploadPhoto!(bytes, name, 'WARRANTY'),
      onUploadStarted: () {
        if (mounted) setState(() => _isUploadingPhoto = true);
      },
      onUploadFinished: () {
        if (mounted) setState(() => _isUploadingPhoto = false);
      },
    );
    if (!mounted || uploaded == null || uploaded.isEmpty) return;
    _selectPhoto(uploaded);
  }

  void _selectPhoto(String preset) {
    setState(() {
      _selectedPhoto = preset;
      _photoError = null;
    });
  }

  void _clearPhoto() {
    setState(() {
      _selectedPhoto = null;
      _photoError = null;
    });
  }

  void _submit() {
    final trimmed = _noteController.text.trim();
    final hasPhoto = _selectedPhoto != null && _selectedPhoto!.trim().isNotEmpty;
    if (!hasPhoto || trimmed.isEmpty) {
      setState(() {
        _photoError = hasPhoto
            ? null
            : 'Foto bukti penyelesaian garansi wajib dipilih.';
        _noteError = trimmed.isEmpty
            ? 'Catatan penyelesaian garansi wajib diisi.'
            : null;
      });
      return;
    }
    Navigator.of(context).pop((photo: _selectedPhoto, note: trimmed));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.checkCircle,
                size: 18,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Konfirmasi Penyelesaian Bebas Biaya (Rp0)',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pilih bukti foto hasil perbaikan dan catatan teknisi. Penyelesaian garansi bebas biaya tambahan (Rp 0) bagi pelanggan.',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Foto Bukti Penyelesaian Servis *',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_selectedPhoto != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ServioPhotoPreviewArt(
                  label: _selectedPhoto!,
                  kind: ServioPhotoArtKind.after,
                  badgeText: 'Pratinjau Bukti',
                  height: 144,
                  showFooterLabel: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ServioButton.outline(
                      key: const Key('rework_upload_real_photo_btn'),
                      label: _isUploadingPhoto
                          ? 'Mengunggah...'
                          : 'Kamera / Galeri',
                      icon: PhosphorIconsRegular.cameraPlus,
                      isExpanded: false,
                      onPressed: _isUploadingPhoto ? null : _pickRealPhoto,
                    ),
                    ServioButton.outline(
                      label: 'Lihat Penuh',
                      icon: PhosphorIconsRegular.eye,
                      isExpanded: false,
                      onPressed: () =>
                          WarrantyClaimDetailSheet.showPhotoLightbox(
                            context,
                            _selectedPhoto!,
                            kind: ServioPhotoArtKind.after,
                            title: 'Pratinjau Bukti Penyelesaian',
                          ),
                    ),
                    ServioButton.secondary(
                      label: 'Hapus Foto',
                      icon: PhosphorIconsRegular.trash,
                      isExpanded: false,
                      onPressed: _clearPhoto,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ] else ...[
          InkWell(
            key: const Key('rework_upload_real_photo_btn'),
            onTap: _isUploadingPhoto ? null : _pickRealPhoto,
            borderRadius: AppRadius.cardAll,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.cardAll,
                border: Border.all(
                  color: _photoError != null
                      ? colors.error
                      : colors.primaryBright.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    PhosphorIconsBold.uploadSimple,
                    size: 24,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Ketuk untuk Lampirkan Simulasi Foto Bukti',
                    textAlign: TextAlign.center,
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Atau pilih salah satu preset foto hasil servis di bawah',
                    textAlign: TextAlign.center,
                    style: textTheme.microLabel.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_photoError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _photoError!,
            style: textTheme.microLabel.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Preset Foto Cepat:',
          style: textTheme.microLabel.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in WorkerFormPresets.reworkPhotoPresets)
              InkWell(
                onTap: () => _selectPhoto(preset),
                borderRadius: AppRadius.pillAll,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedPhoto == preset
                        ? colors.skyLight
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: _selectedPhoto == preset
                          ? colors.primaryBright
                          : colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.image,
                        size: 14,
                        color: _selectedPhoto == preset
                            ? colors.primaryBright
                            : colors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          preset,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.microLabel.copyWith(
                            color: _selectedPhoto == preset
                                ? colors.primaryBright
                                : colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('rework_completion_note_field'),
          controller: _noteController,
          label: 'Catatan Pengerjaan Teknisi *',
          errorText: _noteError,
          maxLines: 3,
          onChanged: (_) {
            if (_noteError != null) setState(() => _noteError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.end,
          children: [
            ServioButton.outline(
              label: 'Batal',
              isExpanded: false,
              onPressed: () => Navigator.of(context).pop(),
            ),
            ServioButton.workerHighContrast(
              label: 'Kirim Laporan Selesai Garansi',
              icon: PhosphorIconsBold.checkCircle,
              isExpanded: false,
              workerTone: WorkerButtonTone.success,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
