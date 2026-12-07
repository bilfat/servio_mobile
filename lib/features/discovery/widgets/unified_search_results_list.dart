import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import 'discovery_two_column_grid.dart';
import 'product_card.dart';
import 'provider_card.dart';
import 'service_card.dart';

/// Unified Search segmented scope tabs (`CUST-09`).
enum UnifiedSearchTab { all, services, products, providers }

/// Grouped search result list displaying matching Services, Products, & Providers.
class UnifiedSearchResultsList extends StatelessWidget {
  const UnifiedSearchResultsList({
    super.key,
    required this.activeTab,
    required this.services,
    required this.products,
    required this.providers,
    required this.distanceResolver,
    required this.onAddProductToCart,
    this.onBookProvider,
    this.cartTargetKey,
  });

  final UnifiedSearchTab activeTab;
  final List<ServiceItemModel> services;
  final List<ProductItemModel> products;
  final List<ProviderStorefrontModel> providers;
  final double Function(double latitude, double longitude) distanceResolver;
  final ValueChanged<ProductItemModel> onAddProductToCart;
  final ValueChanged<ProviderStorefrontModel>? onBookProvider;
  final GlobalKey? cartTargetKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final showServices =
        (activeTab == UnifiedSearchTab.all ||
            activeTab == UnifiedSearchTab.services) &&
        services.isNotEmpty;
    final showProducts =
        (activeTab == UnifiedSearchTab.all ||
            activeTab == UnifiedSearchTab.products) &&
        products.isNotEmpty;
    final showProviders =
        (activeTab == UnifiedSearchTab.all ||
            activeTab == UnifiedSearchTab.providers) &&
        providers.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (showServices) ...[
          Text(
            'Jasa Servis (${services.length})',
            style: AppTypography.tabularStyle(
              textTheme.h3.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          DiscoveryTwoColumnGrid<ServiceItemModel>(
            entries: services,
            itemBuilder: (service) => ServiceCard(
              service: service,
              distanceKm: distanceResolver(service.latitude, service.longitude),
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.serviceDetail(service.id),
              ),
              onProviderTap: () => Navigator.of(context).pushNamed(
                RouteNames.providerStorefront(service.providerId),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (showProducts) ...[
          Text(
            'Produk & Sparepart (${products.length})',
            style: AppTypography.tabularStyle(
              textTheme.h3.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          DiscoveryTwoColumnGrid<ProductItemModel>(
            entries: products,
            itemBuilder: (product) => ProductCard(
              product: product,
              distanceKm: distanceResolver(product.latitude, product.longitude),
              cartTargetKey: cartTargetKey,
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.productDetail(product.id),
              ),
              onAddToCart: () => onAddProductToCart(product),
              onMerchantTap: () => Navigator.of(context).pushNamed(
                RouteNames.merchantStorefront(product.merchantId),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (showProviders) ...[
          Text(
            'Mitra Bengkel (${providers.length})',
            style: AppTypography.tabularStyle(
              textTheme.h3.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final provider in providers) ...[
            ProviderCard(
              provider: provider,
              distanceKm: distanceResolver(
                provider.latitude,
                provider.longitude,
              ),
              onViewProfile: () => Navigator.of(context).pushNamed(
                RouteNames.providerStorefront(provider.id),
              ),
              onBook: () {
                if (onBookProvider != null) {
                  onBookProvider!(provider);
                } else {
                  Navigator.of(context).pushNamed(
                    RouteNames.bookingsNewWith(providerId: provider.id),
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}
