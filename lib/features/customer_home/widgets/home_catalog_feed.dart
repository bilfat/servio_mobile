import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../data/mock/mock_services.dart';
import '../../../features/discovery/controllers/discovery_catalog_controller.dart';
import '../../../features/discovery/models/product_model.dart';
import '../../../features/discovery/models/service_model.dart';
import '../../../features/discovery/models/storefront_model.dart';
import '../../../features/discovery/widgets/discovery_two_column_grid.dart';
import '../../../features/discovery/widgets/product_card.dart';
import '../../../features/discovery/widgets/provider_card.dart';
import '../../../features/discovery/widgets/service_card.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/shimmer_skeleton.dart';

/// Feed tab segments inside [HomeCatalogFeed].
enum HomeFeedTab {
  services,
  products,
  providers;

  String get label => switch (this) {
        HomeFeedTab.services => 'Jasa Terdekat',
        HomeFeedTab.products => 'Produk & Sparepart',
        HomeFeedTab.providers => 'Teknisi Terpercaya',
      };
}

/// Shopee-style distance-sorted Super-Home catalog feed (`CUST-01`).
class HomeCatalogFeed extends StatefulWidget {
  const HomeCatalogFeed({
    super.key,
    required this.locationController,
    required this.cartController,
    required this.onServiceTap,
    required this.onProductTap,
    required this.onProviderTap,
    required this.onProviderBookTap,
    required this.onMerchantTap,
    required this.onViewAllTap,
    required this.onChangeLocationTap,
    this.isLoading = false,
    this.cartTargetKey,
    this.catalogController,
  });

  final LocationController locationController;
  final CartController cartController;
  final ValueChanged<ServiceItemModel> onServiceTap;
  final ValueChanged<ProductItemModel> onProductTap;
  final ValueChanged<ProviderStorefrontModel> onProviderTap;
  final ValueChanged<ProviderStorefrontModel> onProviderBookTap;
  final ValueChanged<String> onMerchantTap;
  final ValueChanged<HomeFeedTab> onViewAllTap;
  final VoidCallback onChangeLocationTap;
  final bool isLoading;
  final GlobalKey? cartTargetKey;
  final DiscoveryCatalogController? catalogController;

  @override
  State<HomeCatalogFeed> createState() => _HomeCatalogFeedState();
}

class _HomeCatalogFeedState extends State<HomeCatalogFeed> {
  HomeFeedTab _selectedTab = HomeFeedTab.services;

  List<({T item, double distanceKm})> _nearestEntries<T>(
    List<T> source,
    ActiveLocation loc,
    double Function(T item) latitudeOf,
    double Function(T item) longitudeOf,
    int limit,
  ) {
    final items = source
        .map(
          (entry) => (
            item: entry,
            distanceKm: DistanceCalculator.calculateKm(
              loc.latitude,
              loc.longitude,
              latitudeOf(entry),
              longitudeOf(entry),
            ),
          ),
        )
        .where((entry) => entry.distanceKm <= AppConstants.maxCoverageRadiusKm)
        .toList();
    items.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return items.take(limit).toList(growable: false);
  }

