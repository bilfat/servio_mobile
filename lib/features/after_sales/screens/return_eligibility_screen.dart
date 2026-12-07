import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/return_eligibility_cards.dart';

/// Return Eligibility Checker screen (`CUST-25`, `/returns/new`).
class ReturnEligibilityScreen extends StatefulWidget {
  const ReturnEligibilityScreen({
    super.key,
    this.controller,
    this.initialOrderId = 'prd-ord-204',
    this.initialOrderItemId = 'item-01',
  });

  final AfterSalesController? controller;
  final String initialOrderId;
  final String initialOrderItemId;

  @override
  State<ReturnEligibilityScreen> createState() =>
      _ReturnEligibilityScreenState();
}

class _ReturnEligibilityScreenState extends State<ReturnEligibilityScreen> {
  static const List<String> _presetItemIds = ['item-01', 'item-02', 'item-03'];

  AfterSalesController? _ownedController;
  late final TextEditingController _orderIdController;
  late final TextEditingController _orderItemIdController;
  final TextEditingController _customReasonController = TextEditingController();
  ReturnReasonCode _reason = ReturnReasonCode.defective;
  ReturnConditionClaim _condition = ReturnConditionClaim.defectiveManufacture;
  int _quantity = 1;
  bool _hasUnboxingVideo = true;
  String _resolutionType = 'REFUND';
  final List<String> _photos = ['foto_bukti_unboxing_1.jpg'];
  ReturnEligibilityResult? _result;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    _orderIdController = TextEditingController(text: widget.initialOrderId);
    _orderItemIdController = TextEditingController(
      text: widget.initialOrderItemId,
    );
  }

  @override
  void dispose() {
    _orderIdController.dispose();
    _orderItemIdController.dispose();
    _customReasonController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _evaluate() {
    final itemId = _orderItemIdController.text.trim().isEmpty
        ? 'item-01'
        : _orderItemIdController.text.trim();
    final verdict = _controller.evaluateReturnEligibility(
      orderId: _orderIdController.text.trim(),
      orderItemId: itemId,
      quantity: _quantity,
      reason: _reason,
      condition: _condition,
      hasUnboxingVideo: _hasUnboxingVideo,
    );
    setState(() => _result = verdict);
  }

  void _addPhoto() {
    if (_photos.length >= 3) return;
    setState(() {
      _photos.add('foto_bukti_retur_${_photos.length + 1}.jpg');
    });
  }

  Future<void> _proceedToSubmitReturn() async {
    final res = _result;
    if (res == null || !res.canReturn) return;
    final orderId = _orderIdController.text.trim().isEmpty
        ? 'prd-ord-204'
        : _orderIdController.text.trim();
    final itemId = _orderItemIdController.text.trim().isEmpty
        ? 'item-01'
        : _orderItemIdController.text.trim();
    final solution = _resolutionType == 'EXCHANGE' ? 'REPLACEMENT' : 'REFUND';
    final desc = _reason == ReturnReasonCode.other &&
            _customReasonController.text.trim().length >= 10
        ? _customReasonController.text.trim()
        : 'Pengajuan retur item $itemId dengan alasan ${_reason.labelId} (${_condition.labelId}).';

    if (_controller.hasRemoteSupport) {
      final created = await _controller.submitReturnCaseRemote(
        orderId: orderId,
        orderItemId: itemId,
        quantity: res.eligibleQuota > 0 ? res.eligibleQuota : _quantity,
        chosenSolution: _resolutionType == 'EXCHANGE'
            ? ClaimSolutionType.replacement
            : ClaimSolutionType.refund,
        reasonCode: _reason.name.toUpperCase(),
        description: desc,
        evidencePhotos: _photos,
      );
      if (!mounted) return;
      if (created == null) {
        FloatingToast.show(
          context,
          message: _controller.syncError ?? 'Pengajuan retur gagal dikirim.',
          type: ToastType.error,
        );
        return;
      }
      FloatingToast.show(
        context,
        message: 'Pengajuan retur ${created.caseNumber} berhasil dibuat ($solution).',
        type: ToastType.success,
      );
      Navigator.of(context).pushNamed(RouteNames.returnDetail(created.id));
      return;
    }

    final returnId = 'ret-elig-${orderId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}';
    _controller.registerProductReturn(
      returnId: returnId,
      orderId: orderId,
      orderNumber: '#${orderId.toUpperCase()}',
      itemTitle: 'Item Pesanan $itemId',
      partnerName: 'Mitra Resmi SERVIO',
      returnQuantity: res.eligibleQuota > 0 ? res.eligibleQuota : _quantity,
      chosenSolution: solution,
      reason: _reason.labelId,
      description: desc,
      refundAmount: 185000,
      photoLabels: _photos,
    );
    FloatingToast.show(
      context,
      message: 'Pengajuan retur $returnId berhasil dibuat ($solution).',
      type: ToastType.success,
    );
    Navigator.of(context).pushNamed(RouteNames.returnDetail(returnId));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Cek Kelayakan Retur',
      subtitle: 'Evaluasi syarat pengembalian barang sebelum kirim ke QC',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ServioTextField(
                        controller: _orderIdController,
                        label: 'ID Order',
                        prefixIcon: PhosphorIconsRegular.receipt,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ServioTextField(
                        key: const Key('return_order_item_id_field'),
                        controller: _orderItemIdController,
                        label: 'ID Item Order',
                        hint: 'Contoh: item-01',
                        prefixIcon: PhosphorIconsRegular.package,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final itemId in _presetItemIds)
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(itemId),
                        selected: _orderItemIdController.text.trim() == itemId,
                        onSelected: (_) => setState(
                          () => _orderItemIdController.text = itemId,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Jumlah Diretur',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(PhosphorIconsRegular.minusCircle),
                    ),
                    Text(
                      '$_quantity',
                      style: AppTypography.tabularStyle(
                        textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _quantity++),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(PhosphorIconsRegular.plusCircle),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Alasan Retur',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<ReturnReasonCode>(
                  initialValue: _reason,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.inputAll,
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                  items: [
                    for (final code in ReturnReasonCode.values)
                      DropdownMenuItem(value: code, child: Text(code.labelId)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _reason = val);
                  },
                ),
                if (_reason == ReturnReasonCode.other) ...[
                  const SizedBox(height: AppSpacing.md),
                  ServioTextField(
                    controller: _customReasonController,
                    label: 'Alasan Lainnya',
                    hint: 'Tuliskan alasan spesifik retur...',
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Klaim Kondisi Barang',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<ReturnConditionClaim>(
                  initialValue: _condition,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.inputAll,
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                  items: [
                    for (final claim in ReturnConditionClaim.values)
                      DropdownMenuItem(
                        value: claim,
                        child: Text(claim.labelId),
                      ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _condition = val);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                CheckboxListTile(
                  value: _hasUnboxingVideo,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Saya memiliki Video unboxing lengkap'),
                  onChanged: (val) =>
                      setState(() => _hasUnboxingVideo = val ?? false),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  label: 'Periksa Kelayakan Retur',
                  icon: PhosphorIconsBold.magnifyingGlass,
                  onPressed: _evaluate,
                ),
              ],
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: AppSpacing.md),
            EligibilityResultCard(result: _result!),
            const SizedBox(height: AppSpacing.md),
            Step12HandoffPreviewCard(
              canProceed: _result!.canReturn,
              resolutionType: _resolutionType,
              onResolutionChanged: (val) =>
                  setState(() => _resolutionType = val),
              photos: _photos,
              onAddPhoto: _addPhoto,
              onRemovePhoto: (idx) => setState(() => _photos.removeAt(idx)),
              onProceedToReturn: _proceedToSubmitReturn,
            ),
          ],
        ],
      ),
    );
  }
}
