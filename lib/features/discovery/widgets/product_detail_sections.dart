import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_model.dart';
import '../models/storefront_model.dart';
import '../services/discovery_review_mappers.dart';
import 'discovery_filter_pill.dart';
import 'product_delivery_status_box.dart';

/// TikTok Shop / Shopee price + title + trust anchor header card for [ProductDetailScreen] (`CUST-07`).
class ProductSummaryCard extends StatelessWidget {
  const ProductSummaryCard({
    super.key,
    required this.product,
    required this.selectedVariant,
    this.onReviewsTap,
  });

  final ProductItemModel product;
  final ProductVariantModel? selectedVariant;
  final VoidCallback? onReviewsTap;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  priceText,
                  style: AppTypography.tabularStyle(
                    textTheme.h1.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const StatusBadge(
                label: 'Escrow S-Pay',
                tone: StatusBadgeTone.success,
                icon: PhosphorIconsFill.shieldCheck,
                compact: true,
              ),
            ],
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
            product.title,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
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
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              onTap: onReviewsTap,
              borderRadius: AppRadius.xsAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.star,
                      size: 15,
                      color: colors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        product.reviewCount > 0 || product.rating > 0
                            ? '${product.rating.toStringAsFixed(1)} (${product.reviewCount} ulasan) · ${product.soldCount} terjual'
                            : 'Belum ada ulasan · ${product.soldCount} terjual',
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
                    if (onReviewsTap != null)
                      Icon(
                        PhosphorIconsBold.caretRight,
                        size: 13,
                        color: colors.textMuted,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified 1px-divided transaction card combining Variant Selector, Delivery Check, & Warranty row.
class ProductUnifiedTransactionCard extends StatelessWidget {
  const ProductUnifiedTransactionCard({
    super.key,
    required this.product,
    required this.selectedVariantIndex,
    required this.onVariantSelected,
    required this.onOpenVariantPicker,
    required this.locationController,
    required this.isCustomer,
    this.deliveryCheck,
  });

  final ProductItemModel product;
  final int selectedVariantIndex;
  final ValueChanged<int> onVariantSelected;
  final VoidCallback onOpenVariantPicker;
  final LocationController locationController;
  final bool isCustomer;
  final DeliveryCheckResult? deliveryCheck;

  void _openWarrantySheet(BuildContext context) {
    ServioBottomSheet.show<void>(
      context,
      title: 'Detail Garansi Produk',
      subtitle: product.title,
      child: ProductWarrantyCard(product: product, embeddedInSheet: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (product.variants.isNotEmpty) ...[
            Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pilih Varian (${product.variants.length})',
                          style: textTheme.h3.copyWith(color: colors.textPrimary),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: InkWell(
                          onTap: onOpenVariantPicker,
                          borderRadius: AppRadius.xsAll,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Atur Jumlah',
                                  style: textTheme.caption.copyWith(
                                    color: colors.primaryBright,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  PhosphorIconsBold.caretRight,
                                  size: 12,
                                  color: colors.primaryBright,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
          ],
          ProductDeliveryStatusBox(
            product: product,
            locationController: locationController,
            isCustomer: isCustomer,
            embeddedInUnifiedCard: true,
            deliveryCheck: deliveryCheck,
          ),
          Divider(height: 1, thickness: 1, color: colors.border),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('product_detail_warranty_row'),
              onTap: () => _openWarrantySheet(context),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.card),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: colors.successSubtle,
                        borderRadius: AppRadius.inputAll,
                      ),
                      child: Icon(
                        PhosphorIconsFill.shieldCheck,
                        size: 18,
                        color: colors.success,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.hasWarranty
                                ? 'Garansi ${product.warrantyDays} Hari & Retur 7 Hari'
                                : 'Proteksi Retur Platform Servio',
                            style: textTheme.bodySecondary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            product.warrantySummary.trim().isNotEmpty
                                ? product.warrantySummary
                                : 'Jaminan produk sesuai deskripsi & proteksi retur 7 hari',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      PhosphorIconsBold.caretRight,
                      size: 16,
                      color: colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Technical specifications, variant compatibility, and expandable product description (`CUST-07`).
class ProductVariantsAndSpecsCard extends StatefulWidget {
  const ProductVariantsAndSpecsCard({
    super.key,
    required this.product,
    required this.selectedVariantIndex,
    required this.onVariantSelected,
    this.showVariantChips = false,
  });

  final ProductItemModel product;
  final int selectedVariantIndex;
  final ValueChanged<int> onVariantSelected;
  final bool showVariantChips;

  @override
  State<ProductVariantsAndSpecsCard> createState() =>
      _ProductVariantsAndSpecsCardState();
}

class _ProductVariantsAndSpecsCardState
    extends State<ProductVariantsAndSpecsCard> {
  bool _expandedDescription = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final product = widget.product;
    final selectedVariant = product.variants.isNotEmpty
        ? product.variants[widget.selectedVariantIndex.clamp(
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
          if (widget.showVariantChips && product.variants.isNotEmpty) ...[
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
                    selected: i == widget.selectedVariantIndex,
                    onTap: () => widget.onVariantSelected(i),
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
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            'Deskripsi Produk',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            product.description,
            maxLines: _expandedDescription ? null : 3,
            overflow: _expandedDescription
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
          if (product.description.length > 90)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(
                  () => _expandedDescription = !_expandedDescription,
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: const Size(48, 36),
                ),
                child: Text(
                  _expandedDescription ? 'Tampilkan Ringkas' : 'Baca Selengkapnya',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Warranty info card for [ProductDetailScreen] & Warranty detail BottomSheet (`CUST-07`).
class ProductWarrantyCard extends StatelessWidget {
  const ProductWarrantyCard({
    super.key,
    required this.product,
    this.embeddedInSheet = false,
  });

  final ProductItemModel product;
  final bool embeddedInSheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final inner = Row(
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
              const SizedBox(height: 4),
              Text(
                product.warrantySummary,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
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
    );

    if (embeddedInSheet) return inner;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: inner,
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
                  'Kunjungi Toko',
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

/// TikTok Shop / Shopee sticky bottom bar with `Toko`, `Chat`, compact qty, `+ Keranjang` & `Beli Sekarang`.
class ProductStickyActionBar extends StatelessWidget {
  const ProductStickyActionBar({
    super.key,
    required this.isEligible,
    required this.inStock,
    required this.onAddToCart,
    required this.onBuyNow,
    this.onStoreTap,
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
  final VoidCallback? onStoreTap;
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
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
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
                        minWidth: 36,
                        minHeight: 36,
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
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      icon: const Icon(PhosphorIconsRegular.plus, size: 16),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final useCompactStack =
                  constraints.maxWidth < 395 || textScale > 1.15;
              final actionIcons = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onStoreTap != null)
                    _StickyBarIconAction(
                      key: const ValueKey('product_detail_store_btn'),
                      icon: PhosphorIconsRegular.storefront,
                      label: 'Toko',
                      onTap: onStoreTap!,
                    ),
                  if (onChatMerchant != null) ...[
                    if (onStoreTap != null) const SizedBox(width: 4),
                    _StickyBarIconAction(
                      key: const ValueKey('product_detail_chat_btn'),
                      icon: PhosphorIconsRegular.chatCircleDots,
                      label: 'Chat',
                      onTap: onChatMerchant!,
                    ),
                  ],
                ],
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
                  const SizedBox(width: AppSpacing.xs),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [actionIcons],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    orderRow,
                  ],
                );
              }

              return Row(
                children: [
                  if (onStoreTap != null || onChatMerchant != null) ...[
                    actionIcons,
                    const SizedBox(width: AppSpacing.xs),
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

class _StickyBarIconAction extends StatelessWidget {
  const _StickyBarIconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Tooltip(
      message: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.inputAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 19, color: colors.textPrimary),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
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
