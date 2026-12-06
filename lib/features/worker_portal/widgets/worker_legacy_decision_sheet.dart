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
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_models.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_models.dart';

/// Interactive `Workspace Keputusan Diagnosa` modal for Legacy (`SRV-*`/`SC-*`/`WRK-*`) jobs.
class WorkerDiagnosisDecisionSheet extends StatefulWidget {
  const WorkerDiagnosisDecisionSheet({
    super.key,
    required this.order,
    this.controller,
  });

  final ServiceOrderModel order;
  final WorkerPortalController? controller;

  static Future<void> show(
    BuildContext context, {
    required ServiceOrderModel order,
    WorkerPortalController? controller,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Workspace Keputusan Diagnosa',
      subtitle: 'Order ${order.orderNumber} · ${order.serviceTitle}',
      stickyFooter: ServioButton.primary(
        label: 'Selesai Tinjau Keputusan',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: WorkerDiagnosisDecisionSheet(
        order: order,
        controller: controller,
      ),
    );
  }

  @override
  State<WorkerDiagnosisDecisionSheet> createState() =>
      _WorkerDiagnosisDecisionSheetState();
}

class _WorkerDiagnosisDecisionSheetState
    extends State<WorkerDiagnosisDecisionSheet> {
  String _presence = 'PRESENT';
  final List<WorkerLegacyAdditionalWorkLine> _additionalItems =
      <WorkerLegacyAdditionalWorkLine>[];
  bool _showAddWorkForm = false;
  final TextEditingController _workTitleController = TextEditingController();
  final TextEditingController _workPriceController = TextEditingController(
    text: '125000',
  );
  String? _addWorkError;
  String _providerAuthStatus = 'NOT_REQUIRED';
  LegacySparepartChoice _sparepartChoice = LegacySparepartChoice.providerOwned;
  bool _isMandatory = true;
  bool _partnerActionDone = false;

  static const int _partnerPartPrice = 145000;
  static const int _partnerShippingFee = 20000;
  static const int _providerPartPrice = 95000;

  @override
  void initState() {
    super.initState();
    final saved = widget.controller?.decisionSnapshotForJob(widget.order.id);
    if (saved != null) {
      _presence = saved.presenceMode;
      _additionalItems.addAll(saved.additionalItems);
      _providerAuthStatus = saved.providerAuthStatus;
      _sparepartChoice = saved.sparepartChoice;
      _isMandatory = saved.isMandatory;
      _partnerActionDone = saved.partnerActionDone;
    }
  }

  void _persistSnapshot({
    String? timelineTitle,
    String? timelineDescription,
  }) {
    widget.controller?.saveLegacyDecision(
      widget.order.id,
      WorkerLegacyDecisionSnapshot(
        presenceMode: _presence,
        additionalItems: List<WorkerLegacyAdditionalWorkLine>.unmodifiable(
          _additionalItems,
        ),
        providerAuthStatus: _providerAuthStatus,
        sparepartChoice: _sparepartChoice,
        isMandatory: _isMandatory,
        partnerActionDone: _partnerActionDone,
      ),
      timelineTitle: timelineTitle,
      timelineDescription: timelineDescription,
    );
  }

  @override
  void dispose() {
    _workTitleController.dispose();
    _workPriceController.dispose();
    super.dispose();
  }

  int get _baseServiceFee =>
      widget.order.workTotal > 0 ? widget.order.workTotal : 150000;

  int get _additionalTotal =>
      _additionalItems.fold<int>(0, (sum, item) => sum + item.price);

  bool get _requiresProviderAuth => _additionalTotal > 100000;

  int get _serviceOrderSubtotal =>
      _baseServiceFee +
      _additionalTotal +
      (_sparepartChoice == LegacySparepartChoice.providerOwned
          ? _providerPartPrice
          : 0);

  int get _productOrderSubtotal =>
      _sparepartChoice == LegacySparepartChoice.partnerStore
      ? (_partnerPartPrice + _partnerShippingFee)
      : 0;

  int get _combinedGrandTotal => _serviceOrderSubtotal + _productOrderSubtotal;

  bool get _isExecutionEligible =>
      widget.order.isExecutionPaid &&
      (!_requiresProviderAuth || _providerAuthStatus == 'SUBMITTED');

  void _addAdditionalWork() {
    final title = _workTitleController.text.trim();
    final price = int.tryParse(_workPriceController.text.trim()) ?? 0;
    if (title.isEmpty || price <= 0) {
      setState(() => _addWorkError = 'Nama pekerjaan & biaya wajib diisi.');
      return;
    }
    setState(() {
      _additionalItems.add(
        WorkerLegacyAdditionalWorkLine(
          id: 'add-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          price: price,
        ),
      );
      if (_additionalTotal > 100000 && _providerAuthStatus != 'SUBMITTED') {
        _providerAuthStatus = 'PENDING_AUTH';
      }
      _workTitleController.clear();
      _workPriceController.text = '125000';
      _addWorkError = null;
      _showAddWorkForm = false;
    });
    _persistSnapshot();
    FloatingToast.show(
      context,
      message: 'Pekerjaan tambahan "$title" ditambahkan ke draft.',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _PresenceSection(
          presence: _presence,
          onChanged: (next) {
            setState(() => _presence = next);
            _persistSnapshot();
          },
        ),
        const SizedBox(height: AppSpacing.md),
        _AdditionalScopeSection(
          baseServiceFee: _baseServiceFee,
          items: _additionalItems,
          additionalTotal: _additionalTotal,
          showAddWorkForm: _showAddWorkForm,
          workTitleController: _workTitleController,
          workPriceController: _workPriceController,
          addWorkError: _addWorkError,
          onToggleAddForm: () =>
              setState(() => _showAddWorkForm = !_showAddWorkForm),
          onAddWork: _addAdditionalWork,
          onRemoveItem: (id) {
            setState(
              () => _additionalItems.removeWhere((e) => e.id == id),
            );
            _persistSnapshot();
          },
        ),
        if (_requiresProviderAuth) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: _providerAuthStatus == 'SUBMITTED'
                  ? colors.successSubtle
                  : colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: (_providerAuthStatus == 'SUBMITTED'
                        ? colors.success
                        : colors.warning)
                    .withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _providerAuthStatus == 'SUBMITTED'
                      ? 'Otorisasi Biaya Tambahan (> Rp 100.000) Diajukan ke Provider'
                      : 'Perubahan biaya memerlukan otorisasi Provider (Pekerjaan Tambahan > Rp 100.000)',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_providerAuthStatus != 'SUBMITTED') ...[
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.workerHighContrast(
                    key: const Key('legacy_provider_auth_button'),
                    label: 'AJUKAN OTORISASI KE PROVIDER',
                    icon: PhosphorIconsBold.shieldCheck,
                    workerTone: WorkerButtonTone.warning,
                    onPressed: () {
                      setState(() => _providerAuthStatus = 'SUBMITTED');
                      _persistSnapshot(
                        timelineTitle:
                            'Otorisasi Biaya Tambahan (> Rp 100.000) Diajukan',
                        timelineDescription:
                            'Tambahan biaya ${CurrencyFormatter.formatIdr(_additionalTotal)} menunggu persetujuan Provider.',
                      );
                      FloatingToast.show(
                        context,
                        message:
                            'Pengajuan otorisasi biaya tambahan diteruskan ke Provider Bengkel.',
                        type: ToastType.success,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          '3. Keputusan Suku Cadang & Material',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final choice in LegacySparepartChoice.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: InkWell(
              onTap: () {
                setState(() {
                  _sparepartChoice = choice;
                  _partnerActionDone = false;
                });
                _persistSnapshot();
              },
              borderRadius: AppRadius.inputAll,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: _sparepartChoice == choice
                      ? colors.skyLight
                      : colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(
                    color: _sparepartChoice == choice
                        ? colors.primaryBright
                        : colors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _sparepartChoice == choice
                          ? PhosphorIconsFill.radioButton
                          : PhosphorIconsRegular.circle,
                      size: 18,
                      color: _sparepartChoice == choice
                          ? colors.primaryBright
                          : colors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            choice.title,
                            style: textTheme.caption.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            choice.subtitle,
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
            ),
          ),
        if (_sparepartChoice != LegacySparepartChoice.none) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Tingkat Urgensi Komponen (Criticality):',
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _CriticalityChip(
                  label: 'Opsional',
                  subtitle: 'Servis lanjut jika ditolak',
                  selected: !_isMandatory,
                  onTap: () {
                    setState(() => _isMandatory = false);
                    _persistSnapshot();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _CriticalityChip(
                  label: 'Wajib (Mandatory)',
                  subtitle: 'Tertahan jika part kosong',
                  selected: _isMandatory,
                  onTap: () {
                    setState(() => _isMandatory = true);
                    _persistSnapshot();
                  },
                ),
              ),
            ],
          ),
          if (_sparepartChoice == LegacySparepartChoice.partnerStore) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: _presence == 'PRESENT'
                  ? (_partnerActionDone
                        ? 'Pesanan Part Mitra Diteruskan'
                        : 'Tampilkan ke Customer di Tempat')
                  : (_partnerActionDone
                        ? 'Rekomendasi Terkirim ke Aplikasi Klien'
                        : 'Kirim Rekomendasi ke Aplikasi Klien'),
              onPressed: () {
                setState(() => _partnerActionDone = true);
                _persistSnapshot();
                FloatingToast.show(
                  context,
                  message: _presence == 'PRESENT'
                      ? 'Konfirmasi part mitra di tempat tercatat.'
                      : 'Rekomendasi sparepart dikirim ke HP pelanggan.',
                  type: ToastType.success,
                );
              },
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.md),
        _OneReceiptSummaryBox(
          serviceSubtotal: _serviceOrderSubtotal,
          productSubtotal: _productOrderSubtotal,
          combinedTotal: _combinedGrandTotal,
          isExecutionEligible: _isExecutionEligible,
        ),
      ],
    );
  }
}

class _PresenceSection extends StatelessWidget {
  const _PresenceSection({required this.presence, required this.onChanged});

