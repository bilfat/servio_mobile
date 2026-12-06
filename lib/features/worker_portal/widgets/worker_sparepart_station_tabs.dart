import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock/mock_worker_sparepart_data.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_models.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_sparepart_models.dart';
import 'worker_sparepart_station_dialogs.dart';

/// Interactive 7-tab Sparepart Station (`D1–D11`) mirroring Web `WorkerSparepartStation`.
class WorkerSparepartStationTabs extends StatefulWidget {
  const WorkerSparepartStationTabs({
    super.key,
    required this.jobId,
    required this.controller,
    required this.activeTab,
    required this.onTabChanged,
    this.order,
  });

  final String jobId;
  final WorkerPortalController controller;
  final WorkerSparepartStationTab activeTab;
  final ValueChanged<WorkerSparepartStationTab> onTabChanged;
  final ServiceOrderModel? order;

  @override
  State<WorkerSparepartStationTabs> createState() =>
      _WorkerSparepartStationTabsState();
}

class _WorkerSparepartStationTabsState
    extends State<WorkerSparepartStationTabs> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TextStyle _boldStyle(BuildContext context) {
    final colors = context.servioColors;
    return context.servioText.bodySecondary.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final state = widget.controller.stationForJob(widget.jobId);
    final materials = widget.controller.materialsForJob(widget.jobId);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StatusBadge(
                      label: 'Stasiun Suku Cadang (D1–D11)',
                      tone: StatusBadgeTone.info,
                      compact: true,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pengadaan & Suku Cadang Lapangan',
                      style: textTheme.h3,
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsDuotone.package,
                size: 24,
                color: colors.primaryBright,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final tab in WorkerSparepartStationTab.values)
                ChoiceChip(
                  label: Text(_tabChipLabel(tab, state, materials.length)),
                  selected: widget.activeTab == tab,
                  onSelected: (_) => widget.onTabChanged(tab),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          switch (widget.activeTab) {
            WorkerSparepartStationTab.overview => _buildOverview(
              context,
              state,
              materials.length,
            ),
            WorkerSparepartStationTab.providerPrepared => _buildProviderPrepared(
              context,
              state,
            ),
            WorkerSparepartStationTab.partnerSearch => _buildPartnerSearch(
              context,
            ),
            WorkerSparepartStationTab.recommendation => _buildRecommendations(
              context,
              state,
            ),
            WorkerSparepartStationTab.shipment => _buildShipment(context, state),
            WorkerSparepartStationTab.usageRecord => _buildUsageRecord(
              context,
              materials.length,
            ),
            WorkerSparepartStationTab.fallback => _buildFallback(context, state),
          },
        ],
      ),
    );
  }

  String _tabChipLabel(
    WorkerSparepartStationTab tab,
    WorkerSparepartStationState state,
    int usedCount,
  ) {
    return switch (tab) {
      WorkerSparepartStationTab.providerPrepared =>
        '${tab.labelId} (${state.providerMaterials.length})',
      WorkerSparepartStationTab.recommendation =>
        '${tab.labelId} (${state.recommendations.length})',
      WorkerSparepartStationTab.usageRecord => '${tab.labelId} ($usedCount)',
      _ => tab.labelId,
    };
  }

  Widget _buildOverview(
    BuildContext context,
    WorkerSparepartStationState state,
    int usedCount,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final items = <({String label, String val, WorkerSparepartStationTab tab})>[
      (
        label: 'Part Siapan Bengkel',
        val: '${state.providerMaterials.length} item',
        tab: WorkerSparepartStationTab.providerPrepared,
      ),
      (
        label: 'Rekomendasi Mitra',
        val: '${state.recommendations.length} ajuan',
        tab: WorkerSparepartStationTab.recommendation,
      ),
      (
        label: 'Status Pengiriman',
        val: state.activeShipment == null ? 'Belum ada' : 'Sedang dikirim',
        tab: WorkerSparepartStationTab.shipment,
      ),
      (
        label: 'Material Terpasang',
        val: '$usedCount tercatat',
        tab: WorkerSparepartStationTab.usageRecord,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ringkasan jalur pengadaan material dan suku cadang lapangan untuk ${widget.order?.orderNumber ?? widget.jobId}.',
          style: textTheme.caption.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final row in items)
          InkWell(
            onTap: () => widget.onTabChanged(row.tab),
            borderRadius: AppRadius.inputAll,
            child: Container(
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
                    child: Text(row.label, style: textTheme.bodySecondary),
                  ),
                  Text(row.val, style: _boldStyle(context)),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 14,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProviderPrepared(
    BuildContext context,
    WorkerSparepartStationState state,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final part in state.providerMaterials)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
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
                        '${part.partName} (${part.quantity}x)',
                        style: _boldStyle(context),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatIdr(
                        part.unitPrice * part.quantity,
                      ),
                      style: _boldStyle(
                        context,
                      ).copyWith(color: colors.primaryBright),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  part.reason,
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        ServioButton.outline(
          key: const Key('station_add_provider_part_btn'),
          label: 'Ajukan Sparepart Bengkel (D2)',
          icon: PhosphorIconsRegular.plusCircle,
          onPressed: () => WorkerSparepartStationDialogs.openAddProviderDialog(
            context,
            jobId: widget.jobId,
            controller: widget.controller,
          ),
        ),
      ],
    );
  }

  Widget _buildPartnerSearch(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.controller.partnerCatalog.where((p) {
      final matchesQ =
          query.isEmpty ||
          p.title.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          p.compatibilityTags.any((t) => t.toLowerCase().contains(query));
      final matchesCat =
          _selectedCategory == 'Semua' ||
          p.category.toLowerCase().contains(_selectedCategory.toLowerCase());
      return matchesQ && matchesCat;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBadge(
          label:
              'Mitra Aktif: ${MockWorkerSparepartData.activePartnerMerchantName}',
          tone: StatusBadgeTone.success,
          compact: true,
        ),
        const SizedBox(height: AppSpacing.xs),
        ServioTextField(
          key: const Key('station_partner_search_field'),
          controller: _searchController,
          hint: 'Cari part, SKU, atau kompatibilitas unit...',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in const [
                'Semua',
                'Kapasitor',
                'Refrigerant',
                'Elektronik',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final product in filtered) _buildProductCard(context, product),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              'Tidak ada suku cadang mitra yang cocok dengan pencarian.',
              style: textTheme.caption.copyWith(color: colors.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, WorkerPartnerProduct product) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final compat = MockWorkerSparepartData.evaluateCompatibility(
      product,
      widget.order,
    );
    final avail = MockWorkerSparepartData.evaluateAvailability(product.stock);
    final availTone = switch (avail.signal) {
      'AVAILABLE' => StatusBadgeTone.success,
      'LIMITED' => StatusBadgeTone.warning,
      _ => StatusBadgeTone.error,
    };
    final compatTone = switch (compat.level) {
      'COMPATIBLE' => StatusBadgeTone.success,
      'NEEDS_VERIFICATION' => StatusBadgeTone.warning,
      _ => StatusBadgeTone.neutral,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(label: avail.label, tone: availTone, compact: true),
              StatusBadge(label: compat.label, tone: compatTone, compact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(product.title, style: _boldStyle(context)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'SKU: ${product.sku} • ${CurrencyFormatter.formatIdr(product.unitPrice)}',
            style: _boldStyle(context).copyWith(color: colors.primaryBright),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            compat.notes,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          ServioButton.outline(
            label: 'Rekomendasikan ke Klien',
            icon: PhosphorIconsRegular.paperPlaneTilt,
            onPressed: product.stock <= 0
                ? null
                : () => WorkerSparepartStationDialogs.openRecommendPreviewDialog(
                      context,
                      jobId: widget.jobId,
                      controller: widget.controller,
                      product: product,
                      onTabChanged: widget.onTabChanged,
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(
    BuildContext context,
    WorkerSparepartStationState state,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    if (state.recommendations.isEmpty) {
      return Text(
        'Belum ada rekomendasi toko mitra dikirim. Cari part di tab Cari Toko Mitra.',
        style: textTheme.caption.copyWith(color: colors.textMuted),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final rec in state.recommendations)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusBadge(
                      label: rec.status.label,
                      tone: switch (rec.status) {
                        WorkerRecommendationStatus.ordered ||
                        WorkerRecommendationStatus.approved =>
                          StatusBadgeTone.success,
                        WorkerRecommendationStatus.declined =>
                          StatusBadgeTone.error,
                        WorkerRecommendationStatus.pending =>
                          StatusBadgeTone.warning,
                      },
                      compact: true,
                    ),
                    StatusBadge(
                      label: '+${rec.affiliatePoints} Poin Afiliasi',
                      tone: StatusBadgeTone.info,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(rec.productTitle, style: _boldStyle(context)),
                Text(
                  '${rec.merchantName} • ${CurrencyFormatter.formatIdr(rec.priceSnapshot)}',
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '"${rec.reason}"',
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                if (rec.status == WorkerRecommendationStatus.pending) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: ServioButton.outline(
                          label: 'Simulasi Setuju',
                          onPressed: () =>
                              widget.controller.simulateRecommendationDecision(
                            widget.jobId,
                            rec.id,
                            approved: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: ServioButton.outline(
                          label: 'Simulasi Tolak',
                          onPressed: () =>
                              widget.controller.simulateRecommendationDecision(
                            widget.jobId,
                            rec.id,
                            approved: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ServioButton.workerHighContrast(
                    key: Key('station_handoff_btn_${rec.id}'),
                    label: 'Buka Lembar Konfirmasi Klien (Handoff)',
                    icon: PhosphorIconsRegular.handshake,
                    onPressed: () =>
                        WorkerSparepartStationDialogs.openHandoffDialog(
                      context,
                      jobId: widget.jobId,
                      controller: widget.controller,
                      rec: rec,
                      customerName:
                          widget.order?.customerName ?? 'Pelanggan Servio',
                      onTabChanged: widget.onTabChanged,
                    ),
                  ),
                ],
                if (rec.status == WorkerRecommendationStatus.approved) ...[
                  const SizedBox(height: AppSpacing.xs),
                  ServioButton.workerHighContrast(
                    label: 'Terbitkan Pesanan ke Toko Mitra',
                    icon: PhosphorIconsRegular.shoppingCartSimple,
                    onPressed: () {
                      final orderId = widget.controller.confirmCustomerHandoff(
                        widget.jobId,
                        rec.id,
                      );
                      FloatingToast.show(
                        context,
                        message: 'Pesanan $orderId diterbitkan ke toko mitra.',
                        type: ToastType.success,
                      );
                      widget.onTabChanged(WorkerSparepartStationTab.shipment);
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildShipment(
    BuildContext context,
    WorkerSparepartStationState state,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final shipment = state.activeShipment;
    if (shipment == null) {
      return Text(
        'Belum ada pengiriman kurir instan aktif untuk rekomendasi part.',
        style: textTheme.caption.copyWith(color: colors.textMuted),
      );
    }
    const steps = <String>[
      'Menunggu Pickup',
      'Dalam Perjalanan',
      'Tiba di Lokasi',
      'Diterima & Terpasang',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resi ${shipment.trackingCode}',
                  style: _boldStyle(context),
                ),
              ),
              StatusBadge(
                label: shipment.orderId,
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${shipment.courierName} • ${shipment.etaLabel}',
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    i <= shipment.currentStep
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsRegular.circle,
                    size: 16,
                    color: i <= shipment.currentStep
                        ? colors.success
                        : colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(steps[i], style: textTheme.bodySecondary),
                ],
              ),
            ),
          if (shipment.currentStep < 3) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.workerHighContrast(
              label: 'Tandai Part Diterima & Terpasang',
              icon: PhosphorIconsRegular.checkCircle,
              onPressed: () {
                widget.controller.markShipmentInstalled(widget.jobId);
                FloatingToast.show(
                  context,
                  message: 'Status pengiriman ditandai selesai & terpasang.',
                  type: ToastType.success,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUsageRecord(BuildContext context, int usedCount) {
    final textTheme = context.servioText;
    final colors = context.servioColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Saat ini terdapat $usedCount catatan pemakaian/retur pada daftar di bawah. Tambahkan log pemasangan part resmi agar audit garansi akurat.',
          style: textTheme.caption.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Catat Pemasangan Part Baru (D10)',
          icon: PhosphorIconsRegular.wrench,
          onPressed: () => WorkerSparepartStationDialogs.openUsageRecordDialog(
            context,
            jobId: widget.jobId,
            controller: widget.controller,
          ),
        ),
      ],
    );
  }

  Widget _buildFallback(
    BuildContext context,
    WorkerSparepartStationState state,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final recorded = state.fallbackOutcome;
    if (recorded != null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.warningSubtle,
          borderRadius: AppRadius.inputAll,
          border: Border.all(color: colors.warning),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusBadge(
              label: 'Tercatat (${recorded.typeCode})',
              tone: StatusBadgeTone.warning,
              compact: true,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(recorded.title, style: _boldStyle(context)),
            const SizedBox(height: AppSpacing.xs),
            Text(recorded.notes, style: textTheme.bodySecondary),
            if (recorded.alternativeProductTitle.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Part substitusi: ${recorded.alternativeProductTitle}',
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Catat situasi lapangan jika pengadaan toko mitra tidak dipakai:',
          style: textTheme.caption.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final opt in MockWorkerSparepartData.fallbackOptions)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: InkWell(
              onTap: () => WorkerSparepartStationDialogs.openFallbackDialog(
                context,
                jobId: widget.jobId,
                controller: widget.controller,
                option: opt,
              ),
              borderRadius: AppRadius.inputAll,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(opt.title, style: _boldStyle(context)),
                    Text(
                      opt.desc,
                      style: textTheme.caption.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
