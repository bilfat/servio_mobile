import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_count_badge.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/product_model.dart';
import '../models/storefront_model.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/discovery_two_column_grid.dart';
import '../widgets/product_card.dart';
import '../widgets/reviews_distribution_section.dart';
import '../widgets/service_detail_sections.dart';
import '../widgets/storefront_hero_header.dart';

enum _MerchantTab { catalog, reviews }
enum _MerchantSort { featured, priceAsc, priceDesc }

/// Merchant Storefront screen (`CUST-08`) with Dark Hero, Katalog Produk, & Reputasi tabs.
class MerchantStorefrontScreen extends StatefulWidget {
  const MerchantStorefrontScreen({
    super.key,
    required this.merchantId,
    this.session,
    this.locationController,
    this.cartController,
    this.catalogController,
  });

  final String merchantId;
  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;
  final DiscoveryCatalogController? catalogController;

  @override
  State<MerchantStorefrontScreen> createState() =>
      _MerchantStorefrontScreenState();
}

class _MerchantStorefrontScreenState extends State<MerchantStorefrontScreen> {
  final TextEditingController _searchController = TextEditingController();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;
  CartController? _ownedCart;

  _MerchantTab _activeTab = _MerchantTab.catalog;
  _MerchantSort _sort = _MerchantSort.featured;
  String? _selectedCategoryId;
  bool _readyStockOnly = false;
  String _query = '';
  int? _selectedRatingFilter;

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  CartController get _cart =>
      widget.cartController ?? (_ownedCart ??= CartController());

  @override
  void initState() {
    super.initState();
    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(catalog.loadMerchantStorefront(widget.merchantId));
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedSession?.dispose();
    _ownedLocation?.dispose();
    _ownedCart?.dispose();
    super.dispose();
  }

