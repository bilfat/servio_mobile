import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../account/controllers/account_hub_controller.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../widgets/catalog_hero_visual.dart';
import '../widgets/discovery_cart_action_button.dart';
import '../widgets/discovery_two_column_grid.dart';
import '../widgets/product_card.dart';
import '../widgets/reviews_distribution_section.dart';
import '../widgets/service_card.dart';
import '../widgets/service_detail_sections.dart';
import '../widgets/service_media_carousel.dart';
import '../widgets/service_sop_warranty_card.dart';

/// Complete Service Detail screen (`CUST-05`) in TikTok Shop / Shopee vertical layout.
class ServiceDetailScreen extends StatefulWidget {
  const ServiceDetailScreen({
    super.key,
    required this.serviceId,
    this.initialCityCode,
    this.session,
    this.locationController,
    this.cartController,
    this.catalogController,
    this.accountController,
    this.onRequireAuth,
    this.isGuest,
  });

  final String serviceId;
  final String? initialCityCode;
  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;
  final DiscoveryCatalogController? catalogController;
  final AccountHubController? accountController;
  final VoidCallback? onRequireAuth;
  final bool? isGuest;

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  final GlobalKey _cartActionKey = GlobalKey();
  final GlobalKey _reviewsKey = GlobalKey();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;
  CartController? _ownedCart;

