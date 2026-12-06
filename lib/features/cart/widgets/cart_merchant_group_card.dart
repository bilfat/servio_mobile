import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/cart_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import 'cart_item_row.dart';

/// Store-grouped shopping cart card with store checkbox, merchant header, and item list.
class CartMerchantGroupCard extends StatelessWidget {
  const CartMerchantGroupCard({
    super.key,
    required this.group,
    required this.onToggleMerchant,
    required this.onToggleItem,
    required this.onQuantityChanged,
    required this.onRemoveItem,
    this.onOpenMerchant,
    this.onOpenProduct,
  });

  final CartStoreGroup group;
  final ValueChanged<bool> onToggleMerchant;
  final ValueChanged<CartLineItem> onToggleItem;
  final void Function(CartLineItem item, int quantity) onQuantityChanged;
  final ValueChanged<CartLineItem> onRemoveItem;
  final VoidCallback? onOpenMerchant;
  final ValueChanged<CartLineItem>? onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  key: ValueKey('cart_store_checkbox_${group.merchantId}'),
                  value: group.allSelected,
                  onChanged: (value) => onToggleMerchant(value ?? false),
                  activeColor: colors.primaryBright,
                  checkColor: ServioColorTokens.onPrimary,
                  side: BorderSide(color: colors.border, width: 1.5),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
              Icon(
                PhosphorIconsFill.storefront,
                size: 18,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: InkWell(
                  key: ValueKey('cart_open_merchant_${group.merchantId}'),
                  onTap: onOpenMerchant,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.merchantName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.h3.copyWith(color: colors.textPrimary),
                        ),
                      ),
                      if (onOpenMerchant != null)
                        Icon(
                          PhosphorIconsRegular.caretRight,
                          size: 16,
                          color: colors.textMuted,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, color: colors.border),
          for (var i = 0; i < group.items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            CartItemRow(
              item: group.items[i],
              onToggleSelected: () => onToggleItem(group.items[i]),
              onQuantityChanged: (qty) => onQuantityChanged(group.items[i], qty),
              onRemove: () => onRemoveItem(group.items[i]),
              onOpenProduct: onOpenProduct != null
                  ? () => onOpenProduct!(group.items[i])
                  : null,
            ),
          ],
          Divider(height: 1, color: colors.border),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Subtotal Toko',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(group.subtotal),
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