  List<ProductItemModel> _filteredProducts(String merchantId) {
    final q = _query.trim().toLowerCase();
    final source = (widget.catalogController?.products ?? MockProducts.all)
        .where((p) => p.merchantId == merchantId);
    final list = source.where((p) {
      if (_readyStockOnly && !p.hasStock) return false;
      if (_selectedCategoryId != null && p.categoryId != _selectedCategoryId) {
        return false;
      }
      if (q.isEmpty) return true;
      return p.title.toLowerCase().contains(q) ||
          p.brandName.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case _MerchantSort.featured:
        list.sort((a, b) => b.soldCount.compareTo(a.soldCount));
      case _MerchantSort.priceAsc:
        list.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case _MerchantSort.priceDesc:
        list.sort((a, b) => b.minPrice.compareTo(a.minPrice));
    }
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

  void _handleContact(MerchantStorefrontModel merchant) {
    showStorefrontContactSheet(
      context,
      storeName: merchant.name,
      phoneDisplay: merchant.phoneDisplay,
      operatingHours: merchant.operatingHours,
      onStartChat: () {
        if (!_session.isAuthenticated || _session.isGuest) {
          showGuestBookingGateSheet(
            context,
            title: 'Masuk untuk Menghubungi Toko',
            subtitle: 'Masuk untuk chat langsung dengan ${merchant.name}',
          );
          return;
        }
        Navigator.of(context).pushNamed(
          RouteNames.chatWith(
            partnerId: merchant.id,
            partnerName: merchant.name,
            partnerRole: 'merchant',
            organizationId: merchant.id,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final catalog = widget.catalogController;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        _cart,
        if (catalog != null) catalog,
      ]),
      builder: (context, _) {
        final merchant =
            catalog?.findMerchantById(widget.merchantId) ??
            MockProvidersMerchants.findMerchantById(widget.merchantId);

        if (merchant == null) {
          return FocusedPageScaffold(
            title: 'Profil Toko',
            body: EmptyStateView(
              title: 'Toko Tidak Ditemukan',
              message: 'Merchant sparepart yang Anda cari tidak tersedia.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final reviews =
            catalog?.reviewsForBusiness(merchant.id) ??
            MockProvidersMerchants.reviewsForBusiness(merchant.id);
        final summary =
            catalog?.ratingSummaryForBusiness(merchant.id) ??
            MockProvidersMerchants.ratingSummaryForBusiness(merchant.id);
        final active = _location.activeLocation;
        final distanceKm = DistanceCalculator.calculateKm(
          active.latitude,
          active.longitude,
          merchant.latitude,
          merchant.longitude,
        );
        final products = _filteredProducts(merchant.id);

        return FocusedPageScaffold(
          title: merchant.name,
          subtitle: merchant.city,
          actions: [
            IconButton(
              onPressed: () => Navigator.of(context).pushNamed(RouteNames.cart),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Keranjang',
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    PhosphorIconsRegular.shoppingCartSimple,
                    size: 22,
                    color: colors.textPrimary,
                  ),
                  if (_cart.totalItemCount > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: ServioCountBadge(count: _cart.totalItemCount),
                    ),
                ],
              ),
            ),
          ],
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              StorefrontHeroHeader.merchant(
                merchant: merchant,
                distanceKm: distanceKm,
                onRatingTap: () =>
                    setState(() => _activeTab = _MerchantTab.reviews),
                onShareTap: () => showStorefrontShareSheet(
                  context,
                  storeName: merchant.name,
                  shareUrl: 'https://servio.id/merchants/${merchant.id}',
                ),
                onContactTap: () => _handleContact(merchant),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  DiscoveryFilterPill(
                    key: const ValueKey('merchant_tab_catalog'),
                    label: 'Katalog Produk',
                    icon: PhosphorIconsRegular.package,
                    trailingBadge: '${products.length}',
                    selected: _activeTab == _MerchantTab.catalog,
                    onTap: () =>
                        setState(() => _activeTab = _MerchantTab.catalog),
                  ),
                  DiscoveryFilterPill(
                    key: const ValueKey('merchant_tab_reviews'),
                    label: 'Reputasi & Ulasan',
                    icon: PhosphorIconsFill.star,
                    trailingBadge: '${reviews.length}',
                    selected: _activeTab == _MerchantTab.reviews,
                    onTap: () =>
                        setState(() => _activeTab = _MerchantTab.reviews),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_activeTab == _MerchantTab.catalog) ...[
                ServioTextField(
                  controller: _searchController,
                  hint: 'Cari produk di ${merchant.name}...',
                  prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                  onChanged: (value) => setState(() => _query = value),
                  suffix: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: 'Hapus pencarian',
                          icon: Icon(
                            PhosphorIconsRegular.x,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DiscoveryFilterPill(
                        label: 'Kategori Etalase',
                        selected: _selectedCategoryId == null,
                        onTap: () =>
                            setState(() => _selectedCategoryId = null),
                      ),
                      for (final cat
                          in (catalog?.productCategories ??
                              MockCategoriesDomains.productCategories)) ...[
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          key: ValueKey('merchant_cat_${cat.id}'),
                          label: cat.name,
                          selected: _selectedCategoryId == cat.id,
                          onTap: () => setState(
                            () => _selectedCategoryId =
                                _selectedCategoryId == cat.id ? null : cat.id,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DiscoveryFilterPill(
                        label: 'Stok Ready Saja',
                        selected: _readyStockOnly,
                        onTap: () =>
                            setState(() => _readyStockOnly = !_readyStockOnly),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Unggulan',
                        selected: _sort == _MerchantSort.featured,
                        onTap: () =>
                            setState(() => _sort = _MerchantSort.featured),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Termurah',
                        selected: _sort == _MerchantSort.priceAsc,
                        onTap: () =>
                            setState(() => _sort = _MerchantSort.priceAsc),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Termahal',
                        selected: _sort == _MerchantSort.priceDesc,
                        onTap: () =>
                            setState(() => _sort = _MerchantSort.priceDesc),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (products.isEmpty)
                  EmptyStateView(
                    title: 'Produk Tidak Ditemukan',
                    message:
                        'Tidak ada produk yang sesuai dengan pencarian atau stok.',
                    actionLabel: 'Reset Filter',
                    onAction: () {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _readyStockOnly = false;
                      });
                    },
                  )
                else
                  DiscoveryTwoColumnGrid<ProductItemModel>(
                    entries: products,
                    itemBuilder: (product) => ProductCard(
                      product: product,
                      distanceKm: DistanceCalculator.calculateKm(
                        active.latitude,
                        active.longitude,
                        product.latitude,
                        product.longitude,
                      ),
                      onTap: () => Navigator.of(context).pushNamed(
                        RouteNames.productDetail(product.id),
                      ),
                      onAddToCart: () => _addProductToCart(product),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                const StorefrontTrustRow(
                  items: [
                    '100% Suku Cadang Asli',
                    'Garansi Retur Resmi',
                    'Escrow Servio Aman',
                  ],
                ),
              ] else
                ReviewsDistributionSection(
                  summary: summary,
                  reviews: reviews,
                  selectedRatingFilter: _selectedRatingFilter,
                  onRatingFilterChanged: (star) =>
                      setState(() => _selectedRatingFilter = star),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
