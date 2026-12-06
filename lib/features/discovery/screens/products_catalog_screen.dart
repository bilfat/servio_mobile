import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../models/product_filter_models.dart';
import '../models/product_model.dart';
import '../models/storefront_model.dart';
import '../widgets/catalog_hero_visual.dart';
import '../widgets/discovery_cart_action_button.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/product_card.dart';
import '../widgets/product_filter_sheet.dart';
import '../widgets/selected_merchant_banner.dart';

/// Focused Products & Spareparts Catalog screen with 80 km radius & merchant filter (`CUST-06`).
class ProductsCatalogScreen extends StatefulWidget {
  const ProductsCatalogScreen({
    super.key,
    this.session,
    this.locationController,
    this.cartController,
    this.initialMerchantId,
    this.initialCriteria,
    this.embeddedInShell = false,
    this.cartTargetKey,
  });

  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;
  final String? initialMerchantId;
  final ProductFilterCriteria? initialCriteria;
  final bool embeddedInShell;
  final GlobalKey? cartTargetKey;

  @override
  State<ProductsCatalogScreen> createState() => _ProductsCatalogScreenState();
}

class _ProductsCatalogScreenState extends State<ProductsCatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _standaloneCartKey = GlobalKey();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocationController;
  CartController? _ownedCartController;
  late ProductFilterCriteria _criteria;
  String? _selectedMerchantId;
  String? _selectedDomainId;
  String _query = '';

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  CartController get _cart =>
      widget.cartController ?? (_ownedCartController ??= CartController());

  @override
  void initState() {
    super.initState();
    _selectedMerchantId = widget.initialMerchantId;
    _criteria = widget.initialCriteria ??
        (_selectedMerchantId != null
            ? const ProductFilterCriteria(withinRadiusOnly: false)
            : ProductFilterCriteria.empty);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedSession?.dispose();
    _ownedLocationController?.dispose();
    _ownedCartController?.dispose();
    super.dispose();
  }

  double _distanceToCoords(double lat, double lng) {
    final active = _location.activeLocation;
    return DistanceCalculator.calculateKm(
      active.latitude,
      active.longitude,
      lat,
      lng,
    );
  }

  Future<void> _openFilterSheet() async {
    final next = await ProductFilterSheet.show(
      context,
      initialCriteria: _criteria,
    );
    if (next != null && mounted) {
      setState(() => _criteria = next);
    }
  }

  void _resetAll() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedMerchantId = null;
      _selectedDomainId = null;
      _criteria = ProductFilterCriteria.empty;
    });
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

  List<_ProductBadge> get _activeBadges {
    final items = <_ProductBadge>[];
    if (_selectedDomainId != null) {
      final dom = MockCategoriesDomains.findDomainById(_selectedDomainId!);
      if (dom != null) {
        items.add(
          _ProductBadge(
            label: dom.shortLabel,
            onRemove: () => setState(() => _selectedDomainId = null),
          ),
        );
      }
    }
    if (_criteria.sortBy != ProductSortOption.nearest) {
      items.add(
        _ProductBadge(
          label: _criteria.sortBy.label,
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(
              sortBy: ProductSortOption.nearest,
            ),
          ),
        ),
      );
    }
    for (final catId in _criteria.categoryIds) {
      final cat = MockCategoriesDomains.findById(catId);
      if (cat != null) {
        items.add(
          _ProductBadge(
            label: cat.name,
            onRemove: () {
              final next = Set<String>.from(_criteria.categoryIds)..remove(catId);
              setState(() => _criteria = _criteria.copyWith(categoryIds: next));
            },
          ),
        );
      }
    }
    for (final brand in _criteria.brands) {
      items.add(
        _ProductBadge(
          label: brand,
          onRemove: () {
            final next = Set<String>.from(_criteria.brands)..remove(brand);
            setState(() => _criteria = _criteria.copyWith(brands: next));
          },
        ),
      );
    }
    if (_criteria.maxPrice < ProductFilterCriteria.defaultMaxPrice) {
      items.add(
        _ProductBadge(
          label: 'Maks ${CurrencyFormatter.formatIdr(_criteria.maxPrice)}',
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(
              maxPrice: ProductFilterCriteria.defaultMaxPrice,
            ),
          ),
        ),
      );
    }
    if (_criteria.readyStockOnly) {
      items.add(
        _ProductBadge(
          label: 'Stok Ready',
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(readyStockOnly: false),
          ),
        ),
      );
    }
    if (!_criteria.withinRadiusOnly) {
      items.add(
        _ProductBadge(
          label: 'Semua Jarak',
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(withinRadiusOnly: true),
          ),
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return AnimatedBuilder(
      animation: Listenable.merge([_location, _cart]),
      builder: (context, _) {
        final baseProducts = ProductsCatalogEngine.filterProducts(
          query: _query,
          merchantId: _selectedMerchantId,
          criteria: _criteria,
          distanceTo: (p) => _distanceToCoords(p.latitude, p.longitude),
        );
        final products = _selectedDomainId == null
            ? baseProducts
            : baseProducts
                .where((p) => p.domainId == _selectedDomainId)
                .toList(growable: false);
        final effectiveCartTargetKey =
            widget.cartTargetKey ??
            (widget.embeddedInShell ? null : _standaloneCartKey);
        final matchedMerchants = _selectedMerchantId == null
            ? ProductsCatalogEngine.matchingMerchants(
                query: _query,
                withinRadiusOnly: _criteria.withinRadiusOnly,
                distanceTo: (m) => _distanceToCoords(m.latitude, m.longitude),
              )
            : const <MerchantStorefrontModel>[];
        final selectedMerchant = _selectedMerchantId != null
            ? MockProvidersMerchants.findMerchantById(_selectedMerchantId!)
            : null;
        final activeBadges = _activeBadges;

        final content = Column(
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
                  if (widget.embeddedInShell) ...[
                    _ProductCatalogSummaryStrip(
                      title: 'Suku Cadang & Peralatan Resmi',
                      subtitle:
                          '${products.length} produk · Radius ${_criteria.withinRadiusOnly ? '80 km' : 'Semua'}',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  ServioTextField(
                    controller: _searchController,
                    hint: 'Cari freon, filter AC, PCB, oli...',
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
                          key: const ValueKey('products_filter_button'),
                          label: 'Filter',
                          icon: PhosphorIconsRegular.slidersHorizontal,
                          domainId: 'sparepart',
                          trailingBadge: _criteria.activeFilterCount > 0
                              ? '${_criteria.activeFilterCount}'
                              : null,
                          selected: _criteria.hasActiveFilters,
                          onTap: _openFilterSheet,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          key: const ValueKey('products_radius_toggle'),
                          label: 'Radius 80 km',
                          icon: PhosphorIconsRegular.compass,
                          domainId: 'repair',
                          selected: _criteria.withinRadiusOnly,
                          onTap: () => setState(
                            () => _criteria = _criteria.copyWith(
                              withinRadiusOnly: !_criteria.withinRadiusOnly,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          label: _location.activeLocation.label,
                          icon: PhosphorIconsRegular.mapPin,
                          selected: false,
                          onTap: () => LocationPickerSheet.show(
                            context,
                            locationController: _location,
                            isCustomer: !_session.isGuest,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        DiscoveryFilterPill(
                          key: const ValueKey('products_domain_all'),
                          label: 'Semua Domain',
                          selected: _selectedDomainId == null,
                          onTap: () =>
                              setState(() => _selectedDomainId = null),
                        ),
                        for (final domain
                            in MockCategoriesDomains.bigDomains) ...[
                          const SizedBox(width: AppSpacing.xs),
                          DiscoveryFilterPill(
                            key: ValueKey('products_domain_${domain.id}'),
                            label: domain.shortLabel,
                            icon: CatalogHeroVisual.resolveIcon(domain.iconKey),
                            domainId: domain.id,
                            selected: _selectedDomainId == domain.id,
                            onTap: () => setState(() {
                              _selectedDomainId =
                                  _selectedDomainId == domain.id
                                      ? null
                                      : domain.id;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (activeBadges.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final badge in activeBadges) ...[
                            DiscoveryFilterPill(
                              label: '${badge.label} ×',
                              selected: true,
                              onTap: badge.onRemove,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                          ],
                          DiscoveryFilterPill(
                            label: 'Reset',
                            selected: false,
                            onTap: _resetAll,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: products.isEmpty
                  ? LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom: widget.embeddedInShell
                              ? AppSpacing.bottomNavClearance(context)
                              : 0,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: EmptyStateView(
                            title: 'Produk Tidak Ditemukan',
                            message:
                                'Tidak ada sparepart dalam radius atau filter aktif Anda.',
                            icon: PhosphorIconsRegular.package,
                            actionLabel: 'Reset Filter',
                            onAction: _resetAll,
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        widget.embeddedInShell
                            ? AppSpacing.bottomNavClearance(context)
                            : AppSpacing.xxl,
                      ),
                      children: [
                        if (selectedMerchant != null) ...[
                          SelectedMerchantBanner(
                            merchant: selectedMerchant,
                            distanceKm: _distanceToCoords(
                              selectedMerchant.latitude,
                              selectedMerchant.longitude,
                            ),
                            onClear: () => setState(() {
                              _selectedMerchantId = null;
                              _criteria = ProductFilterCriteria.empty;
                            }),
                            onOpenStorefront: () => Navigator.of(context)
                                .pushNamed(
                              RouteNames.merchantStorefront(
                                selectedMerchant.id,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ] else if (matchedMerchants.isNotEmpty) ...[
                          Text(
                            _query.trim().isNotEmpty
                                ? 'Toko yang Cocok (${matchedMerchants.length})'
                                : 'Toko Sparepart Terdekat',
                            style: AppTypography.tabularStyle(
                              textTheme.h3.copyWith(color: colors.textPrimary),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (var i = 0;
                                    i < matchedMerchants.length;
                                    i++) ...[
                                  if (i > 0)
                                    const SizedBox(width: AppSpacing.sm),
                                  MatchedMerchantStripCard(
                                    merchant: matchedMerchants[i],
                                    distanceKm: _distanceToCoords(
                                      matchedMerchants[i].latitude,
                                      matchedMerchants[i].longitude,
                                    ),
                                    onTap: () => Navigator.of(context)
                                        .pushNamed(
                                      RouteNames.merchantStorefront(
                                        matchedMerchants[i].id,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        Text(
                          'Menampilkan ${products.length} produk',
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (var i = 0; i < products.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          ProductCard(
                            key: ValueKey('product_card_${products[i].id}'),
                            product: products[i],
                            distanceKm: _distanceToCoords(
                              products[i].latitude,
                              products[i].longitude,
                            ),
                            cartTargetKey: effectiveCartTargetKey,
                            onTap: () => Navigator.of(context).pushNamed(
                              RouteNames.productDetail(products[i].id),
                            ),
                            onAddToCart: () => _addProductToCart(products[i]),
                            onMerchantTap: () => Navigator.of(context)
                                .pushNamed(
                              RouteNames.merchantStorefront(
                                products[i].merchantId,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        );

        if (widget.embeddedInShell) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: content,
          );
        }

        return FocusedPageScaffold(
          title: 'Katalog Produk',
          subtitle:
              '${_location.activeLocation.label} · ${products.length} produk',
          actions: [
            DiscoveryCartActionButton(
              cartKey: _standaloneCartKey,
              count: _cart.totalItemCount,
              onPressed: () => Navigator.of(context).pushNamed(RouteNames.cart),
            ),
          ],
          body: content,
        );
      },
    );
  }
}

class _ProductBadge {
  const _ProductBadge({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;
}

class _ProductCatalogSummaryStrip extends StatelessWidget {
  const _ProductCatalogSummaryStrip({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = ServioDomainPalette.resolve(colors, 'sparepart');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: palette.border),
            ),
            child: Icon(
              PhosphorIconsDuotone.package,
              size: 20,
              color: palette.foreground,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const StatusBadge(
            label: 'Belanja',
            tone: StatusBadgeTone.primary,
            compact: true,
          ),
        ],
      ),
    );
  }
}
