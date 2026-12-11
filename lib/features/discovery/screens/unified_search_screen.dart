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
import '../models/category_domain_model.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/scrollable_empty_state.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/discovery_filter_models.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import '../widgets/discovery_cart_action_button.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/service_detail_sections.dart';
import '../widgets/unified_search_results_list.dart';

export '../widgets/unified_search_results_list.dart' show UnifiedSearchTab;

/// Unified Search screen across Jasa, Produk, & Mitra Bengkel (`CUST-09`).
class UnifiedSearchScreen extends StatefulWidget {
  const UnifiedSearchScreen({
    super.key,
    this.initialQuery,
    this.initialCategory,
    this.session,
    this.locationController,
    this.cartController,
    this.catalogController,
  });

  final String? initialQuery;
  final String? initialCategory;
  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;
  final DiscoveryCatalogController? catalogController;

  @override
  State<UnifiedSearchScreen> createState() => _UnifiedSearchScreenState();
}

class _UnifiedSearchScreenState extends State<UnifiedSearchScreen> {
  static const List<String> _defaultSuggestions = [
    'Cuci AC',
    'Freon R32',
    'MCB Listrik',
    'Pipa Bocor',
    'Deep Cleaning',
    'Tune Up',
  ];

  late final TextEditingController _searchController;
  final GlobalKey _cartActionKey = GlobalKey();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;
  CartController? _ownedCart;

  late SearchFilterCriteria _criteria;
  late UnifiedSearchTab _activeTab;
  late String _query;
  final List<String> _recentKeywords = <String>[];
  Timer? _searchDebounce;
  List<ServiceItemModel>? _remoteFilteredServices;
  List<ProductItemModel>? _remoteFilteredProducts;
  int _remoteSearchSeq = 0;

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  CartController get _cart =>
      widget.cartController ?? (_ownedCart ??= CartController());

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _searchController = TextEditingController(text: _query);

