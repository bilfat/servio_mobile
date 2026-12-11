import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/cart_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/widgets/catalog_hero_visual.dart';

/// Single product-variant cart line item with checkbox, stock-clamped stepper, and delete action.
class CartItemRow extends StatelessWidget {
  const CartItemRow({
    super.key,
    required this.item,
    required this.onToggleSelected,
    required this.onQuantityChanged,
    required this.onRemove,
    this.onOpenProduct,
  });

  final CartLineItem item;
  final VoidCallback onToggleSelected;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;
  final VoidCallback? onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final itemKeySuffix = '${item.productId}_${item.variantId}';
    final canDecrement = item.quantity > 1;
    final canIncrement = item.quantity < item.stock;
    final relatedTitle = item.relatedServiceTitle?.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  key: ValueKey('cart_item_checkbox_$itemKeySuffix'),
                  value: item.selected,
                  onChanged: (_) => onToggleSelected(),
                  activeColor: colors.primaryBright,
                  checkColor: ServioColorTokens.onPrimary,
                  side: BorderSide(color: colors.border, width: 1.5),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
              InkWell(
                key: ValueKey('cart_open_product_$itemKeySuffix'),
                onTap: onOpenProduct,
                borderRadius: AppRadius.inputAll,
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: (item.imageUrl != null &&
                          CatalogHeroVisual.isImageUrl(item.imageUrl!))
                      ? ClipRRect(
                          borderRadius: AppRadius.inputAll,
                          child: Image.network(
                            item.imageUrl!.trim(),
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => ServioPhotoPreviewArt(
                              label: item.title,
                              kind: ServioPhotoArtKind.after,
                              height: 52,
                            ),
                          ),
                        )
                      : ServioPhotoPreviewArt(
                          label: item.title,
                          kind: ServioPhotoArtKind.after,
                          height: 52,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onOpenProduct,
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      item.variantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            CurrencyFormatter.formatIdr(item.unitPrice),
                            style: AppTypography.tabularStyle(
                              textTheme.bodySecondary.copyWith(
                                color: colors.primaryBright,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            'Stok: ${item.stock}',
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: item.stock <= 3
                                    ? colors.warning
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (relatedTitle != null && relatedTitle.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      StatusBadge(
                        label: relatedTitle,
                        icon: PhosphorIconsRegular.wrench,
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: ValueKey('cart_delete_$itemKeySuffix'),
                      onPressed: onRemove,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: 'Hapus item',
                      icon: Icon(
                        PhosphorIconsRegular.trash,
                        size: 20,
                        color: colors.error,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: ValueKey('cart_dec_$itemKeySuffix'),
                            onPressed: canDecrement
                                ? () => onQuantityChanged(item.quantity - 1)
                                : null,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: 'Kurangi jumlah',
                            icon: Icon(
                              PhosphorIconsRegular.minus,
                              size: 16,
                              color: canDecrement
                                  ? colors.textPrimary
                                  : colors.textDisabled,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Text(
                              '${item.quantity}',
                              style: AppTypography.tabularStyle(
                                textTheme.bodyPrimary.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            key: ValueKey('cart_inc_$itemKeySuffix'),
                            onPressed: canIncrement
                                ? () => onQuantityChanged(item.quantity + 1)
                                : null,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: 'Tambah jumlah',
                            icon: Icon(
                              PhosphorIconsRegular.plus,
                              size: 16,
                              color: canIncrement
                                  ? colors.textPrimary
                                  : colors.textDisabled,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Subtotal',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatIdr(item.lineTotal),
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
