import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';
import 'worker_photo_gallery_field.dart';

/// Payload returned by [WorkerDiagnosisSheet] supporting Remote & In-Person consent flows.
class WorkerDiagnosisPayload {
  const WorkerDiagnosisPayload({
    required this.findings,
    this.rootCause = '',
    this.recommendedActions = const <String>[],
    this.damagePhotos = const <String>[],
    required this.workItems,
    this.spareparts = const <ServiceOrderSparepartItem>[],
    required this.inPersonApproved,
  });

  final String findings;
  final String rootCause;
  final List<String> recommendedActions;
  final List<String> damagePhotos;
  final List<ServiceOrderWorkItem> workItems;
  final List<ServiceOrderSparepartItem> spareparts;
  final bool inPersonApproved;
}

/// Interactive Diagnosis & Cost Estimation Modal mirroring Web `WorkerDiagnosisFormModal`.
class WorkerDiagnosisSheet {
  const WorkerDiagnosisSheet._();

  static Future<WorkerDiagnosisPayload?> show(
    BuildContext context, {
    required ServiceOrderModel order,
    Future<String?> Function(List<int> bytes, String fileName, String purpose)?
    onUploadPhoto,
  }) {
    final nextVersion = (order.diagnosis?.version ?? 0) + 1;
    final title = nextVersion > 1
        ? 'Revisi Diagnosis & Rincian Biaya (v$nextVersion)'
        : 'Form Diagnosis & Rincian Biaya';
    return ServioBottomSheet.show<WorkerDiagnosisPayload>(
      context,
      title: title,
      subtitle: '${order.orderNumber} • ${order.serviceTitle}',
      child: _DiagnosisFormBody(
        order: order,
        nextVersion: nextVersion,
        onUploadPhoto: onUploadPhoto,
      ),
    );
  }
}

class _DiagnosisFormBody extends StatefulWidget {
  const _DiagnosisFormBody({
    required this.order,
    required this.nextVersion,
    this.onUploadPhoto,
  });

  final ServiceOrderModel order;
  final int nextVersion;
  final Future<String?> Function(
    List<int> bytes,
    String fileName,
    String purpose,
  )?
  onUploadPhoto;

  @override
  State<_DiagnosisFormBody> createState() => _DiagnosisFormBodyState();
}

class _DiagnosisFormBodyState extends State<_DiagnosisFormBody> {
  static const _presetPhotos = <String>[
    'foto_kerusakan_unit.jpg',
    'evaporator_berkarat.jpg',
    'komponen_short.jpg',
    'panel_error_code.jpg',
  ];

  final TextEditingController _findingsController = TextEditingController();
  final TextEditingController _rootCauseController = TextEditingController();
  final TextEditingController _actionsController = TextEditingController();
  final TextEditingController _newWorkTitleController = TextEditingController();
  final TextEditingController _newWorkDescController = TextEditingController();
  final TextEditingController _newWorkQtyController =
      TextEditingController(text: '1');
  final TextEditingController _newWorkPriceController = TextEditingController();
  final TextEditingController _newPartNameController = TextEditingController();
  final TextEditingController _newPartSpecController = TextEditingController();
  final TextEditingController _newPartQtyController =
      TextEditingController(text: '1');
  final TextEditingController _newPartPriceController = TextEditingController();

  final List<String> _selectedPhotos = <String>[];
  final List<ServiceOrderWorkItem> _workItems = <ServiceOrderWorkItem>[];
  final List<ServiceOrderSparepartItem> _spareparts =
      <ServiceOrderSparepartItem>[];
  SparepartSource _newPartSource = SparepartSource.provider;
  bool _inPersonMode = true;
  bool _inPersonAgreed = true;

