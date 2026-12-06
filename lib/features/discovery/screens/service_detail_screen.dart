import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../data/mock/mock_services.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../models/product_model.dart';
import '../models/service_model.dart';
import '../widgets/product_card.dart';
import '../widgets/reviews_distribution_section.dart';
import '../widgets/service_city_coverage_box.dart';
import '../widgets/service_detail_sections.dart';
import '../widgets/service_media_carousel.dart';
import '../widgets/service_sop_warranty_card.dart';

/// Complete Service Detail screen (`CUST-05`) with coverage selector, SOP/Warranty, reviews, & Guest booking gate.
class ServiceDetailScreen extends StatefulWidget {
  const ServiceDetailScreen({
    super.key,
    required this.serviceId,
    this.initialCityCode,
    this.session,
    this.locationController,
    this.cartController,
  });

  final String serviceId;
  final String? initialCityCode;
  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;
  CartController? _ownedCart;

  late String _selectedCityCode;
  String? _lastLocationCityCode;
  bool _isFavorite = false;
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

  void _handleBookPressed(ServiceItemModel service) {
    if (!service.supportsCity(_selectedCityCode)) return;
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
    Navigator.of(context).pushNamed(
      RouteNames.chat,
      arguments: service.providerId,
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
    final service = MockServices.findById(widget.serviceId);

    if (service == null) {
      return FocusedPageScaffold(
        title: 'Detail Layanan',
        body: EmptyStateView(
          title: 'Layanan Tidak Ditemukan',
          message: 'Layanan yang Anda cari sudah tidak tersedia.',
          actionLabel: 'Kembali ke Katalog',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final provider = MockProvidersMerchants.findProviderById(service.providerId);
    final relatedProducts = MockProducts.relatedToService(service);
    final reviews = MockProvidersMerchants.reviewsForService(service.id);
    final summary = MockProvidersMerchants.ratingSummaryForService(service.id);
    final isCovered = service.supportsCity(_selectedCityCode);

    return FocusedPageScaffold(
      title: 'Detail Layanan',
      subtitle: service.providerName,
      actions: [
        IconButton(
          onPressed: () {
            setState(() => _isFavorite = !_isFavorite);
            FloatingToast.show(
              context,
              message: _isFavorite
                  ? 'Disimpan ke Favorit'
                  : 'Dihapus dari Favorit',
            );
          },
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Favorit',
          icon: Icon(
            _isFavorite
                ? PhosphorIconsFill.heart
                : PhosphorIconsRegular.heart,
            size: 20,
            color: _isFavorite ? colors.secondary : colors.textPrimary,
          ),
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
        onChatTap: () => _handleChatPressed(service),
        onBookTap: isCovered ? () => _handleBookPressed(service) : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          ServiceMediaCarousel(service: service),
          const SizedBox(height: AppSpacing.lg),
          ServiceSummaryCard(service: service),
          const SizedBox(height: AppSpacing.md),
          ServiceCityCoverageBox(
            service: service,
            selectedCityCode: _selectedCityCode,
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
          const SizedBox(height: AppSpacing.md),
          if (provider != null) ...[
            ServiceProviderMiniCard(
              provider: provider,
              onTap: () => Navigator.of(context).pushNamed(
                RouteNames.providerStorefront(provider.id),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ServiceSopWarrantyCard(service: service),
          if (relatedProducts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Sparepart Terkait',
              style: context.servioText.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            AnimatedBuilder(
              animation: _location,
              builder: (context, _) {
                final active = _location.activeLocation;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < relatedProducts.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.md),
                        SizedBox(
                          width: 210,
                          child: ProductCard(
                            product: relatedProducts[i],
                            distanceKm: DistanceCalculator.calculateKm(
                              active.latitude,
                              active.longitude,
                              relatedProducts[i].latitude,
                              relatedProducts[i].longitude,
                            ),
                            onTap: () => Navigator.of(context).pushNamed(
                              RouteNames.productDetail(relatedProducts[i].id),
                            ),
                            onAddToCart: () =>
                                _addRelatedProduct(relatedProducts[i]),
                            onMerchantTap: () => Navigator.of(context).pushNamed(
                              RouteNames.merchantStorefront(
                                relatedProducts[i].merchantId,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ReviewsDistributionSection(
            summary: summary,
            reviews: reviews,
            selectedRatingFilter: _selectedRatingFilter,
            onRatingFilterChanged: (star) =>
                setState(() => _selectedRatingFilter = star),
          ),
        ],
      ),
    );
  }
}
