import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/fly_to_cart_overlay.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_model.dart';
import 'catalog_hero_visual.dart';

/// Compact 1|1 catalog card for a sparepart or equipment listing (`CUST-01`, `CUST-06`).
class ProductCard extends StatefulWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.distanceKm,
    required this.onTap,
    this.onAddToCart,
    this.onMerchantTap,
    this.cartTargetKey,
  });

  final ProductItemModel product;
  final double? distanceKm;
  final VoidCallback onTap;
  final VoidCallback? onAddToCart;
  final VoidCallback? onMerchantTap;
  final GlobalKey? cartTargetKey;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  final GlobalKey _flightSourceKey = GlobalKey();

  bool get _isOutOfRange {
    if (widget.distanceKm == null) return false;
    final effectiveRadius = math.min(
      widget.product.maxDeliveryRadiusKm,
      AppConstants.maxCoverageRadiusKm,
    );
    return widget.distanceKm! > effectiveRadius;
  }

  StatusBadge _stockBadge() {
    if (!widget.product.hasStock) {
      return const StatusBadge(
        label: 'Stok Habis',
        tone: StatusBadgeTone.error,
        compact: true,
      );
    }
    if (widget.product.totalStock <= 5) {
      return StatusBadge(
        label: 'Sisa ${widget.product.totalStock}',
        tone: StatusBadgeTone.warning,
        compact: true,
      );
    }
    return const StatusBadge(
      label: 'Stok Siap',
      tone: StatusBadgeTone.success,
      compact: true,
    );
  }

  String _formatPriceRange() {
    final min = widget.product.minPrice;
    final max = widget.product.maxPrice;
    if (max <= min) {
      return CurrencyFormatter.formatIdr(min);
    }
    return '${CurrencyFormatter.formatIdr(min)} - ${CurrencyFormatter.formatIdr(max)}';
  }

  void _handleAddToCartPressed() {
    widget.onAddToCart?.call();
    if (widget.cartTargetKey != null) {
      FlyToCartOverlay.launch(
        context,
        sourceKey: _flightSourceKey,
        targetCartKey: widget.cartTargetKey,
        label: widget.product.title,
        domainId: widget.product.domainId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final product = widget.product;
    final canAddToCart =
        product.hasStock && !_isOutOfRange && widget.onAddToCart != null;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: AppRadius.cardAll,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KeyedSubtree(
                      key: _flightSourceKey,
                      child: CatalogHeroVisual(
                        domainId: product.domainId,
                        iconKey: product.imageIconKey,
                        outerPadding: AppSpacing.sm,
                        topStartBadge: _stockBadge(),
                        topEndBadge: widget.distanceKm != null
                            ? StatusBadge(
                                label: DistanceCalculator.formatDistance(
                                  widget.distanceKm!,
                                ),
                                tone: _isOutOfRange
                                    ? StatusBadgeTone.error
                                    : StatusBadgeTone.neutral,
                                icon: PhosphorIconsRegular.mapPin,
                                compact: true,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (_isOutOfRange) ...[
                      const StatusBadge(
                        label: 'Di Luar Jangkauan',
                        tone: StatusBadgeTone.error,
                        icon: PhosphorIconsFill.warningCircle,
                        compact: true,
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.variants.length} Varian · ${product.brandName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    _MerchantLinkRow(
                      merchantName: product.merchantName,
                      onTap: widget.onMerchantTap,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsFill.star,
                          size: 13,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            product.rating > 0
                                ? '${product.rating.toStringAsFixed(1)} · ${product.soldCount} terjual'
                                : 'Belum ada ulasan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          _formatPriceRange(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.tabularStyle(
                            textTheme.bodyPrimary.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _CompactCartIconButton(
                        key: ValueKey('product_card_add_cart_${product.id}'),
                        enabled: canAddToCart,
                        onPressed:
                            canAddToCart ? _handleAddToCartPressed : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MerchantLinkRow extends StatelessWidget {
  const _MerchantLinkRow({required this.merchantName, this.onTap});

  final String merchantName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final content = Row(
      children: [
        Icon(
          PhosphorIconsRegular.storefront,
          size: 13,
          color: onTap != null ? colors.primaryBright : colors.textSecondary,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            merchantName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(
              color: onTap != null ? colors.primaryBright : colors.textSecondary,
              fontWeight: onTap != null ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.xsAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: content,
      ),
    );
  }
}

class _CompactCartIconButton extends StatelessWidget {
  const _CompactCartIconButton({
    super.key,
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final fg = enabled ? colors.primaryBright : colors.textDisabled;
    final bg = enabled ? colors.skyLight : colors.surfaceSoft;
    final borderColor = enabled
        ? colors.primaryBright.withValues(alpha: 0.35)
        : colors.border;

    return Tooltip(
      message: '+ Keranjang',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.inputAll,
          child: Ink(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: borderColor),
            ),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: AppRadius.inputAll,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(
                  PhosphorIconsBold.shoppingCartSimple,
                  size: 18,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