  @override
  void initState() {
    super.initState();
    final existing = widget.order.diagnosis;
    if (existing != null) {
      _findingsController.text = existing.findings;
      _rootCauseController.text = existing.rootCause;
      _actionsController.text = existing.recommendedActions.join('\n');
      _selectedPhotos.addAll(
        existing.damagePhotoLabels.isEmpty
            ? const ['foto_kerusakan_unit.jpg']
            : existing.damagePhotoLabels,
      );
      _workItems.addAll(existing.workItems);
      _spareparts.addAll(existing.spareparts);
    } else {
      _selectedPhotos.add('foto_kerusakan_unit.jpg');
      _workItems.add(
        const ServiceOrderWorkItem(
          id: 'wrk-item-1',
          title: 'Jasa Pemeriksaan & Perbaikan Teknis',
          description: 'Pengerjaan standar sesuai SOP Servio.',
          quantity: 1,
          price: 150000,
        ),
      );
    }
  }

  @override
  void dispose() {
    _findingsController.dispose();
    _rootCauseController.dispose();
    _actionsController.dispose();
    _newWorkTitleController.dispose();
    _newWorkDescController.dispose();
    _newWorkQtyController.dispose();
    _newWorkPriceController.dispose();
    _newPartNameController.dispose();
    _newPartSpecController.dispose();
    _newPartQtyController.dispose();
    _newPartPriceController.dispose();
    super.dispose();
  }

  int get _workSubtotal =>
      _workItems.fold<int>(0, (sum, item) => sum + item.lineTotal);

  int get _partsSubtotal =>
      _spareparts.fold<int>(0, (sum, item) => sum + item.lineTotal);

  void _addWorkItem() {
    final title = _newWorkTitleController.text.trim();
    final desc = _newWorkDescController.text.trim();
    final qty =
        (int.tryParse(_newWorkQtyController.text.trim()) ?? 1).clamp(1, 99);
    final price = int.tryParse(_newWorkPriceController.text.trim()) ?? 0;
    if (title.isEmpty || price <= 0) {
      FloatingToast.show(
        context,
        message: 'Isi nama tindakan jasa dan harga satuan (> Rp 0).',
        type: ToastType.error,
      );
      return;
    }
    setState(() {
      _workItems.add(
        ServiceOrderWorkItem(
          id: 'wrk-${_workItems.length + 1}-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          description: desc.isEmpty
              ? 'Item pekerjaan tambahan oleh teknisi di lokasi.'
              : desc,
          quantity: qty,
          price: price,
        ),
      );
      _newWorkTitleController.clear();
      _newWorkDescController.clear();
      _newWorkQtyController.text = '1';
      _newWorkPriceController.clear();
    });
  }

  void _addSparepart() {
    final name = _newPartNameController.text.trim();
    final spec = _newPartSpecController.text.trim();
    final qty =
        (int.tryParse(_newPartQtyController.text.trim()) ?? 1).clamp(1, 99);
    final price = _newPartSource == SparepartSource.customerOwn
        ? 0
        : (int.tryParse(_newPartPriceController.text.trim()) ?? 0);
    if (name.isEmpty) {
      FloatingToast.show(
        context,
        message: 'Masukkan nama suku cadang terlebih dahulu.',
        type: ToastType.error,
      );
      return;
    }
    if (_newPartSource != SparepartSource.customerOwn && price <= 0) {
      FloatingToast.show(
        context,
        message: 'Masukkan harga part atau pilih sumber Milik Sendiri (Rp 0).',
        type: ToastType.error,
      );
      return;
    }
    setState(() {
      _spareparts.add(
        ServiceOrderSparepartItem(
          id: 'sp-${_spareparts.length + 1}-${DateTime.now().millisecondsSinceEpoch}',
          name: name,
          sku: 'PRT-${_spareparts.length + 101}',
          quantity: qty,
          baseUnitPrice: price,
          source: _newPartSource,
          specification: spec.isEmpty ? null : spec,
        ),
      );
      _newPartNameController.clear();
      _newPartSpecController.clear();
      _newPartQtyController.text = '1';
      _newPartPriceController.clear();
    });
  }

