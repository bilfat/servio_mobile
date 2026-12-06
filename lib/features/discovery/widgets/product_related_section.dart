import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_services.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import 'discovery_filter_pill.dart';
import 'product_card.dart';
import 'service_card.dart';

enum _RelatedTab { services, products }

/// Related `Jasa Terkait` & `Produk Serupa` tabbed section for [ProductDetailScreen] (`CUST-07`).
class ProductRelatedSection extends StatefulWidget {
  const ProductRelatedSection({
    super.key,
    required this.product,
    required this.locationController,
    required this.onAddRelatedProduct,
  });

  final ProductItemModel product;
  final LocationController locationController;
  final ValueChanged<ProductItemModel> onAddRelatedProduct;

  @override
  State<ProductRelatedSection> createState() => _ProductRelatedSectionState();
}

class _ProductRelatedSectionState extends State<ProductRelatedSection> {
  _RelatedTab _tab = _RelatedTab.services;

  List<ServiceItemModel> get _relatedServices {
    final matching = MockServices.byDomain(widget.product.domainId);
    return (matching.isNotEmpty ? matching : MockServices.all)
        .take(3)
        .toList(growable: false);
  }

  List<ProductItemModel> get _relatedProducts {
    final matching = MockProducts.all
        .where(
          (p) =>
              p.id != widget.product.id && p.domainId == widget.product.domainId,
        )
        .toList(growable: false);
    if (matching.isNotEmpty) return matching.take(3).toList(growable: false);
    return MockProducts.all
        .where((p) => p.id != widget.product.id)
        .take(3)
        .toList(growable: false);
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
          for (var i = 0; i < services.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            ServiceCard(
              service: services[i],
              distanceKm: DistanceCalculator.calculateKm(
                active.latitude,
                active.longitude,
                services[i].latitude,
                services[i].longitude,
              ),
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.serviceDetail(services[i].id),
              ),
              onProviderTap: () => Navigator.of(context).pushNamed(
                RouteNames.providerStorefront(services[i].providerId),
              ),
            ),
          ]
        else
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            ProductCard(
              product: products[i],
              distanceKm: DistanceCalculator.calculateKm(
                active.latitude,
                active.longitude,
                products[i].latitude,
                products[i].longitude,
              ),
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.productDetail(products[i].id),
              ),
              onAddToCart: () => widget.onAddRelatedProduct(products[i]),
              onMerchantTap: () => Navigator.of(context).pushNamed(
                RouteNames.merchantStorefront(products[i].merchantId),
              ),
            ),
          ],
      ],
    );
  }
}
