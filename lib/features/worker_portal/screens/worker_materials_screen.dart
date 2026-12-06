import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';

/// Material Usage & 7-Tab Sparepart Station Sub-Page (`WORK-03`, `/worker/jobs/:jobId/materials`).
class WorkerMaterialsScreen extends StatefulWidget {
  const WorkerMaterialsScreen({
    super.key,
    required this.jobId,
    this.controller,
  });

  final String jobId;
  final WorkerPortalController? controller;

  @override
  State<WorkerMaterialsScreen> createState() => _WorkerMaterialsScreenState();
}

class _WorkerMaterialsScreenState extends State<WorkerMaterialsScreen> {
  WorkerPortalController? _ownedController;
  WorkerSparepartStationTab _activeStationTab = WorkerSparepartStationTab.overview;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _openAddMaterialSheet() async {
    final added = await ServioBottomSheet.show<
      ({String name, int qty, String barcodeNew, String serialOld})
    >(
      context,
      title: 'Tambah Catatan Material',
      subtitle: 'Catat suku cadang terpasang atau barang retur bengkel',
      child: const _AddMaterialForm(),
    );
    if (added == null || !mounted) return;
    _controller.addMaterialItem(
      jobId: widget.jobId,
      name: added.name,
      quantity: added.qty,
      barcodeNew: added.barcodeNew,
      serialOld: added.serialOld,
    );
    FloatingToast.show(
      context,
      message: 'Material ${added.name} ditambahkan ke daftar.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Stasiun Material & Sparepart',
      subtitle: 'Order ${widget.jobId}',
      actions: [
        IconButton(
          key: const Key('materials_add_button'),
          onPressed: _openAddMaterialSheet,
          tooltip: 'Tambah Material',
          icon: Icon(
            PhosphorIconsFill.plusCircle,
            color: colors.primaryBright,
          ),
        ),
      ],
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final items = _controller.materialsForJob(widget.jobId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final tab in WorkerSparepartStationTab.values) ...[
                      ChoiceChip(
                        label: Text(tab.labelId),
                        selected: _activeStationTab == tab,
                        onSelected: (_) => setState(() => _activeStationTab = tab),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _activeStationTab.labelId,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _stationDescription(_activeStationTab),
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daftar Material Lapangan (${items.length})',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  ServioButton.outline(
                    label: '+ Tambah Material',
                    isExpanded: false,
                    onPressed: _openAddMaterialSheet,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty)
                const EmptyStateView(
                  title: 'Belum Ada Material Tercatat',
                  message: 'Tambahkan material atau part terpasang di unit.',
                  icon: PhosphorIconsRegular.package,
                )
              else
                for (final item in items) ...[
                  GlassContainer(
                    tier: GlassTier.solid,
                    borderRadius: AppRadius.cardAll,
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.name} (${item.quantity}x)',
                                style: textTheme.h3.copyWith(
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
                        if (item.barcodeNew.isNotEmpty ||
                            item.serialOld.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Barcode Baru: ${item.barcodeNew.isEmpty ? '-' : item.barcodeNew} · Serial Lama: ${item.serialOld.isEmpty ? '-' : item.serialOld}',
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            ServioButton.outline(
                              label: 'Ubah Status (USED / RETUR)',
                              isExpanded: false,
                              onPressed: () =>
                                  _controller.toggleMaterialStatus(item.id),
                            ),
                            ServioButton.outline(
                              label: 'Hapus',
                              icon: PhosphorIconsRegular.trash,
                              isExpanded: false,
                              onPressed: () =>
                                  _controller.removeMaterialItem(item.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              const SizedBox(height: AppSpacing.md),
              ServioButton.workerHighContrast(
                label: 'Simpan Laporan Material',
                icon: PhosphorIconsBold.floppyDisk,
                workerTone: WorkerButtonTone.success,
                onPressed: () {
                  FloatingToast.show(
                    context,
                    message:
                        'Laporan pemakaian ${items.length} item material tersimpan.',
                    type: ToastType.success,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  String _stationDescription(WorkerSparepartStationTab tab) {
    return switch (tab) {
      WorkerSparepartStationTab.overview =>
        'Ringkasan kebutuhan sparepart, barcode segel baru, dan pengembalian sisa stok bengkel.',
      WorkerSparepartStationTab.providerPrepared =>
        'Stok bawaan teknisi dari gudang PT Servio Mandiri Teknik yang siap digunakan.',
      WorkerSparepartStationTab.partnerSearch =>
        'Pencarian cepat sparepart resmi dari toko mitra 05A terdekat lokasi kerja.',
      WorkerSparepartStationTab.recommendation =>
        'Rekomendasi part pengganti untuk konfirmasi langsung atau via HP pelanggan.',
      WorkerSparepartStationTab.shipment =>
        'Pantau status pengiriman kurir instan toko mitra menuju alamat pelanggan.',
      WorkerSparepartStationTab.usageRecord =>
        'Verifikasi akhir item berstatus USED (terpasang) vs RETURNED_TO_SHOP.',
      WorkerSparepartStationTab.fallback =>
        '6 opsi alternatif apabila part spesifik kosong (jadwal ulang Rp 0, alternatif setara, atau milik pelanggan).',
    };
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
    if (name.length < 2 || qty < 1) {
      setState(
        () => _error = 'Nama material minimal 2 karakter dan jumlah >= 1.',
      );
      return;
    }
    Navigator.of(context).pop((
      name: name,
      qty: qty,
      barcodeNew: _barcodeController.text.trim(),
      serialOld: _serialOldController.text.trim(),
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
        ServioTextField(
          key: const Key('material_name_field'),
          controller: _nameController,
          label: 'Nama Material / Sparepart *',
          hint: 'Contoh: Kapasitor 25uF / Filter Drier',
          errorText: _error,
          onChanged: (_) => setState(() => _error = null),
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
          label: 'Barcode Part Baru (Opsional)',
          hint: 'Contoh: FLT-88210',
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('material_serial_old_field'),
          controller: _serialOldController,
          label: 'Serial Part Lama (Opsional)',
          hint: 'Contoh: OLD-2019-XX',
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

