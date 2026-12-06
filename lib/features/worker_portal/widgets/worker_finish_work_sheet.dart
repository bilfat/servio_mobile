import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../service_orders/models/service_order_models.dart';
import 'worker_photo_gallery_field.dart';

/// Completion proof payload validated with mandatory Before & After photos.
class WorkerFinishWorkPayload {
  const WorkerFinishWorkPayload({
    required this.beforePhotos,
    required this.afterPhotos,
    required this.workSummary,
    required this.testResults,
    this.notes = '',
  });

  final List<String> beforePhotos;
  final List<String> afterPhotos;
  final String workSummary;
  final String testResults;
  final String notes;
}

/// Modal collecting Before/After photos, work summary, and technical test results.
class WorkerFinishWorkSheet {
  const WorkerFinishWorkSheet._();

  static Future<WorkerFinishWorkPayload?> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<WorkerFinishWorkPayload>(
      context,
      title: 'Selesaikan Pengerjaan Fisik',
      subtitle: '${order.orderNumber} • ${order.serviceTitle}',
      child: _FinishWorkFormBody(order: order),
    );
  }
}

class _FinishWorkFormBody extends StatefulWidget {
  const _FinishWorkFormBody({required this.order});

  final ServiceOrderModel order;

  @override
  State<_FinishWorkFormBody> createState() => _FinishWorkFormBodyState();
}

class _FinishWorkFormBodyState extends State<_FinishWorkFormBody> {
  static const _beforePresets = <String>[
    'before_kondisi_awal.jpg',
    'before_area_kotor.jpg',
  ];
  static const _afterPresets = <String>[
    'after_unit_normal.jpg',
    'after_uji_dingin_ok.jpg',
  ];

  final TextEditingController _summaryController = TextEditingController();
  final TextEditingController _testResultsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late final List<String> _selectedBefore;
  final List<String> _selectedAfter = <String>[];

  @override
  void initState() {
    super.initState();
    final seeded =
        widget.order.diagnosis?.damagePhotoLabels ?? const <String>[];
    _selectedBefore = <String>[
      if (seeded.isNotEmpty) seeded.first else _beforePresets.first,
    ];
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _testResultsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _togglePhoto(List<String> target, String photo) {
    setState(() {
      if (target.contains(photo)) {
        target.remove(photo);
      } else {
        target.add(photo);
      }
    });
  }

  void _submit() {
    if (_selectedBefore.isEmpty || _selectedAfter.isEmpty) {
      FloatingToast.show(
        context,
        message: 'Wajib pilih minimal 1 Foto Before dan 1 Foto After.',
        type: ToastType.error,
      );
      return;
    }
    if (_summaryController.text.trim().isEmpty ||
        _testResultsController.text.trim().isEmpty) {
      FloatingToast.show(
        context,
        message: 'Ringkasan pengerjaan dan hasil uji fungsi wajib diisi.',
        type: ToastType.error,
      );
      return;
    }

    Navigator.of(context).pop(
      WorkerFinishWorkPayload(
        beforePhotos: List<String>.unmodifiable(_selectedBefore),
        afterPhotos: List<String>.unmodifiable(_selectedAfter),
        workSummary: _summaryController.text.trim(),
        testResults: _testResultsController.text.trim(),
        notes: _notesController.text.trim(),
      ),
    );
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
        WorkerPhotoGalleryField(
          title: 'Foto Kondisi Awal (Before) *',
          photos: _selectedBefore,
          kind: ServioPhotoArtKind.before,
          presetOptions: _beforePresets,
          addPrefix: 'before_kondisi_',
          addButtonKey: const Key('finish_add_before_photo_button'),
          addButtonLabel: 'Tambah Before',
          onAddPhoto: (name) => setState(() => _selectedBefore.add(name)),
          onRemoveAt: (idx) => setState(() => _selectedBefore.removeAt(idx)),
          onTogglePreset: (preset) => _togglePhoto(_selectedBefore, preset),
        ),
        const SizedBox(height: AppSpacing.sm),
        WorkerPhotoGalleryField(
          title: 'Foto Hasil Akhir (After) *',
          photos: _selectedAfter,
          kind: ServioPhotoArtKind.after,
          presetOptions: _afterPresets,
          addPrefix: 'after_hasil_',
          addButtonKey: const Key('finish_add_after_photo_button'),
          addButtonLabel: 'Tambah After',
          onAddPhoto: (name) => setState(() => _selectedAfter.add(name)),
          onRemoveAt: (idx) => setState(() => _selectedAfter.removeAt(idx)),
          onTogglePreset: (preset) => _togglePhoto(_selectedAfter, preset),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Ringkasan Pengerjaan *', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('worker_finish_summary_field'),
          controller: _summaryController,
          hint: 'Contoh: Penggantian kapasitor selesai & unit dibersihkan...',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Hasil Uji Teknis *', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('worker_finish_test_results_field'),
          controller: _testResultsController,
          hint: 'Contoh: Suhu keluar 16.0 C, arus stabil 3.8 A...',
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Catatan Tambahan (Opsional)', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('worker_finish_notes_field'),
          controller: _notesController,
          hint: 'Info tambahan untuk pelanggan...',
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Kirim Bukti Selesai Pengerjaan',
          icon: PhosphorIconsRegular.checkCircle,
          onPressed: _submit,
        ),
      ],
    );
  }
}
