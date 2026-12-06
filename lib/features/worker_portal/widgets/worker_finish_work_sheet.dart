import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

typedef WorkerFinishWorkPayload = ({
  List<String> beforePhotos,
  List<String> afterPhotos,
  String workSummary,
  String testResults,
  String notes,
});

/// Work Completion & Mandatory Before/After Photo Sheet (`WORK-03`).
class WorkerFinishWorkSheet {
  const WorkerFinishWorkSheet._();

  static Future<WorkerFinishWorkPayload?> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<WorkerFinishWorkPayload>(
      context,
      title: 'Selesaikan Pengerjaan Fisik',
      subtitle: 'Wajib unggah min. 1 foto Before & 1 foto After',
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
  static const List<String> _beforePresets = [
    'before_kondisi_awal.jpg',
    'before_tekanan_rendah.jpg',
  ];
  static const List<String> _afterPresets = [
    'after_unit_normal.jpg',
    'after_area_bersih.jpg',
  ];

  final TextEditingController _summaryController = TextEditingController();
  final TextEditingController _testResultsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late final List<String> _selectedBefore;
  final List<String> _selectedAfter = <String>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    final seeded = widget.order.diagnosis?.damagePhotoLabels ?? const <String>[];
    _selectedBefore = List<String>.of(seeded);
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _testResultsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_selectedBefore.isEmpty) {
      setState(() => _error = 'Pilih minimal 1 foto BEFORE pengerjaan.');
      return;
    }
    if (_selectedAfter.isEmpty) {
      setState(() => _error = 'Pilih minimal 1 foto AFTER sesudah pengerjaan.');
      return;
    }
    if (_summaryController.text.trim().isEmpty ||
        _testResultsController.text.trim().isEmpty) {
      setState(
        () => _error = 'Ringkasan pekerjaan dan hasil uji wajib diisi.',
      );
      return;
    }
    Navigator.of(context).pop((
      beforePhotos: List<String>.unmodifiable(_selectedBefore),
      afterPhotos: List<String>.unmodifiable(_selectedAfter),
      workSummary: _summaryController.text.trim(),
      testResults: _testResultsController.text.trim(),
      notes: _notesController.text.trim(),
    ));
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
          'Foto Sebelum Pengerjaan (BEFORE) *',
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
            for (final photo in {..._beforePresets, ..._selectedBefore})
              FilterChip(
                label: Text(photo),
                selected: _selectedBefore.contains(photo),
                onSelected: (selected) => setState(() {
                  _error = null;
                  if (selected) {
                    if (!_selectedBefore.contains(photo)) {
                      _selectedBefore.add(photo);
                    }
                  } else {
                    _selectedBefore.remove(photo);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Foto Sesudah Pengerjaan (AFTER) *',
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
            for (final photo in _afterPresets)
              FilterChip(
                label: Text(photo),
                selected: _selectedAfter.contains(photo),
                onSelected: (selected) => setState(() {
                  _error = null;
                  if (selected) {
                    _selectedAfter.add(photo);
                  } else {
                    _selectedAfter.remove(photo);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('worker_finish_summary_field'),
          controller: _summaryController,
          label: 'Ringkasan Pengerjaan (Work Summary) *',
          hint: 'Jelaskan langkah perbaikan dan komponen yang diganti',
          maxLines: 2,
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_finish_test_results_field'),
          controller: _testResultsController,
          label: 'Hasil Uji & Pengukuran (Test Results) *',
          hint: 'Contoh: Suhu keluar 13.4°C, tekanan 145 PSI, 0 bocor',
          maxLines: 2,
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_finish_notes_field'),
          controller: _notesController,
          label: 'Catatan Tambahan (Opsional)',
          hint: 'Saran pemeliharaan rutin untuk pelanggan',
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(_error!, style: textTheme.caption.copyWith(color: colors.error)),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Kirim Bukti Selesai Pengerjaan',
          icon: PhosphorIconsBold.checkCircle,
          workerTone: WorkerButtonTone.success,
          onPressed: _submit,
        ),
      ],
    );
  }
}