  late String _selectedCityCode;
  String? _lastLocationCityCode;
  bool _isFavorite = false;
  bool _pendingInitialDetailLoad = false;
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
    _lastLocationCityCode = _location.activeLocation.cityCode;
    _selectedCityCode = widget.initialCityCode ?? _lastLocationCityCode!;
    _location.addListener(_syncWithActiveLocation);
    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      _pendingInitialDetailLoad = catalog.findServiceById(widget.serviceId) == null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_triggerDetailLoad());
      });
    }
  }

  Future<void> _triggerDetailLoad() async {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final active = _location.activeLocation;
    try {
      await catalog.loadServiceDetail(
        widget.serviceId,
        lat: active.latitude,
        lng: active.longitude,
        cityCode: active.cityCode,
      );
    } finally {
      if (mounted && _pendingInitialDetailLoad) {
        setState(() => _pendingInitialDetailLoad = false);
      }
    }
  }

  void _syncWithActiveLocation() {
    final nextCity = _location.activeLocation.cityCode;
    if (nextCity != _lastLocationCityCode) {
      _lastLocationCityCode = nextCity;
      if (mounted) {
        setState(() => _selectedCityCode = nextCity);
      }
    }
  }

  @override
  void dispose() {
    _location.removeListener(_syncWithActiveLocation);
    _ownedSession?.dispose();
    _ownedLocation?.dispose();
    _ownedCart?.dispose();
    super.dispose();
  }

  void _handleBookPressed(
    ServiceItemModel service, {
    required bool isCovered,
  }) {
    if (!isCovered) return;
    if (!_session.isAuthenticated || _session.isGuest) {
      showGuestBookingGateSheet(
        context,
        subtitle: 'Layanan: ${service.title}',
      );
      return;
    }
    Navigator.of(context).pushNamed(
      RouteNames.bookingsNewWith(
        serviceId: service.id,
        providerId: service.providerId,
        cityCode: _selectedCityCode,
      ),
    );
  }

  void _handleChatPressed(ServiceItemModel service) {
    if (!_session.isAuthenticated || _session.isGuest) {
      showGuestBookingGateSheet(
        context,
        subtitle: 'Masuk untuk chat langsung dengan ${service.providerName}',
      );
      return;
    }
    final galleryThumb = widget.catalogController
        ?.galleryUrlsForService(service.id)
        .where(CatalogHeroVisual.isImageUrl)
        .firstOrNull;
    final thumbUrl = CatalogHeroVisual.isImageUrl(service.imageIconKey)
        ? service.imageIconKey
        : galleryThumb;
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        partnerId: service.providerId,
        partnerName: service.providerName,
        partnerRole: 'provider',
        organizationId: service.providerId,
        contextType: 'catalog_jasa',
        contextId: service.id,
        contextTitle: service.title,
        contextSubtitle: 'Mitra: ${service.providerName} · ${service.durationLabel}',
        contextRoute: RouteNames.serviceDetail(service.id),
        contextPrice: CurrencyFormatter.formatIdr(service.minPrice),
        contextThumb: thumbUrl,
      ),
    );
  }

  bool get _isGuestFavoriteBlocked {
    if (widget.isGuest != null) return widget.isGuest!;
    if (widget.session != null &&
        (widget.accountController != null || widget.onRequireAuth != null)) {
      return !_session.isAuthenticated || _session.isGuest;
    }
    return false;
  }

  Future<void> _handleFavoriteTap(ServiceItemModel service) async {
    if (_isGuestFavoriteBlocked) {
      if (widget.onRequireAuth != null) {
        widget.onRequireAuth!.call();
      } else {
        await showGuestBookingGateSheet(
          context,
          title: 'Masuk untuk Menyimpan Favorit',
          subtitle: 'Layanan: ${service.title}',
        );
      }
      return;
    }

    final account = widget.accountController;
    if (account == null) {
      setState(() => _isFavorite = !_isFavorite);
      FloatingToast.show(
        context,
        message: _isFavorite ? 'Disimpan ke Favorit' : 'Dihapus dari Favorit',
      );
      return;
    }

    final favorited = await account.toggleFavorite(
      targetType: 'SERVICE',
      targetId: service.id,
      title: service.title,
      partnerName: service.providerName,
      priceIdr: service.minPrice,
      rating: service.rating,
      defaultMode: service.serviceModes.isNotEmpty
          ? service.serviceModes.first
          : 'HOME_SERVICE',
    );
    if (!mounted) return;
    if (account.favoritesError != null) {
      FloatingToast.show(
        context,
        message: account.favoritesError!,
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: favorited ? 'Disimpan ke Favorit' : 'Dihapus dari Favorit',
    );
  }

  void _addRelatedProduct(ProductItemModel product) {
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

  bool _resolveCoverage(
    ServiceItemModel service,
    DiscoveryCatalogController? catalog,
  ) {
    if (service.supportedCities.isNotEmpty) {
      return service.supportsCity(_selectedCityCode);
    }
    if (catalog != null &&
        catalog.useRemoteApi &&
        _selectedCityCode == _location.activeLocation.cityCode) {
      final serverServiceable = catalog.serviceServiceableFor(service.id);
      if (serverServiceable != null) {
        return serverServiceable;
      }
    }
    final selectedCity = IndonesiaRegionsMock.findCityByCode(_selectedCityCode);
    if (selectedCity == null) return true;
    return DistanceCalculator.calculateKm(
          selectedCity.latitude,
          selectedCity.longitude,
          service.latitude,
          service.longitude,
        ) <=
        AppConstants.maxCoverageRadiusKm;
  }

  List<ServiceItemModel> _similarServices(
    ServiceItemModel service,
    DiscoveryCatalogController? catalog,
  ) {
    final seen = <String>{service.id};
    final out = <ServiceItemModel>[];
    for (final item in catalog?.relatedServicesForService(service) ??
        const <ServiceItemModel>[]) {
      if (seen.add(item.id)) {
        out.add(item);
        if (out.length >= 4) return out;
      }
    }
    for (final item in catalog?.services ?? const <ServiceItemModel>[]) {
      if (item.domainId == service.domainId && seen.add(item.id)) {
        out.add(item);
        if (out.length >= 4) return out;
      }
    }
    for (final item in catalog?.services ?? const <ServiceItemModel>[]) {
      if (seen.add(item.id)) {
        out.add(item);
        if (out.length >= 4) return out;
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final catalog = widget.catalogController;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        _cart,
        if (widget.session != null) widget.session!,
        if (widget.accountController != null) widget.accountController!,
        if (catalog != null) catalog,
      ]),
      builder: (context, _) {
        final service = catalog?.findServiceById(widget.serviceId);

        if (service == null) {
          if (_pendingInitialDetailLoad || (catalog?.isLoadingDetail ?? false)) {
            return const FocusedPageScaffold(
              title: 'Detail Layanan',
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final hasRemote = catalog?.useRemoteApi ?? false;
          return FocusedPageScaffold(
            title: 'Detail Layanan',
            body: EmptyStateView(
              title: 'Layanan Tidak Ditemukan',
              message: catalog?.errorMessage ??
                  'Layanan yang Anda cari sudah tidak tersedia.',
              actionLabel: hasRemote ? 'Muat Ulang' : 'Kembali ke Katalog',
              onAction: hasRemote
                  ? () {
                      setState(() => _pendingInitialDetailLoad = true);
                      unawaited(_triggerDetailLoad());
                    }
                  : () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final provider = catalog?.findProviderById(service.providerId);
        final similarServices = _similarServices(service, catalog);
        final relatedProducts =
            catalog?.relatedProductsForService(service) ??
            const <ProductItemModel>[];
        final reviews =
            catalog?.reviewsForService(service.id) ??
            const <ReviewItemModel>[];
        final summary =
            catalog?.ratingSummaryForService(service.id) ??
            const RatingDistributionSummary(
              average: 0,
              totalCount: 0,
              starCounts: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
            );
        final isCovered = _resolveCoverage(service, catalog);
        final active = _location.activeLocation;
        final isFavorite = _isGuestFavoriteBlocked
            ? false
            : (widget.accountController != null
                  ? widget.accountController!.isTargetFavorited(
                      service.id,
                      isService: true,
                    )
                  : _isFavorite);

        return FocusedPageScaffold(
          title: 'Detail Layanan',
          subtitle: service.providerName,
          actions: [
            IconButton(
              onPressed: () => _handleFavoriteTap(service),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Favorit',
              icon: Icon(
                isFavorite
                    ? PhosphorIconsFill.heart
                    : PhosphorIconsRegular.heart,
                size: 20,
                color: isFavorite ? colors.secondary : colors.textPrimary,
              ),
            ),
            DiscoveryCartActionButton(
              cartKey: _cartActionKey,
              count: _cart.totalItemCount,
              onPressed: () => Navigator.of(context).pushNamed(RouteNames.cart),
            ),
            IconButton(
              onPressed: () => FloatingToast.show(
                context,
                message: 'Tautan layanan disalin',
              ),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Bagikan',
              icon: Icon(
                PhosphorIconsRegular.shareNetwork,
                size: 20,
                color: colors.textPrimary,
              ),
            ),
          ],
          bottomBar: ServiceStickyActionBar(
            isCovered: isCovered,
            onStoreTap: provider != null
                ? () => Navigator.of(context).pushNamed(
                      RouteNames.providerStorefront(provider.id),
                    )
                : null,
            onChatTap: () => _handleChatPressed(service),
            onBookTap: isCovered
                ? () => _handleBookPressed(service, isCovered: isCovered)
                : null,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ServiceMediaCarousel(
                  service: service,
                  galleryUrls:
                      catalog?.galleryUrlsForService(service.id) ?? const [],
                ),
                const SizedBox(height: AppSpacing.lg),
                ServiceSummaryCard(
                  service: service,
                  onReviewsTap: () {
                    final ctx = _reviewsKey.currentContext;
                    if (ctx != null) {
                      Scrollable.ensureVisible(
                        ctx,
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ServiceUnifiedInfoCard(
                  service: service,
                  selectedCityCode: _selectedCityCode,
                  isCoveredOverride: isCovered,
                  onCityChanged: (city) =>
                      setState(() => _selectedCityCode = city.code),
                  onApplyToActiveLocation: (city) {
                    _location.selectCityCode(city.code, city.label);
                    setState(() => _selectedCityCode = city.code);
                    FloatingToast.show(
                      context,
                      message: 'Lokasi aktif diubah ke ${city.label}',
                      type: ToastType.success,
                    );
                  },
                ),
                if (provider != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  ServiceProviderMiniCard(
                    provider: provider,
                    onTap: () => Navigator.of(context).pushNamed(
                      RouteNames.providerStorefront(provider.id),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                ServiceSopWarrantyCard(
                  service: service,
                  showWarrantyCard: false,
                  showDescription: true,
                ),
                const SizedBox(height: AppSpacing.lg),
                KeyedSubtree(
                  key: _reviewsKey,
                  child: ReviewsDistributionSection(
                    summary: summary,
                    reviews: reviews,
                    selectedRatingFilter: _selectedRatingFilter,
                    onRatingFilterChanged: (star) =>
                        setState(() => _selectedRatingFilter = star),
                  ),
                ),
                if (similarServices.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Jasa Serupa Lainnya',
                    style: textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DiscoveryTwoColumnGrid<ServiceItemModel>(
                    entries: similarServices,
                    itemBuilder: (item) => ServiceCard(
                      service: item,
                      distanceKm: DistanceCalculator.calculateKm(
                        active.latitude,
                        active.longitude,
                        item.latitude,
                        item.longitude,
                      ),
                      onTap: () => Navigator.of(context).pushNamed(
                        RouteNames.serviceDetail(item.id),
                      ),
                      onProviderTap: () => Navigator.of(context).pushNamed(
                        RouteNames.providerStorefront(item.providerId),
                      ),
                    ),
                  ),
                ],
                if (relatedProducts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Sparepart Terkait',
                    style: textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DiscoveryTwoColumnGrid<ProductItemModel>(
                    entries: relatedProducts,
                    itemBuilder: (product) => ProductCard(
                      product: product,
                      distanceKm: DistanceCalculator.calculateKm(
                        active.latitude,
                        active.longitude,
                        product.latitude,
                        product.longitude,
                      ),
                      cartTargetKey: _cartActionKey,
                      onTap: () => Navigator.of(context).pushNamed(
                        RouteNames.productDetail(product.id),
                      ),
                      onAddToCart: () => _addRelatedProduct(product),
                      onMerchantTap: () => Navigator.of(context).pushNamed(
                        RouteNames.merchantStorefront(product.merchantId),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
