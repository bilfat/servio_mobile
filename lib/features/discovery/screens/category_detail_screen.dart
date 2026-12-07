import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_services.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/category_domain_model.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import '../widgets/catalog_hero_visual.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/discovery_two_column_grid.dart';
import '../widgets/product_card.dart';
import '../widgets/service_card.dart';

/// Category/Domain detail screen with subcategory chips, Jasa/Produk tabs, and distance sorting (`CUST-03`).
class CategoryDetailScreen extends StatefulWidget {
  const CategoryDetailScreen({
    super.key,
    required this.categoryId,
    this.initialSubcategoryId,
    this.locationController,
    this.cartController,
    this.catalogController,
  });

  final String categoryId;
  final String? initialSubcategoryId;
  final LocationController? locationController;
  final CartController? cartController;
  final DiscoveryCatalogController? catalogController;

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  LocationController? _ownedLocationController;
  CartController? _ownedCartController;
  String? _selectedSubcategoryId;
  late String _activeTab;
  bool _hasUserSelectedTab = false;

  LocationController get _location =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  CartController get _cart =>
      widget.cartController ?? (_ownedCartController ??= CartController());

  ServiceCategoryModel? get _category =>
      widget.catalogController?.findCategoryById(widget.categoryId) ??
      MockCategoriesDomains.findById(widget.categoryId);

  BigDomainModel? get _domain =>
      MockCategoriesDomains.findDomainById(widget.categoryId);

