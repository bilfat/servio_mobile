import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import 'discovery_filter_pill.dart';
import 'discovery_two_column_grid.dart';
import 'product_card.dart';
import 'service_card.dart';

enum _RelatedTab { services, products }
enum _MerchantScope { all, sameMerchant, otherMerchants }

/// Related 1|1 `Jasa Terkait` & `Produk Serupa` tabbed section at bottom of [ProductDetailScreen] (`CUST-07`).
class ProductRelatedSection extends StatefulWidget {
  const ProductRelatedSection({
    super.key,
    required this.product,
    required this.locationController,
    required this.onAddRelatedProduct,
    this.cartTargetKey,
    this.catalogController,
  });

  final ProductItemModel product;
  final LocationController locationController;
  final ValueChanged<ProductItemModel> onAddRelatedProduct;
  final GlobalKey? cartTargetKey;
  final DiscoveryCatalogController? catalogController;

  @override
  State<ProductRelatedSection> createState() => _ProductRelatedSectionState();
}

class _ProductRelatedSectionState extends State<ProductRelatedSection> {
  _RelatedTab _tab = _RelatedTab.services;
  _MerchantScope _merchantScope = _MerchantScope.all;

  List<ServiceItemModel> get _relatedServices {
    final catalog = widget.catalogController;
    if (catalog == null) return const <ServiceItemModel>[];
    return catalog.relatedServicesForProduct(widget.product);
  }

  List<ProductItemModel> get _relatedProducts {
    final catalog = widget.catalogController;
    if (catalog == null) return const <ProductItemModel>[];
    final source = [
      ...catalog.relatedProductsForProduct(widget.product),
      ...catalog.products,
    ];
    final seen = <String>{widget.product.id};
    final deduped = <ProductItemModel>[];
    for (final p in source) {
      if (seen.add(p.id)) deduped.add(p);
    }
    final scoped = switch (_merchantScope) {
      _MerchantScope.sameMerchant => deduped.where(
        (p) => p.merchantId == widget.product.merchantId,
      ),
      _MerchantScope.otherMerchants => deduped.where(
        (p) => p.merchantId != widget.product.merchantId,
      ),
      _MerchantScope.all => deduped.where(
        (p) => p.domainId == widget.product.domainId,
      ),
    }.toList(growable: false);
    if (scoped.isNotEmpty) return scoped.take(4).toList(growable: false);
    if (_merchantScope == _MerchantScope.all) {
      return deduped.take(4).toList(growable: false);
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final active = widget.locationController.activeLocation;
    final services = _relatedServices;
    final products = _relatedProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Rekomendasi Terkait',
          style: textTheme.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            DiscoveryFilterPill(
              label: 'Jasa Terkait',
              trailingBadge: '${services.length}',
              selected: _tab == _RelatedTab.services,
              onTap: () => setState(() => _tab = _RelatedTab.services),
            ),
            DiscoveryFilterPill(
              label: 'Produk Serupa',
              trailingBadge: '${products.length}',
              selected: _tab == _RelatedTab.products,
              onTap: () => setState(() => _tab = _RelatedTab.products),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (_tab == _RelatedTab.services)
          DiscoveryTwoColumnGrid<ServiceItemModel>(
            entries: services,
            itemBuilder: (service) => ServiceCard(
              service: service,
              distanceKm: DistanceCalculator.calculateKm(
                active.latitude,
                active.longitude,
                service.latitude,
                service.longitude,
              ),
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.serviceDetail(service.id),
              ),
              onProviderTap: () => Navigator.of(context).pushNamed(
                RouteNames.providerStorefront(service.providerId),
              ),
            ),
          )
        else ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              DiscoveryFilterPill(
                label: 'Semua Toko',
                selected: _merchantScope == _MerchantScope.all,
                onTap: () => setState(() => _merchantScope = _MerchantScope.all),
              ),
              DiscoveryFilterPill(
                key: const ValueKey('related_scope_same_merchant'),
                label: 'Toko Ini',
                selected: _merchantScope == _MerchantScope.sameMerchant,
                onTap: () => setState(
                  () => _merchantScope = _MerchantScope.sameMerchant,
                ),
              ),
              DiscoveryFilterPill(
                key: const ValueKey('related_scope_other_merchants'),
                label: 'Merchant Lain',
                selected: _merchantScope == _MerchantScope.otherMerchants,
                onTap: () => setState(
                  () => _merchantScope = _MerchantScope.otherMerchants,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (products.isEmpty)
            Text(
              'Belum ada produk tambahan pada filter toko ini.',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            )
          else
            DiscoveryTwoColumnGrid<ProductItemModel>(
              entries: products,
              itemBuilder: (item) => ProductCard(
                product: item,
                distanceKm: DistanceCalculator.calculateKm(
                  active.latitude,
                  active.longitude,
                  item.latitude,
                  item.longitude,
                ),
                cartTargetKey: widget.cartTargetKey,
                onTap: () => Navigator.of(context).pushNamed(
                  RouteNames.productDetail(item.id),
                ),
                onAddToCart: () => widget.onAddRelatedProduct(item),
                onMerchantTap: () => Navigator.of(context).pushNamed(
                  RouteNames.merchantStorefront(item.merchantId),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
