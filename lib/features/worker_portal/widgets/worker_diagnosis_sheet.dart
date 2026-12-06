import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

typedef WorkerDiagnosisPayload = ({
  String findings,
  String rootCause,
  List<String> recommendedActions,
  List<String> damagePhotos,
  List<ServiceOrderWorkItem> workItems,
  List<ServiceOrderSparepartItem> spareparts,
  bool inPersonApproved,
});

/// Interactive Worker Diagnosis & Cost Breakdown Sheet (`WORK-03`).
class WorkerDiagnosisSheet {
  const WorkerDiagnosisSheet._();

  static Future<WorkerDiagnosisPayload?> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<WorkerDiagnosisPayload>(
      context,
      title: 'Form Diagnosis & Rincian Biaya',
      subtitle: '${order.orderNumber} · ${order.brand}',
      child: _DiagnosisFormBody(order: order),
    );
  }
}

class _DiagnosisFormBody extends StatefulWidget {
  const _DiagnosisFormBody({required this.order});

  final ServiceOrderModel order;

  @override
  State<_DiagnosisFormBody> createState() => _DiagnosisFormBodyState();
}

class _DiagnosisFormBodyState extends State<_DiagnosisFormBody> {
  static const List<String> _presetPhotos = [
    'foto_kerusakan_unit.jpg',
    'ukur_multimeter.jpg',
    'manifold_tekanan.jpg',
  ];

  final TextEditingController _findingsController = TextEditingController();
  final TextEditingController _rootCauseController = TextEditingController();
  final TextEditingController _newWorkTitleController = TextEditingController();
  final TextEditingController _newWorkPriceController = TextEditingController();
  final TextEditingController _newPartNameController = TextEditingController();
  final TextEditingController _newPartPriceController = TextEditingController();

  final List<String> _selectedPhotos = <String>['foto_kerusakan_unit.jpg'];
  final List<ServiceOrderWorkItem> _workItems = <ServiceOrderWorkItem>[
    const ServiceOrderWorkItem(
      id: 'wrk-item-1',
      title: 'Jasa Pemeriksaan & Perbaikan Teknis',
      description: 'Pengerjaan standar sesuai SOP Servio.',
      price: 150000,
    ),
  ];
  final List<ServiceOrderSparepartItem> _spareparts = <ServiceOrderSparepartItem>[];

  SparepartSource _newPartSource = SparepartSource.provider;
  bool _inPersonMode = true;
  bool _inPersonAgreed = false;
  String? _formError;

  @override
  void dispose() {
    _findingsController.dispose();
    _rootCauseController.dispose();
    _newWorkTitleController.dispose();
    _newWorkPriceController.dispose();
    _newPartNameController.dispose();
    _newPartPriceController.dispose();
    super.dispose();
  }

  int get _workSubtotal =>
      _workItems.fold<int>(0, (sum, item) => sum + item.price);

  int get _partsSubtotal =>
      _spareparts.fold<int>(0, (sum, part) => sum + part.lineTotal);

  void _addWorkItem() {
    final title = _newWorkTitleController.text.trim();
    final price = int.tryParse(_newWorkPriceController.text.trim()) ?? 0;
    if (title.isEmpty) {
      setState(() => _formError = 'Nama tindakan pekerjaan wajib diisi.');
      return;
    }
    setState(() {
      _formError = null;
      _workItems.add(
        ServiceOrderWorkItem(
          id: 'wrk-${_workItems.length + 1}',
          title: title,
          description: 'Item tindakan tambahan teknisi.',
          price: price < 0 ? 0 : price,
        ),
      );
      _newWorkTitleController.clear();
      _newWorkPriceController.clear();
    });
  }