  void _submit() {
    final findings = _findingsController.text.trim();
    if (findings.length < 10) {
      FloatingToast.show(
        context,
        message: 'Temuan diagnosa wajib diisi minimal 10 karakter.',
        type: ToastType.error,
      );
      return;
    }
    if (_inPersonMode && !_inPersonAgreed) {
      FloatingToast.show(
        context,
        message:
            'Centang persetujuan pelanggan di lokasi atau ubah ke Kirim ke HP.',
        type: ToastType.error,
      );
      return;
    }

    final parsedActions = _actionsController.text
        .split(RegExp(r'[\n,;]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final effectiveWorkItems = _workItems.isEmpty && _spareparts.isEmpty
        ? const <ServiceOrderWorkItem>[
            ServiceOrderWorkItem(
              id: 'wrk-fallback-1',
              title: 'Jasa Pemeriksaan & Penanganan Standar',
              description:
                  'Biaya dasar layanan ketika rincian item dikosongkan.',
              quantity: 1,
              price: 100000,
            ),
          ]
        : List<ServiceOrderWorkItem>.unmodifiable(_workItems);

    Navigator.of(context).pop(
      WorkerDiagnosisPayload(
        findings: findings,
        rootCause: _rootCauseController.text.trim(),
        recommendedActions: List<String>.unmodifiable(parsedActions),
        damagePhotos: List<String>.unmodifiable(_selectedPhotos),
        workItems: effectiveWorkItems,
        spareparts: List<ServiceOrderSparepartItem>.unmodifiable(_spareparts),
        inPersonApproved: _inPersonMode && _inPersonAgreed,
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
    final isEmptyFallback = _workItems.isEmpty && _spareparts.isEmpty;
    final displayedWorkSubtotal = isEmptyFallback ? 100000 : _workSubtotal;
    final grandTotal = displayedWorkSubtotal + _partsSubtotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.order.customerName ?? 'Pelanggan'} • ${widget.order.brand}',
                      style: labelStyle,
                    ),
                  ),
                  Text(
                    'v${widget.nextVersion}',
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.order.issueDetails,
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
              if (widget.order.attachmentNames.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                WorkerPhotoGalleryField(
                  title: 'Lampiran Keluhan Pelanggan',
                  photos: widget.order.attachmentNames,
                  kind: ServioPhotoArtKind.before,
                  readOnly: true,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Temuan Teknis Lapangan *', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('worker_diagnosis_findings_field'),
          controller: _findingsController,
          hint: 'Contoh: Kapasitor outdoor melemah ke 14uF & evaporator kotor...',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Akar Masalah (Root Cause)', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('worker_diagnosis_rootcause_field'),
          controller: _rootCauseController,
          hint: 'Contoh: Beban puncak listrik memicu overheating kapasitor...',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Rekomendasi Tindakan (Opsional)', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('diag_recommended_actions_field'),
          controller: _actionsController,
          hint: 'Pisahkan tiap tindakan dengan baris baru atau koma...',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.sm),
        WorkerPhotoGalleryField(
          title: 'Foto Temuan Kerusakan Unit',
          photos: _selectedPhotos,
          kind: ServioPhotoArtKind.damage,
          presetOptions: _presetPhotos,
          addPrefix: 'temuan_kerusakan_',
          addButtonKey: const Key('diag_add_photo_button'),
          addButtonLabel: 'Tambah Foto',
          onUploadBytes: widget.onUploadPhoto == null
              ? null
              : (bytes, name) =>
                    widget.onUploadPhoto!(bytes, name, 'DIAGNOSIS'),
          onAddPhoto: (name) => setState(() => _selectedPhotos.add(name)),
          onRemoveAt: (idx) => setState(() => _selectedPhotos.removeAt(idx)),
          onTogglePreset: (preset) {
            setState(() {
              if (_selectedPhotos.contains(preset)) {
                _selectedPhotos.remove(preset);
              } else {
                _selectedPhotos.add(preset);
              }
            });
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Rincian Item Jasa', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        for (final item in _workItems)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.title} (${item.quantity}x)',
                        style: textTheme.bodySecondary.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      if (item.description.isNotEmpty)
                        Text(
                          item.description,
                          style: textTheme.caption.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  CurrencyFormatter.formatIdr(item.lineTotal),
                  style: labelStyle,
                ),
                IconButton(
                  onPressed: () => setState(() => _workItems.remove(item)),
                  icon: Icon(
                    PhosphorIconsRegular.trash,
                    size: 16,
                    color: colors.error,
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: ServioTextField(
                key: const Key('diag_work_title_field'),
                controller: _newWorkTitleController,
                hint: 'Nama jasa tambahan',
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ServioTextField(
                key: const Key('diag_work_qty_field'),
                controller: _newWorkQtyController,
                hint: 'Qty',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              flex: 2,
              child: ServioTextField(
                key: const Key('diag_work_price_field'),
                controller: _newWorkPriceController,
                hint: 'Harga satuan',
                keyboardType: TextInputType.number,
              ),
            ),
            IconButton(
              onPressed: _addWorkItem,
              tooltip: 'Tambah Item Jasa',
              icon: Icon(
                PhosphorIconsFill.plusCircle,
                color: colors.primaryBright,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('diag_work_desc_field'),
          controller: _newWorkDescController,
          hint: 'Deskripsi singkat item jasa (opsional)',
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Suku Cadang (Opsional)', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        for (final part in _spareparts)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${part.name} (${part.quantity}x)',
                        style: textTheme.bodySecondary.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        part.specification != null
                            ? '${part.source.label} • ${part.specification}'
                            : part.source.label,
                        style: textTheme.caption.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(part.lineTotal),
                  style: labelStyle.copyWith(
                    color: part.effectiveUnitPrice == 0
                        ? colors.success
                        : colors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _spareparts.remove(part)),
                  icon: Icon(
                    PhosphorIconsRegular.trash,
                    size: 16,
                    color: colors.error,
                  ),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final src in SparepartSource.values)
              ChoiceChip(
                label: Text(src.shortLabel),
                selected: _newPartSource == src,
                onSelected: (_) => setState(() => _newPartSource = src),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: ServioTextField(
                key: const Key('diag_part_name_field'),
                controller: _newPartNameController,
                hint: 'Nama sparepart',
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ServioTextField(
                key: const Key('diag_part_qty_field'),
                controller: _newPartQtyController,
                hint: 'Qty',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              flex: 2,
              child: ServioTextField(
                key: const Key('diag_part_price_field'),
                controller: _newPartPriceController,
                hint: _newPartSource == SparepartSource.customerOwn
                    ? 'Rp 0'
                    : 'Harga',
                keyboardType: TextInputType.number,
                enabled: _newPartSource != SparepartSource.customerOwn,
              ),
            ),
            IconButton(
              key: const Key('diag_add_part_button'),
              onPressed: _addSparepart,
              tooltip: 'Tambah Suku Cadang',
              icon: Icon(
                PhosphorIconsFill.plusCircle,
                color: colors.primaryBright,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('diag_part_spec_field'),
          controller: _newPartSpecController,
          hint: 'Spesifikasi / ukuran part (opsional, mis. 35uF 450VAC)',
        ),
        const SizedBox(height: AppSpacing.md),
        if (isEmptyFallback)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              'Jika daftar item kosong, sistem menerapkan tarif jasa standar Rp 100.000 otomatis.',
              style: textTheme.caption.copyWith(color: colors.warning),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: colors.sky,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text('Total Estimasi Pekerjaan', style: labelStyle),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                CurrencyFormatter.formatIdr(grandTotal),
                style: textTheme.h3.copyWith(color: colors.primaryBright),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Metode Persetujuan Pelanggan', style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('Persetujuan di Lokasi'),
              selected: _inPersonMode,
              onSelected: (_) => setState(() => _inPersonMode = true),
            ),
            ChoiceChip(
              label: const Text('Kirim ke HP Pelanggan'),
              selected: !_inPersonMode,
              onSelected: (_) => setState(() => _inPersonMode = false),
            ),
          ],
        ),
        if (_inPersonMode) ...[
          const SizedBox(height: AppSpacing.xs),
          CheckboxListTile(
            value: _inPersonAgreed,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'Pelanggan menyetujui langsung estimasi biaya ini di lokasi',
              style: textTheme.caption,
            ),
            onChanged: (v) => setState(() => _inPersonAgreed = v ?? false),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: _inPersonMode
              ? 'Simpan & Mulai Pengerjaan'
              : 'Kirim Estimasi ke Pelanggan',
          icon: _inPersonMode
              ? PhosphorIconsRegular.checkCircle
              : PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}
