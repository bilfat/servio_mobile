import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../after_sales/models/after_sales_enums.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_models.dart';

/// Opens the `ProductReturnModal` bottom sheet (`CUST-19`).
Future<bool?> showProductReturnModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Ajukan Retur Barang',
    subtitle: '${order.orderNumber} · ${order.merchantName}',
    child: ProductReturnModal(controller: controller, order: order),
  );
}

/// Interactive `05A` product return & refund modal with item selection, quantity clamping,
/// `REFUND | REPLACEMENT` solution, >=10 char description, and 3-photo attachment cap.
class ProductReturnModal extends StatefulWidget {
  const ProductReturnModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<ProductReturnModal> createState() => _ProductReturnModalState();
}

class _ProductReturnModalState extends State<ProductReturnModal> {
  static const List<String> _reasons = [
    'Barang rusak / cacat saat diterima',
    'Tidak sesuai pesanan / salah varian',
    'Jumlah barang dalam paket kurang',
    'Segel terbuka / produk bermasalah',
  ];

  final TextEditingController _descController = TextEditingController();
  late final Set<String> _selectedProductIds;
  final List<String> _photoLabels = <String>[];
  int _returnQuantity = 1;
  String _chosenSolution = 'REFUND';
  String _selectedReason = _reasons.first;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _selectedProductIds = widget.order.items.isNotEmpty
        ? {widget.order.items.first.productId}
        : <String>{};
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  int get _maxReturnQty {
    var total = 0;
    for (final item in widget.order.items) {
      if (_selectedProductIds.contains(item.productId)) {
        total += item.quantity;
      }
    }
    return total;
  }

  void _toggleItem(String productId) {
    AppMotion.selectionHaptic();
    setState(() {
      if (_selectedProductIds.contains(productId)) {
        _selectedProductIds.remove(productId);
      } else {
        _selectedProductIds.add(productId);
      }
      final maxQty = _maxReturnQty;
      if (maxQty <= 0) {
        _returnQuantity = 1;
      } else {
        _returnQuantity = _returnQuantity.clamp(1, maxQty);
      }
      _formError = null;
    });
  }

  void _adjustQty(int delta) {
    final maxQty = _maxReturnQty;
    if (maxQty <= 0) return;
    AppMotion.selectionHaptic();
    setState(() {
      _returnQuantity = (_returnQuantity + delta).clamp(1, maxQty);
    });
  }

  void _addSimulatedPhoto() {
    if (_photoLabels.length >= 3) return;
    AppMotion.lightHaptic();
    setState(() {
      _photoLabels.add('retur_bukti_${_photoLabels.length + 1}.jpg');
    });
  }