  void _addSparepart() {
    final name = _newPartNameController.text.trim();
    final price = int.tryParse(_newPartPriceController.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _formError = 'Nama suku cadang wajib diisi.');
      return;
    }
    setState(() {
      _formError = null;
      _spareparts.add(
        ServiceOrderSparepartItem(
          id: 'sp-${_spareparts.length + 1}',
          name: name,
          sku: 'PRT-${_spareparts.length + 1}',
          quantity: 1,
          baseUnitPrice: _newPartSource == SparepartSource.customerOwn
              ? 0
              : (price < 0 ? 0 : price),
          source: _newPartSource,
        ),
      );
      _newPartNameController.clear();
      _newPartPriceController.clear();
    });
  }

  void _submit() {
    if (_findingsController.text.trim().isEmpty) {
      setState(() => _formError = 'Temuan pemeriksaan wajib diisi.');
      return;
    }
    if (_inPersonMode && !_inPersonAgreed) {
      setState(
        () => _formError =
            'Centang pernyataan persetujuan tatap muka di lokasi atau pilih mode REMOTE.',
      );
      return;
    }
    Navigator.of(context).pop((
      findings: _findingsController.text.trim(),
      rootCause: _rootCauseController.text.trim(),
      recommendedActions: const ['Perbaikan sesuai estimasi disetujui'],
      damagePhotos: List<String>.unmodifiable(_selectedPhotos),
      workItems: List<ServiceOrderWorkItem>.unmodifiable(_workItems),
      spareparts: List<ServiceOrderSparepartItem>.unmodifiable(_spareparts),
      inPersonApproved: _inPersonMode && _inPersonAgreed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final grandTotal = _workSubtotal + _partsSubtotal;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('worker_diagnosis_findings_field'),
          controller: _findingsController,
          label: 'Temuan Pemeriksaan *',
          hint: 'Contoh: Kapasitor outdoor drop & tekanan R32 tersisa 60 PSI',
          maxLines: 2,
          onChanged: (_) {
            if (_formError != null) setState(() => _formError = null);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_diagnosis_rootcause_field'),
          controller: _rootCauseController,
          label: 'Akar Masalah (Opsional)',
          hint: 'Contoh: Lonjakan listrik & sambungan flare longgar',
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Foto Kerusakan (${_selectedPhotos.length})',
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
            for (final photo in _presetPhotos)
              FilterChip(
                label: Text(photo),
                selected: _selectedPhotos.contains(photo),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _selectedPhotos.add(photo);
                  } else {
                    _selectedPhotos.remove(photo);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Daftar Tindakan Pekerjaan (${_workItems.length})',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final item in _workItems)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(item.title, style: textTheme.caption),
            subtitle: Text(
              CurrencyFormatter.formatIdr(item.price),
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(color: colors.primaryBright),
              ),
            ),
            trailing: _workItems.length > 1
                ? IconButton(
                    icon: Icon(PhosphorIconsRegular.trash, color: colors.error),
                    onPressed: () => setState(() => _workItems.remove(item)),
                  )
                : null,
          ),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: ServioTextField(
                key: const Key('diag_work_title_field'),
                controller: _newWorkTitleController,
                hint: 'Nama tindakan baru',
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ServioTextField(
                key: const Key('diag_work_price_field'),
                controller: _newWorkPriceController,
                hint: 'Harga',
                keyboardType: TextInputType.number,
              ),
            ),
            IconButton(
              onPressed: _addWorkItem,
              tooltip: 'Tambah Pekerjaan',
              icon: Icon(
                PhosphorIconsFill.plusCircle,
                color: colors.primaryBright,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Suku Cadang & Sumber (${_spareparts.length})',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final part in _spareparts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(part.name, style: textTheme.caption),
            subtitle: Text(
              '${part.source.shortLabel} · ${CurrencyFormatter.formatIdr(part.lineTotal)}',
              style: AppTypography.tabularStyle(
                textTheme.microLabel.copyWith(color: colors.textSecondary),
              ),
            ),
            trailing: IconButton(
              icon: Icon(PhosphorIconsRegular.trash, color: colors.error),
              onPressed: () => setState(() => _spareparts.remove(part)),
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
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Total Estimasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.h3,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(
                    label: CurrencyFormatter.formatIdr(grandTotal),
                    tone: StatusBadgeTone.primary,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              RadioGroup<bool>(
                groupValue: _inPersonMode,
                onChanged: (v) {
                  if (v != null) setState(() => _inPersonMode = v);
                },
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      contentPadding: EdgeInsets.zero,
                      value: true,
                      title: Text(
                        'Persetujuan Langsung di Lokasi (IN_PERSON)',
                        style: textTheme.caption,
                      ),
                    ),
                    RadioListTile<bool>(
                      contentPadding: EdgeInsets.zero,
                      value: false,
                      title: Text(
                        'Kirim Pengajuan ke HP Pelanggan (REMOTE)',
                        style: textTheme.caption,
                      ),
                    ),
                  ],
                ),
              ),
              if (_inPersonMode)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _inPersonAgreed,
                  onChanged: (v) => setState(() => _inPersonAgreed = v ?? false),
                  title: Text(
                    'Saya menyatakan pelanggan sudah menyetujui rincian biaya di tempat.',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
        if (_formError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _formError!,
            style: textTheme.caption.copyWith(color: colors.error),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: _inPersonMode
              ? 'Simpan & Mulai Pengerjaan'
              : 'Kirim Diagnosa ke Pelanggan',
          workerTone: WorkerButtonTone.primary,
          onPressed: _submit,
        ),
      ],
    );
  }
}
