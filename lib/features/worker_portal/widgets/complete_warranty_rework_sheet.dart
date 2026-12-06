import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/worker_portal_models.dart';

typedef ReworkCompletionPayload = ({String? photo, String note});

/// Warranty rework completion report bottom sheet (`WORK-02`).
class CompleteWarrantyReworkSheet {
  const CompleteWarrantyReworkSheet._();

  static Future<ReworkCompletionPayload?> show(
    BuildContext context, {
    required String caseNumber,
  }) {
    return ServioBottomSheet.show<ReworkCompletionPayload>(
      context,
      title: 'Laporan Selesai Garansi $caseNumber',
      subtitle: 'Unggah bukti pengerjaan ulang (Rp 0) dan catatan verifikasi',
      child: const _CompleteWarrantyReworkForm(),
    );
  }
}

class _CompleteWarrantyReworkForm extends StatefulWidget {
  const _CompleteWarrantyReworkForm();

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
  String? _noteError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _noteController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _noteError = 'Catatan penyelesaian garansi wajib diisi.');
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
        Text(
          'Pilih Foto Bukti Hasil Garansi *',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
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
                onTap: () => setState(() => _selectedPhoto = preset),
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
                      Text(
                        preset,
                        style: textTheme.microLabel.copyWith(
                          color: _selectedPhoto == preset
                              ? colors.primaryBright
                              : colors.textSecondary,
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
          label: 'Catatan Penyelesaian Garansi *',
          errorText: _noteError,
          maxLines: 3,
          onChanged: (_) {
            if (_noteError != null) setState(() => _noteError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Kirim Laporan Selesai Garansi',
          icon: PhosphorIconsBold.checkCircle,
          workerTone: WorkerButtonTone.success,
          onPressed: _submit,
        ),
      ],
    );
  }
}
