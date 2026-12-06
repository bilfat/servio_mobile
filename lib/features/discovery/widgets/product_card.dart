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

/// Reusable catalog card for a sparepart or equipment listing (`CUST-01`, `CUST-06`).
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
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                KeyedSubtree(
                  key: _flightSourceKey,
                  child: CatalogHeroVisual(
                    domainId: product.domainId,
                    iconKey: product.imageIconKey,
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
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const StatusBadge(
                      label: 'Produk & Part',
                      tone: StatusBadgeTone.primary,
                      icon: PhosphorIconsRegular.package,
                      compact: true,
                    ),
                    if (_isOutOfRange)
                      const StatusBadge(
                        label: 'Di Luar Jangkauan',
                        tone: StatusBadgeTone.error,
                        icon: PhosphorIconsFill.warningCircle,
                        compact: true,
                      ),
                    if (product.hasWarranty)
                      StatusBadge(
                        label: 'Garansi ${product.warrantyDays} Hr',
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${product.variants.length} Varian · ${product.brandName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                _MerchantLinkRow(
                  merchantName: product.merchantName,
                  onTap: widget.onMerchantTap,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.star,
                      size: 14,
                      color: colors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        product.rating > 0
                            ? '${product.rating.toStringAsFixed(1)} (${product.reviewCount}) · ${product.soldCount} terjual'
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
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _formatPriceRange(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.bodyPrimary.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _CompactCartButton(
                  enabled: canAddToCart,
                  onPressed: canAddToCart ? _handleAddToCartPressed : null,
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
          size: 14,
          color: onTap != null ? colors.primaryBright : colors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.xs),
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

class _CompactCartButton extends StatelessWidget {
  const _CompactCartButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final fg = enabled ? colors.primaryBright : colors.textDisabled;
    final bg = enabled ? colors.skyLight : colors.surfaceSoft;
    final borderColor = enabled
        ? colors.primaryBright.withValues(alpha: 0.3)
        : colors.border;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PhosphorIconsRegular.shoppingCartSimple,
                    size: 16,
                    color: fg,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      '+ Keranjang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(
                        color: fg,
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
