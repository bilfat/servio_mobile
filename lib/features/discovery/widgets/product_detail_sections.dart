import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_model.dart';
import '../models/storefront_model.dart';
import 'discovery_filter_pill.dart';

/// Header summary card for [ProductDetailScreen] showing dynamic variant price, SKU, & stock.
class ProductSummaryCard extends StatelessWidget {
  const ProductSummaryCard({
    super.key,
    required this.product,
    required this.selectedVariant,
  });

  final ProductItemModel product;
  final ProductVariantModel? selectedVariant;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final priceText = selectedVariant != null
        ? CurrencyFormatter.formatIdr(selectedVariant!.price)
        : product.maxPrice > product.minPrice
        ? '${CurrencyFormatter.formatIdr(product.minPrice)} - ${CurrencyFormatter.formatIdr(product.maxPrice)}'
        : CurrencyFormatter.formatIdr(product.minPrice);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(
                label: product.brandName,
                tone: StatusBadgeTone.primary,
                compact: true,
              ),
              if (selectedVariant != null)
                StatusBadge(
                  label: selectedVariant!.inStock
                      ? 'Stok ${selectedVariant!.stock}'
                      : 'Stok Habis',
                  tone: !selectedVariant!.inStock
                      ? StatusBadgeTone.error
                      : selectedVariant!.stock <= 5
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.success,
                  compact: true,
                ),
              if (product.hasWarranty)
                StatusBadge(
                  label: 'Garansi ${product.warrantyDays} Hari',
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            product.title,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(PhosphorIconsFill.star, size: 15, color: colors.warning),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${product.rating.toStringAsFixed(1)} (${product.reviewCount} ulasan) · ${product.soldCount} terjual',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            priceText,
            style: AppTypography.tabularStyle(
              textTheme.h2.copyWith(color: colors.primaryBright),
            ),
          ),
          if (selectedVariant != null) ...[
            const SizedBox(height: 2),
            Text(
              'SKU: ${selectedVariant!.sku}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            product.description,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Interactive variant selector + compatibility chips + technical specs card (`CUST-07`).
class ProductVariantsAndSpecsCard extends StatelessWidget {
  const ProductVariantsAndSpecsCard({
    super.key,
    required this.product,
    required this.selectedVariantIndex,
    required this.onVariantSelected,
  });

  final ProductItemModel product;
  final int selectedVariantIndex;
  final ValueChanged<int> onVariantSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final selectedVariant = product.variants.isNotEmpty
        ? product.variants[selectedVariantIndex.clamp(
            0,
            product.variants.length - 1,
          )]
        : null;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.variants.isNotEmpty) ...[
            Text(
              'Pilih Varian (${product.variants.length})',
              style: textTheme.h3.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < product.variants.length; i++)
                  DiscoveryFilterPill(
                    label: product.variants[i].inStock
                        ? product.variants[i].name
                        : '${product.variants[i].name} (Habis)',
                    selected: i == selectedVariantIndex,
                    onTap: () => onVariantSelected(i),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (selectedVariant != null &&
              selectedVariant.compatibilities.isNotEmpty) ...[
            Text(
              'Kompatibilitas Perangkat / Kendaraan',
              style: textTheme.h3.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final compat in selectedVariant.compatibilities)
                  StatusBadge(
                    label: compat,
                    tone: StatusBadgeTone.neutral,
                    icon: PhosphorIconsRegular.checkCircle,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (product.specs.isNotEmpty) ...[
            Text(
              'Spesifikasi Teknis',
              style: textTheme.h3.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final entry in product.specs.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        entry.key,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 6,
                      child: Text(
                        entry.value,
                        textAlign: TextAlign.end,
                        style: textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Warranty info card for [ProductDetailScreen] (`CUST-07`).
class ProductWarrantyCard extends StatelessWidget {
  const ProductWarrantyCard({super.key, required this.product});

  final ProductItemModel product;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.successSubtle,
              borderRadius: AppRadius.inputAll,
            ),
            child: Icon(
              PhosphorIconsFill.shieldCheck,
              size: 20,
              color: colors.success,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.hasWarranty
                      ? 'Garansi ${product.warrantyDays} Hari & Proteksi Escrow'
                      : 'Proteksi Retur Platform Servio',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  product.warrantySummary,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusBadge(
                      label: 'Durasi ${product.warrantyDays} Hari',
                      tone: StatusBadgeTone.info,
                      compact: true,
                    ),
                    const StatusBadge(
                      label: 'Retur Mudah 7 Hari',
                      tone: StatusBadgeTone.success,
                      compact: true,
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

/// Tappable merchant mini-card linking to `/merchants/:id`.
class ProductMerchantMiniCard extends StatelessWidget {
  const ProductMerchantMiniCard({
    super.key,
    required this.merchant,
    required this.distanceKm,
    required this.onTap,
  });

  final MerchantStorefrontModel merchant;
  final double distanceKm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardAll,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.sky,
                    borderRadius: AppRadius.inputAll,
                  ),
                  child: Text(
                    merchant.avatarInitials,
                    style: textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        merchant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${merchant.city} · ${DistanceCalculator.formatDistance(distanceKm)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '★ ${merchant.rating.toStringAsFixed(1)} (${merchant.reviewCount} ulasan) · ${merchant.soldCount} terjual',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Lihat Toko',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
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

/// Sticky bottom bar for [ProductDetailScreen] with qty stepper, `Chat Toko`, `+ Keranjang` & `Beli Sekarang`.
class ProductStickyActionBar extends StatelessWidget {
  const ProductStickyActionBar({
    super.key,
    required this.isEligible,
    required this.inStock,
    required this.onAddToCart,
    required this.onBuyNow,
    this.onChatMerchant,
    this.addToCartButtonKey,
    this.quantity = 1,
    this.maxStock = 99,
    this.onQuantityChanged,
  });

  final bool isEligible;
  final bool inStock;
  final VoidCallback? onAddToCart;
  final VoidCallback? onBuyNow;
  final VoidCallback? onChatMerchant;
  final Key? addToCartButtonKey;
  final int quantity;
  final int maxStock;
  final ValueChanged<int>? onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final canOrder = isEligible && inStock;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isEligible) ...[
            Text(
              'Di luar jangkauan pengiriman. Ubah lokasi pengiriman untuk memesan.',
              textAlign: TextAlign.center,
              style: textTheme.microLabel.copyWith(color: colors.error),
            ),
            const SizedBox(height: AppSpacing.xs),
          ] else if (!inStock) ...[
            Text(
              'Stok varian terpilih habis. Pilih varian lain yang tersedia.',
              textAlign: TextAlign.center,
              style: textTheme.microLabel.copyWith(color: colors.warning),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (onQuantityChanged != null && inStock) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Jumlah Beli',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const ValueKey('product_detail_qty_dec'),
                      onPressed: quantity > 1
                          ? () => onQuantityChanged!(quantity - 1)
                          : null,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      icon: const Icon(PhosphorIconsRegular.minus, size: 16),
                    ),
                    Text(
                      '$quantity',
                      key: const ValueKey('product_detail_qty_value'),
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('product_detail_qty_inc'),
                      onPressed: quantity < maxStock
                          ? () => onQuantityChanged!(quantity + 1)
                          : null,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      icon: const Icon(PhosphorIconsRegular.plus, size: 16),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final useCompactStack =
                  onChatMerchant != null &&
                  (constraints.maxWidth < 395 || textScale > 1.15);
              final chatButton = ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                child: ServioButton.outline(
                  key: const ValueKey('product_detail_chat_btn'),
                  label: 'Chat Toko',
                  icon: PhosphorIconsRegular.chatCircleDots,
                  isExpanded: useCompactStack,
                  onPressed: onChatMerchant,
                ),
              );
              final orderRow = Row(
                children: [
                  Expanded(
                    child: KeyedSubtree(
                      key: addToCartButtonKey,
                      child: ServioButton.outline(
                        label: '+ Keranjang',
                        onPressed: canOrder ? onAddToCart : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ServioButton.primary(
                      label: 'Beli Sekarang',
                      useBrandGradient: canOrder,
                      onPressed: canOrder ? onBuyNow : null,
                    ),
                  ),
                ],
              );
              if (useCompactStack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    chatButton,
                    const SizedBox(height: AppSpacing.xs),
                    orderRow,
                  ],
                );
              }
              return Row(
                children: [
                  if (onChatMerchant != null) ...[
                    chatButton,
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(child: orderRow),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