  final String presence;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kehadiran Pelanggan di Lokasi',
            style: textTheme.caption.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Pelanggan di Tempat (PRESENT)'),
                selected: presence == 'PRESENT',
                onSelected: (_) => onChanged('PRESENT'),
              ),
              ChoiceChip(
                label: const Text('Tidak Hadir (ABSENT)'),
                selected: presence == 'ABSENT',
                onSelected: (_) => onChanged('ABSENT'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdditionalScopeSection extends StatelessWidget {
  const _AdditionalScopeSection({
    required this.baseServiceFee,
    required this.items,
    required this.additionalTotal,
    required this.showAddWorkForm,
    required this.workTitleController,
    required this.workPriceController,
    required this.addWorkError,
    required this.onToggleAddForm,
    required this.onAddWork,
    required this.onRemoveItem,
  });

  final int baseServiceFee;
  final List<WorkerLegacyAdditionalWorkLine> items;
  final int additionalTotal;
  final bool showAddWorkForm;
  final TextEditingController workTitleController;
  final TextEditingController workPriceController;
  final String? addWorkError;
  final VoidCallback onToggleAddForm;
  final VoidCallback onAddWork;
  final ValueChanged<String> onRemoveItem;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Lingkup & Biaya Tambahan',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ServioButton.outline(
                key: const Key('legacy_toggle_add_work_button'),
                label: showAddWorkForm ? 'Tutup Form' : 'Tambah Pekerjaan',
                icon: PhosphorIconsRegular.plus,
                isExpanded: false,
                onPressed: onToggleAddForm,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Biaya Jasa Pokok: ${CurrencyFormatter.formatIdr(baseServiceFee)} · Tambahan: ${CurrencyFormatter.formatIdr(additionalTotal)}',
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          if (showAddWorkForm) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioTextField(
              key: const Key('legacy_add_work_title_field'),
              controller: workTitleController,
              label: 'Nama Pekerjaan Tambahan',
              hint: 'Contoh: Pengelasan Pipa & Balancing Fan',
            ),
            const SizedBox(height: AppSpacing.xs),
            ServioTextField(
              key: const Key('legacy_add_work_price_field'),
              controller: workPriceController,
              label: 'Estimasi Biaya (Rp)',
              keyboardType: TextInputType.number,
              errorText: addWorkError,
            ),
            const SizedBox(height: AppSpacing.sm),
            ServioButton.primary(
              key: const Key('legacy_confirm_add_work_button'),
              label: 'Tambahkan ke Draft',
              onPressed: onAddWork,
            ),
          ],
          for (final item in items) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.title} (+${CurrencyFormatter.formatIdr(item.price)})',
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => onRemoveItem(item.id),
                  icon: Icon(
                    PhosphorIconsRegular.trash,
                    size: 16,
                    color: colors.error,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CriticalityChip extends StatelessWidget {
  const _CriticalityChip({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? colors.skyLight : colors.surfaceSoft,
          borderRadius: AppRadius.inputAll,
          border: Border.all(
            color: selected ? colors.primaryBright : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: textTheme.microLabel.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _OneReceiptSummaryBox extends StatelessWidget {
  const _OneReceiptSummaryBox({
    required this.serviceSubtotal,
    required this.productSubtotal,
    required this.combinedTotal,
    required this.isExecutionEligible,
  });

  final int serviceSubtotal;
  final int productSubtotal;
  final int combinedTotal;
  final bool isExecutionEligible;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                '4. One Receipt (Order Jasa + Order Produk)',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              StatusBadge(
                label: isExecutionEligible
                    ? 'Siap Dikerjakan (Eligible)'
                    : 'Tertahan: Otorisasi / Bayar',
                tone: isExecutionEligible
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Subtotal Order Jasa:',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                Text(
                  CurrencyFormatter.formatIdr(serviceSubtotal),
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Subtotal Order Produk Mitra:',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                Text(
                  CurrencyFormatter.formatIdr(productSubtotal),
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: AppSpacing.md, color: colors.border),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Total Keseluruhan Konteks Servis:',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(combinedTotal),
                  style: AppTypography.tabularStyle(
                    textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
