import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';

/// Return Eligibility Checker screen (`CUST-25`, `/returns/new`).
class ReturnEligibilityScreen extends StatefulWidget {
  const ReturnEligibilityScreen({
    super.key,
    this.controller,
    this.initialOrderId = 'prd-ord-204',
  });

  final AfterSalesController? controller;
  final String initialOrderId;

  @override
  State<ReturnEligibilityScreen> createState() =>
      _ReturnEligibilityScreenState();
}

class _ReturnEligibilityScreenState extends State<ReturnEligibilityScreen> {
  AfterSalesController? _ownedController;
  late final TextEditingController _orderIdController;
  final TextEditingController _customReasonController = TextEditingController();
  ReturnReasonCode _reason = ReturnReasonCode.defective;
  ReturnConditionClaim _condition = ReturnConditionClaim.defectiveManufacture;
  int _quantity = 1;
  bool _hasUnboxingVideo = false;
  ReturnEligibilityResult? _result;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    _orderIdController = TextEditingController(text: widget.initialOrderId);
  }

  @override
  void dispose() {
    _orderIdController.dispose();
    _customReasonController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _evaluate() {
    final verdict = _controller.evaluateReturnEligibility(
      orderId: _orderIdController.text.trim(),
      quantity: _quantity,
      reason: _reason,
      condition: _condition,
      hasUnboxingVideo: _hasUnboxingVideo,
    );
    setState(() => _result = verdict);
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
                ServioTextField(
                  controller: _orderIdController,
                  label: 'ID Order Barang',
                  prefixIcon: PhosphorIconsRegular.receipt,
                ),
                const SizedBox(height: AppSpacing.md),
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
            _EligibilityResultCard(result: _result!),
          ],
        ],
      ),
    );
  }
}

class _EligibilityResultCard extends StatelessWidget {
  const _EligibilityResultCard({required this.result});

  final ReturnEligibilityResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (result.verdict) {
      ReturnEligibilityVerdict.eligible => StatusBadgeTone.success,
      ReturnEligibilityVerdict.partiallyEligible ||
      ReturnEligibilityVerdict.requiresReview => StatusBadgeTone.warning,
      ReturnEligibilityVerdict.notEligible ||
      ReturnEligibilityVerdict.returnWindowExpired => StatusBadgeTone.error,
    };

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBadge(label: result.verdict.labelId, tone: tone),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Sisa Jendela Retur: ${result.remainingWindowDays} hari · '
            'Kuota Retur: ${result.eligibleQuota} item',
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final req in result.evidenceRequirements) ...[
            Text(
              '• $req',
              style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (result.suggestWarrantyDiversion) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Alihkan ke Garansi Produk',
              icon: PhosphorIconsRegular.shieldCheck,
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.warranties),
            ),
          ],
        ],
      ),
    );
  }
}
