import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_model.dart';
import 'discovery_filter_pill.dart';

/// Result returned when the user confirms a variant & quantity in [ProductVariantPickerSheet].
class ProductVariantSelection {
  const ProductVariantSelection({
    required this.variantIndex,
    required this.variant,
    required this.quantity,
  });

  final int variantIndex;
  final ProductVariantModel variant;
  final int quantity;
}

/// Modal variant + quantity picker sheet (`CUST-07`).
class ProductVariantPickerSheet extends StatefulWidget {
  const ProductVariantPickerSheet({
    super.key,
    required this.product,
    required this.initialVariantIndex,
    required this.isOutOfDeliveryRange,
    required this.isBuyNow,
    this.onSelectionChanged,
  });

  final ProductItemModel product;
  final int initialVariantIndex;
  final bool isOutOfDeliveryRange;
  final bool isBuyNow;
  final ValueChanged<ProductVariantSelection>? onSelectionChanged;

  /// Shows [ProductVariantPickerSheet] inside [ServioBottomSheet].
  static Future<ProductVariantSelection?> show(
    BuildContext context, {
    required ProductItemModel product,
    required int initialVariantIndex,
    required bool isOutOfDeliveryRange,
    bool isBuyNow = false,
  }) {
    if (product.variants.isEmpty) return Future.value(null);
    final safeIdx = initialVariantIndex.clamp(0, product.variants.length - 1);
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ServioBottomSheet.show<ProductVariantSelection>(
      context,
      title: 'Pilih Varian & Jumlah',
      subtitle: product.title,
      stickyFooter: Text(
        isOutOfDeliveryRange
            ? 'Di luar jangkauan pengiriman'
            : 'Stok dicek real-time dari ${product.merchantName}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: textTheme.caption.copyWith(
          color: isOutOfDeliveryRange ? colors.error : colors.textSecondary,
        ),
      ),
      child: ProductVariantPickerSheet(
        product: product,
        initialVariantIndex: safeIdx,
        isOutOfDeliveryRange: isOutOfDeliveryRange,
        isBuyNow: isBuyNow,
      ),
    );
  }

  @override
  State<ProductVariantPickerSheet> createState() =>
      _ProductVariantPickerSheetState();
}

class _ProductVariantPickerSheetState extends State<ProductVariantPickerSheet> {
  late int _variantIndex;
  late int _quantity;

  ProductVariantModel get _variant => widget.product.variants[_variantIndex];

  @override
  void initState() {
    super.initState();
    _variantIndex = widget.initialVariantIndex.clamp(
      0,
      widget.product.variants.length - 1,
    );
    _quantity = _variant.inStock ? 1 : 0;
  }

  void _emit() {
    widget.onSelectionChanged?.call(
      ProductVariantSelection(
        variantIndex: _variantIndex,
        variant: _variant,
        quantity: _quantity,
      ),
    );
  }

  void _selectVariant(int index) {
    final nextVariant = widget.product.variants[index];
    setState(() {
      _variantIndex = index;
      _quantity = nextVariant.inStock
          ? (_quantity <= 0 ? 1 : _quantity.clamp(1, nextVariant.stock))
          : 0;
    });
    _emit();
  }

  void _stepQuantity(int delta) {
    if (!_variant.inStock) return;
    final next = (_quantity + delta).clamp(1, _variant.stock);
    if (next == _quantity) return;
    setState(() => _quantity = next);
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final variant = _variant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CurrencyFormatter.formatIdr(variant.price),
                      style: AppTypography.tabularStyle(
                        textTheme.h2.copyWith(color: colors.primaryBright),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'SKU: ${variant.sku}',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: variant.inStock ? 'Stok ${variant.stock}' : 'Stok Habis',
                tone: !variant.inStock
                    ? StatusBadgeTone.error
                    : variant.stock <= 5
                    ? StatusBadgeTone.warning
                    : StatusBadgeTone.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Varian Tersedia',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < widget.product.variants.length; i++)
              DiscoveryFilterPill(
                label: widget.product.variants[i].inStock
                    ? widget.product.variants[i].name
                    : '${widget.product.variants[i].name} (Habis)',
                selected: i == _variantIndex,
                onTap: () => _selectVariant(i),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!variant.inStock)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.errorSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.error.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Stok varian ini sedang habis. Silakan pilih varian lain yang tersedia.',
              style: textTheme.bodySecondary.copyWith(color: colors.error),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jumlah Pembelian',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              _QtyStepButton(
                key: const ValueKey('variant_qty_minus'),
                icon: PhosphorIconsRegular.minus,
                tooltip: 'Kurangi jumlah',
                enabled: _quantity > 1,
                onTap: () => _stepQuantity(-1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  '$_quantity',
                  key: const ValueKey('variant_qty_value'),
                  style: AppTypography.tabularStyle(
                    textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
              _QtyStepButton(
                key: const ValueKey('variant_qty_plus'),
                icon: PhosphorIconsRegular.plus,
                tooltip: 'Tambah jumlah',
                enabled: _quantity < variant.stock,
                onTap: () => _stepQuantity(1),
              ),
            ],
          ),
        if (variant.inStock) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              Text(
                CurrencyFormatter.formatIdr(variant.price * _quantity),
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.primary(
          label: widget.isBuyNow ? 'Beli Sekarang' : '+ Tambah ke Keranjang',
          useBrandGradient:
              variant.inStock && !widget.isOutOfDeliveryRange,
          onPressed: variant.inStock && !widget.isOutOfDeliveryRange
              ? () => Navigator.of(context).pop(
                  ProductVariantSelection(
                    variantIndex: _variantIndex,
                    variant: variant,
                    quantity: _quantity,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

class _QtyStepButton extends StatelessWidget {
  const _QtyStepButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: enabled ? colors.skyLight : colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: enabled
                  ? colors.primaryBright.withValues(alpha: 0.35)
                  : colors.border,
            ),
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: AppRadius.inputAll,
            child: Tooltip(
              message: tooltip,
              child: Icon(
                icon,
                size: 18,
                color: enabled ? colors.primaryBright : colors.textDisabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
