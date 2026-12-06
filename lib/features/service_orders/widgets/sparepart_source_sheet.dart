import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Opens the interactive sparepart source selector bottom sheet (`SparepartSourceModal`).
Future<bool?> showSparepartSourceSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Sumber Sparepart',
    subtitle: 'Pilih sumber per item; milik pelanggan dihitung Rp 0',
    child: SparepartSourceSheet(controller: controller, orderId: orderId),
  );
}

/// Interactive per-item sparepart source editor with live subtotal recalculation.
class SparepartSourceSheet extends StatefulWidget {
  const SparepartSourceSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<SparepartSourceSheet> createState() => _SparepartSourceSheetState();
}

class _SparepartSourceSheetState extends State<SparepartSourceSheet> {
  late List<ServiceOrderSparepartItem> _parts;
  late int _workSubtotal;

  @override
  void initState() {
    super.initState();
    final order = widget.controller.findOrderById(widget.orderId);
    final diagnosis = order?.diagnosis;
    _parts = List<ServiceOrderSparepartItem>.of(
      diagnosis?.spareparts ?? const <ServiceOrderSparepartItem>[],
    );
    _workSubtotal = diagnosis?.workSubtotal ?? 0;
  }

  int get _sparepartSubtotal =>
      _parts.fold<int>(0, (sum, part) => sum + part.lineTotal);

  int get _grandEstimate => _workSubtotal + _sparepartSubtotal;

  bool get _hasCustomerOwn =>
      _parts.any((part) => part.source == SparepartSource.customerOwn);

  void _selectSource(int index, SparepartSource source) {
    AppMotion.selectionHaptic();
    setState(() {
      _parts[index] = _parts[index].copyWith(source: source);
    });
  }

  void _save() {
    AppMotion.mediumHaptic();
    final updated = widget.controller.updateSparepartSources(
      widget.orderId,
      _parts,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Sumber sparepart tidak dapat diperbarui pada status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Sumber sparepart diperbarui (v${updated.diagnosis?.version ?? 1}).',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (_parts.isEmpty) {
      return EmptyStateView(
        title: 'Tidak Ada Sparepart',
        message: 'Diagnosa pesanan ini tidak memerlukan penggantian suku cadang.',
        icon: PhosphorIconsRegular.package,
        actionLabel: 'Tutup',
        onAction: () => Navigator.of(context).pop(false),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _parts.length; i++) ...[
          _SparepartItemCard(
            item: _parts[i],
            onChanged: (source) => _selectSource(i, source),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryRow(
                label: 'Subtotal Jasa Kerja',
                value: CurrencyFormatter.formatIdr(_workSubtotal),
              ),
              const SizedBox(height: AppSpacing.xs),
              _SummaryRow(
                label: 'Subtotal Sparepart',
                value: CurrencyFormatter.formatIdr(_sparepartSubtotal),
                valueColor: colors.primaryBright,
              ),
              Divider(height: AppSpacing.lg, color: colors.border),
              _SummaryRow(
                label: 'Total Estimasi Diagnosa',
                value: CurrencyFormatter.formatIdr(_grandEstimate),
                isBold: true,
                valueColor: colors.primaryBright,
              ),
              if (_hasCustomerOwn) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Item milik pelanggan sendiri dihitung Rp 0 dan tidak ditagihkan.',
                  style: textTheme.caption.copyWith(color: colors.success),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Simpan Sumber Sparepart',
          icon: PhosphorIconsRegular.checkCircle,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _SparepartItemCard extends StatelessWidget {
  const _SparepartItemCard({required this.item, required this.onChanged});

  final ServiceOrderSparepartItem item;
  final ValueChanged<SparepartSource> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isOwn = item.source == SparepartSource.customerOwn;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.name} (x${item.quantity})',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'SKU: ${item.sku} · Harga standar ${CurrencyFormatter.formatIdr(item.baseUnitPrice)}',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge(
                label: isOwn
                    ? 'Rp 0'
                    : CurrencyFormatter.formatIdr(item.lineTotal),
                tone: isOwn ? StatusBadgeTone.success : StatusBadgeTone.primary,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final source in SparepartSource.values) ...[
            _SourceOptionTile(
              source: source,
              selected: item.source == source,
              priceLabel: source == SparepartSource.customerOwn
                  ? 'Rp 0'
                  : CurrencyFormatter.formatIdr(
                      item.baseUnitPrice * item.quantity,
                    ),
              onTap: () => onChanged(source),
            ),
            if (source != SparepartSource.values.last)
              const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _SourceOptionTile extends StatelessWidget {
  const _SourceOptionTile({
    required this.source,
    required this.selected,
    required this.priceLabel,
    required this.onTap,
  });

  final SparepartSource source;
  final bool selected;
  final String priceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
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
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? PhosphorIconsFill.radioButton
                        : PhosphorIconsRegular.circle,
                    size: 18,
                    color: selected ? colors.primaryBright : colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      source.label,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    priceLabel,
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: source == SparepartSource.customerOwn
                            ? colors.success
                            : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final style = (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
        .copyWith(
          color: valueColor ?? colors.textPrimary,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
        );

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                .copyWith(
                  color: isBold ? colors.textPrimary : colors.textSecondary,
                  fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(value, style: AppTypography.tabularStyle(style)),
      ],
    );
  }
}