  @override
  void initState() {
    super.initState();
    _selectedSubcategoryId = widget.initialSubcategoryId;
    final cat = _category;
    _activeTab = cat != null && cat.masterCode == 'PRODUK' ? 'PRODUK' : 'JASA';
    final catalog = widget.catalogController;
    catalog?.addListener(_onCatalogUpdated);
    if (catalog != null &&
        catalog.useRemoteApi &&
        !catalog.hasLoadedInitial &&
        !catalog.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_loadRemoteCatalogAndSyncTab(catalog));
      });
    }
  }

  Future<void> _loadRemoteCatalogAndSyncTab(
    DiscoveryCatalogController catalog,
  ) async {
    await catalog.loadInitialCatalog();
    if (!mounted) return;
    _syncTabWithLoadedCategory();
  }

  void _onCatalogUpdated() {
    if (!mounted) return;
    _syncTabWithLoadedCategory();
  }

  void _syncTabWithLoadedCategory() {
    if (!_hasUserSelectedTab &&
        _category?.masterCode == 'PRODUK' &&
        _activeTab != 'PRODUK') {
      setState(() => _activeTab = 'PRODUK');
    }
  }

  @override
  void dispose() {
    widget.catalogController?.removeListener(_onCatalogUpdated);
    _ownedLocationController?.dispose();
    _ownedCartController?.dispose();
    super.dispose();
  }

  List<ServiceSubcategoryModel> get _subcategories {
    final cat = _category;
    if (cat != null) return cat.subcategories;
    final dom = _domain;
    if (dom == null) return const [];
    return (widget.catalogController?.categories ??
            MockCategoriesDomains.allCategories)
        .where((c) => c.domainId == dom.id)
        .expand((c) => c.subcategories)
        .toList(growable: false);
  }

  double _distanceTo(double lat, double lng) {
    final active = _location.activeLocation;
    return DistanceCalculator.calculateKm(
      active.latitude,
      active.longitude,
      lat,
      lng,
    );
  }

  List<ServiceItemModel> get _filteredServices {
    final cat = _category;
    final dom = _domain;
    final source = widget.catalogController?.services ?? MockServices.all;
    final list = source.where((s) {
      if (cat != null && cat.masterCode == 'JASA' && s.categoryId != cat.id) {
        return false;
      }
      if (cat != null && cat.masterCode == 'PRODUK' && s.domainId != cat.domainId) {
        return false;
      }
      if (cat == null && dom != null && s.domainId != dom.id) {
        return false;
      }
      if (_selectedSubcategoryId != null &&
          s.subcategoryId != _selectedSubcategoryId) {
        return false;
      }
      return true;
    }).toList();
    list.sort(
      (a, b) => _distanceTo(a.latitude, a.longitude)
          .compareTo(_distanceTo(b.latitude, b.longitude)),
    );
    return list;
  }

  List<ProductItemModel> get _filteredProducts {
    final cat = _category;
    final dom = _domain;
    final source = widget.catalogController?.products ?? MockProducts.all;
    final list = source.where((p) {
      if (cat != null && cat.masterCode == 'PRODUK' && p.categoryId != cat.id) {
        return false;
      }
      if (cat != null && cat.masterCode == 'JASA') {
        return false;
      }
      if (cat == null && dom != null && p.domainId != dom.id) {
        return false;
      }
      if (_selectedSubcategoryId != null &&
          p.subcategoryId != _selectedSubcategoryId) {
        return false;
      }
      return true;
    }).toList();
    list.sort(
      (a, b) => _distanceTo(a.latitude, a.longitude)
          .compareTo(_distanceTo(b.latitude, b.longitude)),
    );
    return list;
  }

  void _addProductToCart(ProductItemModel product) {
    if (product.variants.isEmpty) return;
    final variant = product.variants.firstWhere(
      (v) => v.inStock,
      orElse: () => product.variants.first,
    );
    if (!variant.inStock) return;
    _cart.addItem(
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
    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        if (widget.catalogController != null) widget.catalogController!,
      ]),
      builder: (context, _) {
        final cat = _category;
        final dom = _domain;
        final title = cat?.name ?? dom?.name ?? 'Detail Kategori';
        final description =
            cat?.description ?? dom?.tagline ?? 'Eksplorasi layanan & sparepart';
        final domainId = cat?.domainId ?? dom?.id ?? 'repair';
        final iconKey = cat?.iconKey ?? dom?.iconKey ?? 'wrench';
        final subcategories = _subcategories;
        final services = _filteredServices;
        final products = _filteredProducts;
        final isServicesTab = _activeTab == 'JASA';

        return FocusedPageScaffold(
          title: title,
          subtitle: '${_location.activeLocation.label} · Urut terdekat',
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _CategoryHeaderCard(
                title: title,
                description: description,
                domainId: domainId,
                iconKey: iconKey,
              ),
              const SizedBox(height: AppSpacing.md),
              if (subcategories.isNotEmpty) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DiscoveryFilterPill(
                        label: 'Semua',
                        selected: _selectedSubcategoryId == null,
                        onTap: () =>
                            setState(() => _selectedSubcategoryId = null),
                      ),
                      for (final sub in subcategories) ...[
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          label: sub.name,
                          selected: _selectedSubcategoryId == sub.id,
                          onTap: () => setState(
                            () => _selectedSubcategoryId = sub.id,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  DiscoveryFilterPill(
                    label: 'Jasa',
                    icon: PhosphorIconsRegular.wrench,
                    trailingBadge: '${services.length}',
                    selected: isServicesTab,
                    onTap: () => setState(() {
                      _hasUserSelectedTab = true;
                      _activeTab = 'JASA';
                    }),
                  ),
                  DiscoveryFilterPill(
                    label: 'Produk',
                    icon: PhosphorIconsRegular.package,
                    trailingBadge: '${products.length}',
                    selected: !isServicesTab,
                    onTap: () => setState(() {
                      _hasUserSelectedTab = true;
                      _activeTab = 'PRODUK';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (isServicesTab)
                if (services.isEmpty)
                  EmptyStateView(
                    title: 'Belum Ada Layanan',
                    message:
                        'Belum ada jasa tersedia untuk filter subkategori ini.',
                    icon: PhosphorIconsRegular.wrench,
                    actionLabel: 'Reset Filter',
                    onAction: () =>
                        setState(() => _selectedSubcategoryId = null),
                  )
                else
                  DiscoveryTwoColumnGrid<ServiceItemModel>(
                    entries: services,
                    itemBuilder: (service) => ServiceCard(
                      service: service,
                      distanceKm: _distanceTo(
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
              else if (products.isEmpty)
                EmptyStateView(
                  title: 'Belum Ada Produk',
                  message:
                      'Belum ada sparepart di kategori ini. Coba lihat tab Jasa.',
                  icon: PhosphorIconsRegular.package,
                  actionLabel: 'Lihat Jasa',
                  onAction: () => setState(() {
                    _hasUserSelectedTab = true;
                    _selectedSubcategoryId = null;
                    _activeTab = 'JASA';
                  }),
                )
              else
                DiscoveryTwoColumnGrid<ProductItemModel>(
                  entries: products,
                  itemBuilder: (product) => ProductCard(
                    product: product,
                    distanceKm: _distanceTo(
                      product.latitude,
                      product.longitude,
                    ),
                    onTap: () => Navigator.of(context).pushNamed(
                      RouteNames.productDetail(product.id),
                    ),
                    onAddToCart: () => _addProductToCart(product),
                    onMerchantTap: () => Navigator.of(context).pushNamed(
                      RouteNames.merchantStorefront(product.merchantId),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryHeaderCard extends StatelessWidget {
  const _CategoryHeaderCard({
    required this.title,
    required this.description,
    required this.domainId,
    required this.iconKey,
  });

  final String title;
  final String description;
  final String domainId;
  final String iconKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = CatalogHeroVisual.resolvePalette(colors, domainId);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [palette.start, palette.end]),
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: palette.accent.withValues(alpha: 0.25)),
            ),
            child: Icon(
              CatalogHeroVisual.resolveIcon(iconKey),
              size: 24,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