  void _removePhoto(int index) {
    AppMotion.selectionHaptic();
    setState(() {
      _photoLabels.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (_selectedProductIds.isEmpty) {
      setState(() => _formError = 'Pilih minimal 1 produk untuk diretur.');
      return;
    }
    final description = _descController.text.trim();
    if (description.length < 10) {
      setState(
        () => _formError = 'Deskripsi kendala wajib minimal 10 karakter.',
      );
      return;
    }

    final clampedQty = _returnQuantity.clamp(1, _maxReturnQty);
    AppMotion.mediumHaptic();

    final afterSales = widget.controller.afterSalesController;
    if (afterSales != null && afterSales.hasRemoteSupport) {
      final selectedItem = widget.order.items.firstWhere(
        (item) => _selectedProductIds.contains(item.productId),
        orElse: () => widget.order.items.first,
      );
      final orderItemId = selectedItem.orderItemId ?? selectedItem.productId;
      final created = await afterSales.submitReturnCaseRemote(
        orderId: widget.order.id,
        orderItemId: orderItemId,
        quantity: clampedQty,
        chosenSolution: _chosenSolution == 'REPLACEMENT'
            ? ClaimSolutionType.replacement
            : ClaimSolutionType.refund,
        reasonCode: _selectedReason,
        description: description,
        evidencePhotos: List<String>.unmodifiable(_photoLabels),
      );
      if (!mounted) return;
      if (created == null) {
        setState(
          () => _formError =
              afterSales.syncError ??
              'Pengajuan retur gagal. Pastikan status order memenuhi syarat.',
        );
        return;
      }
      widget.controller.submitProductReturn(
        widget.order.id,
        itemProductIds: _selectedProductIds.toList(growable: false),
        returnQuantity: clampedQty,
        chosenSolution: _chosenSolution,
        reason: _selectedReason,
        description: description,
        photoLabels: List<String>.unmodifiable(_photoLabels),
      );
      if (!mounted) return;
      FloatingToast.show(
        context,
        message: 'Retur ${created.caseNumber} berhasil dikirim ke toko.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }

    final updated = widget.controller.submitProductReturn(
      widget.order.id,
      itemProductIds: _selectedProductIds.toList(growable: false),
      returnQuantity: clampedQty,
      chosenSolution: _chosenSolution,
      reason: _selectedReason,
      description: description,
      photoLabels: List<String>.unmodifiable(_photoLabels),
    );
    if (!mounted) return;
    if (updated == null) {
      setState(
        () => _formError =
            'Pengajuan retur gagal. Pastikan status order memenuhi syarat.',
      );
      return;
    }
    FloatingToast.show(
      context,
      message: _chosenSolution == 'REFUND'
          ? 'Pengajuan retur & refund S-Pay berhasil dikirim.'
          : 'Pengajuan tukar barang berhasil dikirim ke toko.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final maxQty = _maxReturnQty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '1. Pilih Barang yang Diretur',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final item in widget.order.items)
          _SelectableItemTile(
            title: item.title,
            subtitle: '${item.variantName} · Dibeli ${item.quantity}x',
            selected: _selectedProductIds.contains(item.productId),
            onTap: () => _toggleItem(item.productId),
          ),
        const SizedBox(height: AppSpacing.md),
        _QuantityStepperRow(
          quantity: maxQty > 0 ? _returnQuantity.clamp(1, maxQty) : 0,
          maxQuantity: maxQty,
          onDecrement: () => _adjustQty(-1),
          onIncrement: () => _adjustQty(1),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          '2. Pilih Solusi Retur',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _ChoiceChipButton(
              label: 'Refund ke S-Pay',
              selected: _chosenSolution == 'REFUND',
              onTap: () => setState(() => _chosenSolution = 'REFUND'),
            ),
            _ChoiceChipButton(
              label: 'Tukar Barang Baru',
              selected: _chosenSolution == 'REPLACEMENT',
              onTap: () => setState(() => _chosenSolution = 'REPLACEMENT'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          '3. Alasan Retur',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: _selectedReason,
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: AppRadius.inputAll,
              borderSide: BorderSide(color: colors.border),
            ),
          ),
          items: [
            for (final reason in _reasons)
              DropdownMenuItem<String>(
                value: reason,
                child: Text(
                  reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedReason = val);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _descController,
          label: '4. Deskripsi Kendala (Min. 10 Karakter)',
          hint: 'Jelaskan kondisi barang atau kerusakan secara detail',
          maxLines: 3,
          errorText: _formError,
          onChanged: (_) {
            if (_formError != null) setState(() => _formError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '5. Foto Bukti (${_photoLabels.length}/3)',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_photoLabels.length >= 3)
              const StatusBadge(
                label: 'Maksimal 3 foto',
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_photoLabels.isNotEmpty) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < _photoLabels.length; i++)
                Chip(
                  label: Text(
                    _photoLabels[i],
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  deleteIcon: const Icon(PhosphorIconsRegular.x, size: 16),
                  onDeleted: () => _removePhoto(i),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        ServioButton.outline(
          label: 'Tambah Foto Bukti (${_photoLabels.length}/3)',
          icon: PhosphorIconsRegular.cameraPlus,
          onPressed: _photoLabels.length < 3 ? _addSimulatedPhoto : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Pengajuan Retur',
          icon: PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _SelectableItemTile extends StatelessWidget {
  const _SelectableItemTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.inputAll,
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? colors.skyLight : colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: selected ? colors.primaryBright : colors.border,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.inputAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: selected,
                      onChanged: (_) => onTap(),
                      activeColor: colors.primary,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: textTheme.bodySecondary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: textTheme.caption.copyWith(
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
        ),
      ),
    );
  }
}

class _QuantityStepperRow extends StatelessWidget {
  const _QuantityStepperRow({
    required this.quantity,
    required this.maxQuantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final int maxQuantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(
            'Jumlah Retur (Maks $maxQuantity)',
            style: AppTypography.tabularStyle(
              textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: quantity > 1 ? onDecrement : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Kurangi Jumlah Retur',
                icon: const Icon(PhosphorIconsRegular.minusCircle, size: 22),
              ),
              Text(
                '$quantity',
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
              IconButton(
                onPressed: quantity < maxQuantity ? onIncrement : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Tambah Jumlah Retur',
                icon: const Icon(PhosphorIconsRegular.plusCircle, size: 22),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: ChoiceChip(
        label: Text(
          label,
          style: textTheme.caption.copyWith(
            color: selected ? colors.primaryBright : colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
