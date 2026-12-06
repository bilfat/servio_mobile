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
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';
import '../widgets/worker_sparepart_station_tabs.dart';

/// Material usage & 7-tab Sparepart Station screen (`/worker/jobs/:id/materials`).
class WorkerMaterialsScreen extends StatefulWidget {
  const WorkerMaterialsScreen({
    super.key,
    required this.jobId,
    required this.controller,
  });

  final String jobId;
  final WorkerPortalController controller;

  @override
  State<WorkerMaterialsScreen> createState() => _WorkerMaterialsScreenState();
}

class _WorkerMaterialsScreenState extends State<WorkerMaterialsScreen> {
  WorkerSparepartStationTab _activeTab = WorkerSparepartStationTab.overview;

  Future<void> _openAddModal() async {
    final result = await ServioBottomSheet.show<
      ({
        String name,
        int qty,
        WorkerMaterialStatus status,
        String barcodeNew,
        String serialOld,
      })
    >(
      context,
      title: 'Tambah Material / Sparepart',
      subtitle: 'Catat barcode part baru dan serial komponen lama (retur)',
      child: const _AddMaterialForm(),
    );
    if (result == null || !mounted) return;
    widget.controller.addMaterialItem(
      jobId: widget.jobId,
      name: result.name,
      quantity: result.qty,
      status: result.status,
      barcodeNew: result.barcodeNew,
      serialOld: result.serialOld,
    );
    FloatingToast.show(
      context,
      message: 'Material "${result.name}" ditambahkan ke log.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Stasiun Material & Sparepart'),
        actions: [
          IconButton(
            key: const Key('materials_add_button'),
            tooltip: 'Tambah Material',
            onPressed: _openAddModal,
            icon: const Icon(PhosphorIconsRegular.plusCircle),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final job = widget.controller.findJobById(widget.jobId);
          final items = widget.controller.materialsForJob(widget.jobId);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              WorkerSparepartStationTabs(
                jobId: widget.jobId,
                controller: widget.controller,
                activeTab: _activeTab,
                order: job,
                onTabChanged: (tab) => setState(() => _activeTab = tab),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daftar Material & Barcode (${items.length})',
                      style: textTheme.h3,
                    ),
                  ),
                  ServioButton.outline(
                    label: 'Tambah',
                    isExpanded: false,
                    icon: PhosphorIconsRegular.plus,
                    onPressed: _openAddModal,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in items)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceCard,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.name} (${item.quantity}x)',
                              style: textTheme.bodySecondary.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          StatusBadge(
                            label: item.status.labelId,
                            tone: item.status == WorkerMaterialStatus.used
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.warning,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Barcode Baru: ${item.barcodeNew.isEmpty ? '-' : item.barcodeNew} • Serial Lama: ${item.serialOld.isEmpty ? '-' : item.serialOld}',
                        style: textTheme.caption.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: ServioButton.outline(
                              label: item.status == WorkerMaterialStatus.used
                                  ? 'Tandai Retur'
                                  : 'Tandai Terpasang',
                              onPressed: () =>
                                  widget.controller.toggleMaterialStatus(item.id),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          ServioButton.outline(
                            label: 'Hapus',
                            isExpanded: false,
                            onPressed: () =>
                                widget.controller.removeMaterialItem(item.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.workerHighContrast(
                label: 'Simpan Laporan Material Bengkel',
                icon: PhosphorIconsRegular.floppyDisk,
                onPressed: () {
                  FloatingToast.show(
                    context,
                    message:
                        'Laporan material & barcode sparepart tersimpan (${items.length} item).',
                    type: ToastType.success,
                  );
                  Navigator.of(context).maybePop();
                },
              ),
            ],
            ),
          );
        },
      ),
    );
  }
}

class _AddMaterialForm extends StatefulWidget {
  const _AddMaterialForm();

  @override
  State<_AddMaterialForm> createState() => _AddMaterialFormState();
}

class _AddMaterialFormState extends State<_AddMaterialForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _serialOldController = TextEditingController();
  WorkerMaterialStatus _status = WorkerMaterialStatus.used;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _barcodeController.dispose();
    _serialOldController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    if (name.length < 3 || qty < 1) {
      setState(() => _error = 'Nama material minimal 3 huruf & qty >= 1.');
      return;
    }
    Navigator.of(context).pop((
      name: name,
      qty: qty,
      status: _status,
      barcodeNew: _barcodeController.text.trim(),
      serialOld: _serialOldController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Status Awal Pemakaian',
          style: textTheme.bodySecondary.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final status in WorkerMaterialStatus.values)
              ChoiceChip(
                label: Text(status.labelId),
                selected: _status == status,
                onSelected: (_) => setState(() => _status = status),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('material_name_field'),
          controller: _nameController,
          label: 'Nama Material / Sparepart *',
          hint: 'Contoh: Kapasitor 35+1.5uF',
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('material_qty_field'),
          controller: _qtyController,
          label: 'Jumlah *',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('material_barcode_field'),
          controller: _barcodeController,
          label: 'Barcode Baru (Opsional — otomatis jika kosong)',
          hint: 'BC-MANUAL-...',
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('material_serial_old_field'),
          controller: _serialOldController,
          label: 'Serial Komponen Lama (Opsional)',
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(_error!, style: textTheme.caption.copyWith(color: colors.error)),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Tambahkan ke Daftar Material',
          onPressed: _submit,
        ),
      ],
    );
  }
}