    final catParam = widget.initialCategory?.trim();
    if (catParam == 'providers') {
      _activeTab = UnifiedSearchTab.providers;
      _criteria = SearchFilterCriteria.empty;
    } else if (catParam != null &&
        ServioBigDomains.findById(catParam) != null) {
      _activeTab = UnifiedSearchTab.all;
      _criteria = SearchFilterCriteria(domainId: catParam);
    } else {
      _activeTab = UnifiedSearchTab.all;
      _criteria = SearchFilterCriteria.empty;
    }

    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final active = _location.activeLocation;
        if ((!catalog.hasLoadedInitial ||
                (catalog.services.isEmpty && catalog.products.isEmpty)) &&
            !catalog.isLoading) {
          unawaited(
            catalog.loadInitialCatalog(
              lat: active.latitude,
              lng: active.longitude,
              cityCode: active.cityCode,
            ),
          );
        }
        if (_query.isNotEmpty) {
          unawaited(_triggerRemoteSearch(_query));
        }
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _ownedSession?.dispose();
    _ownedLocation?.dispose();
    _ownedCart?.dispose();
    super.dispose();
  }

  Future<void> _triggerRemoteSearch(String query) async {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final trimmed = query.trim();
    final seq = ++_remoteSearchSeq;
    if (trimmed.isEmpty) {
      if (mounted) {
        setState(() {
          _remoteFilteredServices = null;
          _remoteFilteredProducts = null;
        });
      }
      return;
    }
    final active = _location.activeLocation;
    final results = await Future.wait([
      catalog.loadServicesFiltered(
        search: trimmed,
        lat: active.latitude,
        lng: active.longitude,
        cityCode: active.cityCode,
      ),
      catalog.loadProductsFiltered(
        search: trimmed,
      ),
    ]);
    if (!mounted || seq != _remoteSearchSeq) return;
    setState(() {
      _remoteFilteredServices = results[0] as List<ServiceItemModel>;
      _remoteFilteredProducts = results[1] as List<ProductItemModel>;
    });
  }

  void _scheduleRemoteSearch(String query) {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_triggerRemoteSearch(query)),
    );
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

  void _applyKeyword(String keyword) {
    _searchDebounce?.cancel();
    _searchController.value = TextEditingValue(
      text: keyword,
      selection: TextSelection.collapsed(offset: keyword.length),
    );
    setState(() {
      _query = keyword;
      _recentKeywords.remove(keyword);
      _recentKeywords.insert(0, keyword);
      if (_recentKeywords.length > 5) {
        _recentKeywords.removeLast();
      }
    });
    unawaited(_triggerRemoteSearch(keyword));
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _remoteFilteredServices = null;
      _remoteFilteredProducts = null;
    });
    unawaited(_triggerRemoteSearch(''));
  }

  void _resetAll() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _criteria = SearchFilterCriteria.empty;
      _activeTab = UnifiedSearchTab.all;
      _remoteFilteredServices = null;
      _remoteFilteredProducts = null;
    });
    unawaited(_triggerRemoteSearch(''));
  }

  Future<void> _openFilterSheet() async {
    final next = await SearchFilterSheet.show(
      context,
      initialCriteria: _criteria,
    );
    if (next != null && mounted) {
      setState(() => _criteria = next);
    }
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
      imageUrl: product.primaryImageUrl,
    );
    FloatingToast.show(
      context,
      message: '${product.title} ditambahkan ke keranjang',
      type: ToastType.success,
    );
  }

  void _handleBookProvider(ProviderStorefrontModel provider) {
    if (!_session.isAuthenticated || _session.isGuest) {
      showGuestBookingGateSheet(
        context,
        subtitle: 'Mitra: ${provider.name}',
      );
      return;
    }
    Navigator.of(context).pushNamed(
      RouteNames.bookingsNewWith(providerId: provider.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        _cart,
        if (widget.catalogController != null) widget.catalogController!,
      ]),
      builder: (context, _) {
        final catalog = widget.catalogController;
        final hasQuery = _query.trim().isNotEmpty;
        final services = UnifiedSearchEngine.filterServices(
          query: _query,
          criteria: _criteria,
          distanceTo: _distanceTo,
          sourceServices: hasQuery && _remoteFilteredServices != null
              ? _remoteFilteredServices
              : catalog?.services,
        );
        final products = UnifiedSearchEngine.filterProducts(
          query: _query,
          criteria: _criteria,
          distanceTo: _distanceTo,
          sourceProducts: hasQuery && _remoteFilteredProducts != null
              ? _remoteFilteredProducts
              : catalog?.products,
        );
        final providers = UnifiedSearchEngine.filterProviders(
          query: _query,
          criteria: _criteria,
          distanceTo: _distanceTo,
          sourceProviders: catalog?.providers,
        );
        final totalCount = services.length + products.length + providers.length;

        final keywords = <String>{
          ..._recentKeywords,
          ..._defaultSuggestions,
        }.take(6).toList(growable: false);

        final isCurrentEmpty = switch (_activeTab) {
          UnifiedSearchTab.all => totalCount == 0,
          UnifiedSearchTab.services => services.isEmpty,
          UnifiedSearchTab.products => products.isEmpty,
          UnifiedSearchTab.providers => providers.isEmpty,
        };

        return FocusedPageScaffold(
          title: 'Pencarian Terpadu',
          subtitle: '${_location.activeLocation.label} · $totalCount hasil',
          actions: [
            DiscoveryCartActionButton(
              cartKey: _cartActionKey,
              count: _cart.totalItemCount,
              onPressed: () => Navigator.of(context).pushNamed(RouteNames.cart),
            ),
          ],
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ServioTextField(
                            controller: _searchController,
                            hint: 'Cari servis, sparepart, atau mitra...',
                            prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                            onChanged: (value) {
                              setState(() {
                                _query = value;
                                if (value.trim().isEmpty) {
                                  _remoteFilteredServices = null;
                                  _remoteFilteredProducts = null;
                                }
                              });
                              _scheduleRemoteSearch(value);
                            },
                            onFieldSubmitted: (value) {
                              if (value.trim().isNotEmpty) {
                                _applyKeyword(value.trim());
                              }
                            },
                            suffix: _query.isNotEmpty
                                ? IconButton(
                                    key: const ValueKey('unified_search_clear'),
                                    onPressed: _clearSearch,
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    tooltip: 'Hapus kata kunci',
                                    icon: Icon(
                                      PhosphorIconsRegular.x,
                                      size: 18,
                                      color: colors.textSecondary,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        DiscoveryFilterPill(
                          key: const ValueKey('unified_search_filter'),
                          label: 'Filter',
                          icon: PhosphorIconsRegular.slidersHorizontal,
                          trailingBadge: _criteria.activeFilterCount > 0
                              ? '${_criteria.activeFilterCount}'
                              : null,
                          selected: _criteria.hasActiveFilters,
                          onTap: _openFilterSheet,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < keywords.length; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.xs),
                            DiscoveryFilterPill(
                              label: keywords[i],
                              selected: _query.toLowerCase() ==
                                  keywords[i].toLowerCase(),
                              onTap: () => _applyKeyword(keywords[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          DiscoveryFilterPill(
                            key: const ValueKey('search_tab_all'),
                            label: 'Semua',
                            trailingBadge: _activeTab == UnifiedSearchTab.all
                                ? '$totalCount'
                                : null,
                            selected: _activeTab == UnifiedSearchTab.all,
                            onTap: () => setState(
                              () => _activeTab = UnifiedSearchTab.all,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          DiscoveryFilterPill(
                            key: const ValueKey('search_tab_services'),
                            label: 'Jasa Teknisi',
                            domainId: 'maintenance',
                            trailingBadge:
                                _activeTab == UnifiedSearchTab.services
                                    ? '${services.length}'
                                    : null,
                            selected: _activeTab == UnifiedSearchTab.services,
                            onTap: () => setState(
                              () => _activeTab = UnifiedSearchTab.services,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          DiscoveryFilterPill(
                            key: const ValueKey('search_tab_products'),
                            label: 'Barang & Sparepart',
                            domainId: 'sparepart',
                            trailingBadge:
                                _activeTab == UnifiedSearchTab.products
                                    ? '${products.length}'
                                    : null,
                            selected: _activeTab == UnifiedSearchTab.products,
                            onTap: () => setState(
                              () => _activeTab = UnifiedSearchTab.products,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          DiscoveryFilterPill(
                            key: const ValueKey('search_tab_providers'),
                            label: 'Mitra',
                            domainId: 'cleaning',
                            trailingBadge:
                                _activeTab == UnifiedSearchTab.providers
                                    ? '${providers.length}'
                                    : null,
                            selected: _activeTab == UnifiedSearchTab.providers,
                            onTap: () => setState(
                              () => _activeTab = UnifiedSearchTab.providers,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isCurrentEmpty
                    ? ScrollableEmptyState(
                        title: 'Hasil Pencarian Kosong',
                        message:
                            'Tidak ditemukan layanan, produk, atau mitra yang sesuai.',
                        icon: PhosphorIconsRegular.magnifyingGlass,
                        actionLabel: 'Reset Pencarian & Filter',
                        onAction: _resetAll,
                      )
                    : UnifiedSearchResultsList(
                        activeTab: _activeTab,
                        services: services,
                        products: products,
                        providers: providers,
                        distanceResolver: _distanceTo,
                        onAddProductToCart: _addProductToCart,
                        onBookProvider: _handleBookProvider,
                        cartTargetKey: _cartActionKey,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