  void _handleAddToCart(ProductItemModel product) {
    if (product.variants.isEmpty) return;
    final variant = product.variants.firstWhere(
      (v) => v.inStock,
      orElse: () => product.variants.first,
    );
    if (!variant.inStock) return;

    widget.cartController.addItem(
      productId: product.id,
      variantId: variant.id,
      title: product.title,
      variantName: variant.name,
      merchantId: product.merchantId,
      merchantName: product.merchantName,
      unitPrice: variant.price,
      stock: variant.stock,
    );
    FloatingToast.show(
      context,
      message: '${product.title} ditambahkan ke keranjang',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.locationController,
        if (widget.catalogController != null) widget.catalogController!,
      ]),
      builder: (context, _) {
        final loc = widget.locationController.activeLocation;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Rekomendasi Terdekat',
                    style: textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                ),
                InkWell(
                  onTap: () => widget.onViewAllTap(_selectedTab),
                  borderRadius: AppRadius.xsAll,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      'Lihat Semua >',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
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
              children: HomeFeedTab.values
                  .map(
                    (tab) => _FeedSegmentPill(
                      label: tab.label,
                      selected: _selectedTab == tab,
                      onTap: () => setState(() => _selectedTab = tab),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.isLoading)
              const _FeedLoadingSkeleton()
            else
              _buildActiveFeedBody(loc),
          ],
        );
      },
    );
  }

  Widget _buildActiveFeedBody(ActiveLocation loc) {
    final catalog = widget.catalogController;
    switch (_selectedTab) {
      case HomeFeedTab.services:
        final services = _nearestEntries<ServiceItemModel>(
          catalog?.services ?? MockServices.all,
          loc,
          (s) => s.latitude,
          (s) => s.longitude,
          6,
        );
        if (services.isEmpty) {
          return _OutOfCoverageEmpty(onChangeLocation: widget.onChangeLocationTap);
        }
        return DiscoveryTwoColumnGrid<({ServiceItemModel item, double distanceKm})>(
          entries: services,
          itemBuilder: (entry) => ServiceCard(
            service: entry.item,
            distanceKm: entry.distanceKm,
            onTap: () => widget.onServiceTap(entry.item),
            onProviderTap: () => widget.onProviderTap(
              catalog?.findProviderById(entry.item.providerId) ??
                  (catalog != null && catalog.useRemoteApi
                      ? ProviderStorefrontModel(
                          id: entry.item.providerId,
                          name: entry.item.providerName,
                          avatarInitials: entry.item.providerName.isNotEmpty
                              ? entry.item.providerName[0].toUpperCase()
                              : 'M',
                          cityCode: entry.item.supportedCities.isNotEmpty
                              ? entry.item.supportedCities.first
                              : loc.cityCode,
                          city: entry.item.providerCity,
                          address: entry.item.providerCity,
                          operatingHours: '08:00 - 17:00 WIB',
                          rating: entry.item.rating,
                          reviewCount: entry.item.completedJobs,
                          completedJobs: entry.item.completedJobs,
                          workRadiusKm: 25,
                          latitude: entry.item.latitude,
                          longitude: entry.item.longitude,
                          specialties: <String>[entry.item.domainId],
                          phoneDisplay: '-',
                          description: entry.item.description,
                          domainIds: <String>[entry.item.domainId],
                        )
                      : MockProvidersMerchants.findProviderById(
                            entry.item.providerId,
                          ) ??
                          MockProvidersMerchants.providers.first),
            ),
          ),
        );
      case HomeFeedTab.products:
        final products = _nearestEntries<ProductItemModel>(
          catalog?.products ?? MockProducts.all,
          loc,
          (p) => p.latitude,
          (p) => p.longitude,
          6,
        );
        if (products.isEmpty) {
          return _OutOfCoverageEmpty(onChangeLocation: widget.onChangeLocationTap);
        }
        return DiscoveryTwoColumnGrid<({ProductItemModel item, double distanceKm})>(
          entries: products,
          itemBuilder: (entry) => ProductCard(
            key: ValueKey('home_product_${entry.item.id}'),
            product: entry.item,
            distanceKm: entry.distanceKm,
            cartTargetKey: widget.cartTargetKey,
            onTap: () => widget.onProductTap(entry.item),
            onAddToCart: () => _handleAddToCart(entry.item),
            onMerchantTap: () => widget.onMerchantTap(entry.item.merchantId),
          ),
        );
      case HomeFeedTab.providers:
        final providers = _nearestEntries<ProviderStorefrontModel>(
          catalog?.providers ?? MockProvidersMerchants.providers,
          loc,
          (p) => p.latitude,
          (p) => p.longitude,
          4,
        );
        if (providers.isEmpty) {
          return _OutOfCoverageEmpty(onChangeLocation: widget.onChangeLocationTap);
        }
        return Column(
          children: [
            for (var i = 0; i < providers.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              ProviderCard(
                provider: providers[i].item,
                distanceKm: providers[i].distanceKm,
                onViewProfile: () => widget.onProviderTap(providers[i].item),
                onBook: () => widget.onProviderBookTap(providers[i].item),
              ),
            ],
          ],
        );
    }
  }
}

class _FeedSegmentPill extends StatelessWidget {
  const _FeedSegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.sky : colors.surfaceCard,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySecondary.copyWith(
                  color: selected ? colors.primaryBright : colors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedLoadingSkeleton extends StatelessWidget {
  const _FeedLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ShimmerSkeleton(height: 196, borderRadius: AppRadius.card),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: ShimmerSkeleton(height: 196, borderRadius: AppRadius.card),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: ShimmerSkeleton(height: 196, borderRadius: AppRadius.card),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: ShimmerSkeleton(height: 196, borderRadius: AppRadius.card),
            ),
          ],
        ),
      ],
    );
  }
}

class _OutOfCoverageEmpty extends StatelessWidget {
  const _OutOfCoverageEmpty({required this.onChangeLocation});

  final VoidCallback onChangeLocation;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      icon: PhosphorIconsRegular.mapPinLine,
      title: 'Belum Ada Layanan Terdekat',
      message:
          'Lokasi aktif saat ini berada di luar radius jangkauan 80 km dari mitra terdaftar.',
      actionLabel: 'Ganti Lokasi',
      onAction: onChangeLocation,
    );
  }
}
